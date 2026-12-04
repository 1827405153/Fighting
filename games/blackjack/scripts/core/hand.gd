extends RefCounted
class_name Hand
## 一手牌：点数、软硬、黑杰克、爆牌。纯数据，不依赖引擎节点。
## 牌用 Dictionary 表示：{"rank": "A", "suit": "spade"}

var cards: Array = []
var bet: int = 0
var stood: bool = false
var doubled: bool = false
var from_split: bool = false
var split_aces: bool = false
var resolved: bool = false
var outcome: String = ""


func _init(p_bet: int = 0) -> void:
	bet = p_bet


func add(card: Dictionary) -> void:
	cards.append(card)


func card_count() -> int:
	return cards.size()


## 牌面点数：A 记 1（软手由 total() 决定是否 +10）
static func rank_value(rank: String) -> int:
	match rank:
		"A":
			return 1
		"J", "Q", "K", "10":
			return 10
		_:
			return int(rank)


func total() -> int:
	var sum := 0
	var aces := 0
	for c in cards:
		var r := String(c["rank"])
		if r == "A":
			aces += 1
		sum += rank_value(r)
	# 有 A 且 +10 不爆，就当作 11（软手）
	if aces > 0 and sum + 10 <= 21:
		return sum + 10
	return sum


func is_soft() -> bool:
	var sum := 0
	var aces := 0
	for c in cards:
		var r := String(c["rank"])
		if r == "A":
			aces += 1
		sum += rank_value(r)
	return aces > 0 and sum + 10 <= 21


func is_bust() -> bool:
	return total() > 21


## 黑杰克：首两张合计 21，且不是分牌出来的手
func is_blackjack() -> bool:
	return card_count() == 2 and total() == 21 and not from_split


func is_pair() -> bool:
	if card_count() != 2:
		return false
	return rank_value(String(cards[0]["rank"])) == rank_value(String(cards[1]["rank"]))


func upcard() -> Dictionary:
	return cards[0]


func describe() -> String:
	var parts := PackedStringArray()
	for c in cards:
		parts.append(String(c["rank"]))
	return ",".join(parts)
