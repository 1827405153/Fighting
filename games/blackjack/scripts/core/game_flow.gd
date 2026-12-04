extends RefCounted
class_name GameFlow
## 一手牌的状态机：下注 → 发牌 → 保险 → 玩家 → 庄家 → 结算。
## 纯逻辑（不 extends Node），可被单元测试直接驱动（AC-8 的 1000 手不变量靠它）。

const MAX_HANDS := 4
const INSURANCE_DIVISOR := 2

var shoe: Shoe
var bankroll: Bankroll
var hands: Array = []
var dealer: Hand
var active: int = 0
var state: String = "betting"
var insurance_bet: int = 0
var results: Array = []
var initial_chips: int = Bankroll.INITIAL
var last_error: String = ""


func _init(seed_value: int = 0, chips: int = Bankroll.INITIAL) -> void:
	initial_chips = chips
	shoe = Shoe.new(seed_value)
	shoe.shuffle()
	bankroll = Bankroll.new(chips)


# ============================================================
#  下注与发牌
# ============================================================

func begin(bet: int) -> Dictionary:
	if state != "betting":
		return _fail("state")
	if not bankroll.can_place(bet):
		return _fail("bet")

	bankroll.place(bet)
	hands = [Hand.new(bet)]
	dealer = Hand.new()
	results = []
	insurance_bet = 0
	active = 0

	# 玩家、庄家(明)、玩家、庄家(暗)
	hands[0].add(shoe.draw())
	dealer.add(shoe.draw())
	hands[0].add(shoe.draw())
	dealer.add(shoe.draw())

	# 庄家明牌 A → 先给保险机会
	if String(dealer.upcard()["rank"]) == "A":
		state = "insurance"
		return _ok()

	# 明牌 10 → 直接 peek
	if Hand.rank_value(String(dealer.upcard()["rank"])) == 10:
		return _peek()

	return _after_deal()


## 玩家明牌黑杰克（庄家明牌不是 A/10，必无黑杰克）→ 直接结算
func _after_deal() -> Dictionary:
	state = "player"
	if hands[0].is_blackjack():
		return _resolve_all()
	return _ok()


# ============================================================
#  保险
# ============================================================

func insurance_amount() -> int:
	if hands.is_empty():
		return 0
	return int(hands[0].bet / INSURANCE_DIVISOR)


func take_insurance() -> Dictionary:
	if state != "insurance":
		return _fail("state")
	var amount := insurance_amount()
	if amount <= 0 or amount > bankroll.chips:
		return _fail("funds")
	bankroll.chips -= amount
	insurance_bet = amount
	return _peek()


func decline_insurance() -> Dictionary:
	if state != "insurance":
		return _fail("state")
	return _peek()


## 偷看暗牌：庄家黑杰克则立即结算，否则进入玩家回合
func _peek() -> Dictionary:
	if dealer.is_blackjack():
		return _resolve_all()
	return _after_deal()


# ============================================================
#  玩家动作
# ============================================================

func allowed() -> Array:
	var out: Array = []
	if state == "insurance":
		if insurance_amount() > 0 and insurance_amount() <= bankroll.chips:
			out.append("insurance")
		out.append("no_insurance")
		return out
	if state != "player":
		return out

	var h: Hand = hands[active]
	if h.resolved or h.stood:
		return out
	out.append("hit")
	out.append("stand")
	if can_double():
		out.append("double")
	if can_split():
		out.append("split")
	return out


func can_double() -> bool:
	if state != "player":
		return false
	var h: Hand = hands[active]
	return h.card_count() == 2 and not h.split_aces and bankroll.chips >= h.bet


func can_split() -> bool:
	if state != "player":
		return false
	var h: Hand = hands[active]
	return h.card_count() == 2 and h.is_pair() and hands.size() < MAX_HANDS \
			and bankroll.chips >= h.bet


func act(action: String) -> Dictionary:
	match action:
		"hit":
			return _hit()
		"stand":
			return _stand()
		"double":
			return _double()
		"split":
			return _split()
		"insurance":
			return take_insurance()
		"no_insurance":
			return decline_insurance()
		_:
			return _fail("unknown")


func _hit() -> Dictionary:
	var h: Hand = hands[active]
	if state != "player" or h.stood or h.resolved:
		return _fail("state")
	h.add(shoe.draw())
	if h.is_bust():
		h.resolved = true
		return _advance()
	if h.total() == 21:
		h.stood = true
		return _advance()
	return _ok()


func _stand() -> Dictionary:
	var h: Hand = hands[active]
	if state != "player" or h.stood or h.resolved:
		return _fail("state")
	h.stood = true
	return _advance()


func _double() -> Dictionary:
	if not can_double():
		return _fail("cannot_double")
	var h: Hand = hands[active]
	bankroll.chips -= h.bet
	h.bet *= 2
	h.doubled = true
	h.add(shoe.draw())
	h.stood = true
	if h.is_bust():
		h.resolved = true
	return _advance()


func _split() -> Dictionary:
	if not can_split():
		return _fail("cannot_split")
	var h: Hand = hands[active]
	var moved: Dictionary = h.cards.pop_back()
	var new_hand := Hand.new(h.bet)
	new_hand.from_split = true
	new_hand.add(moved)
	h.from_split = true
	bankroll.chips -= h.bet

	var is_aces := String(h.cards[0]["rank"]) == "A"
	hands.insert(active + 1, new_hand)

	# 每手补一张
	h.add(shoe.draw())
	new_hand.add(shoe.draw())

	if is_aces:
		h.split_aces = true
		new_hand.split_aces = true
		h.stood = true
		new_hand.stood = true
		return _advance()
	return _ok()


# ============================================================
#  推进与庄家回合
# ============================================================

func _advance() -> Dictionary:
	var idx := active
	while idx < hands.size():
		var h: Hand = hands[idx]
		if not h.resolved and not h.stood:
			active = idx
			return _ok()
		idx += 1
	return _dealer_turn()


func _dealer_turn() -> Dictionary:
	state = "dealer"
	# 全部爆牌 → 庄家只亮牌不补
	var all_bust := true
	for h in hands:
		if not h.is_bust():
			all_bust = false
			break
	if not all_bust:
		while Rules.dealer_should_hit(dealer):
			dealer.add(shoe.draw())
	return _resolve_all()


func _resolve_all() -> Dictionary:
	# 退还本金 + 结算净收益，保证筹码守恒
	for h in hands:
		var r := Rules.settle_hand(h, dealer)
		h.outcome = String(r["outcome"])
		h.resolved = true
		bankroll.refund(h.bet)
		bankroll.apply_net(int(r["net"]))
		results.append({"outcome": h.outcome, "profit": int(r["net"]), "bet": h.bet})

	if insurance_bet > 0:
		var ins_net := Rules.insurance_net(insurance_bet, dealer.is_blackjack())
		bankroll.refund(insurance_bet)
		bankroll.apply_net(ins_net)
		results.append({"outcome": "insurance", "profit": ins_net, "bet": insurance_bet})
		insurance_bet = 0

	state = "settled"
	return _ok()


func total_profit() -> int:
	var sum := 0
	for r in results:
		sum += int(r["profit"])
	return sum


func next_hand() -> void:
	if shoe.needs_reshuffle():
		shoe.shuffle()
	hands = []
	dealer = Hand.new()
	results = []
	active = 0
	insurance_bet = 0
	state = "out_of_chips" if bankroll.is_broke() else "betting"


## 测试用不变量：筹码 + 桌上未结算的注 = 初始筹码
func table_total() -> int:
	var sum := insurance_bet
	for h in hands:
		if not h.resolved:
			sum += h.bet
	return sum


func invariant_ok() -> bool:
	return bankroll.chips + table_total() == initial_chips


# ============================================================
#  工具
# ============================================================

func _ok() -> Dictionary:
	last_error = ""
	return {"ok": true, "error": ""}


func _fail(reason: String) -> Dictionary:
	last_error = reason
	return {"ok": false, "error": reason}
