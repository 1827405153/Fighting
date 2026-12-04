extends RefCounted
class_name Bankroll
## 筹码账本：注额边界、扣注、派彩、破产判定。
## 规则（spec 003）：最小注 10；最大注 = 当前余额（可梭哈）；梭哈允许非 10 的倍数。

const MIN_BET := 10
const BET_STEP := 10
const FAST_STEP := 100
const INITIAL := 1000

var chips: int = INITIAL


func _init(start_chips: int = INITIAL) -> void:
	chips = start_chips


## 合法注额（不看余额）
static func valid_bet(amount: int) -> bool:
	return amount >= MIN_BET


## 是否是梭哈（把余额全压上）
static func is_all_in(amount: int, p_chips: int) -> bool:
	return amount > 0 and amount == p_chips


## 完整合法性：≥10、≤余额，且（10 的倍数 或 梭哈）
static func legal(amount: int, p_chips: int) -> bool:
	if not valid_bet(amount) or amount > p_chips:
		return false
	return amount % BET_STEP == 0 or amount == p_chips


## 步进：在当前注额上加 delta，夹紧到 [MIN_BET, chips]
## 非梭哈时对齐到 10 的倍数
static func next_bet(current: int, delta: int, p_chips: int) -> int:
	if p_chips < MIN_BET:
		return 0
	var v := current + delta
	if v < MIN_BET:
		v = MIN_BET
	if v >= p_chips:
		return p_chips
	return int(v / BET_STEP) * BET_STEP


## 余额变化后自动纠正注额（AC-4）
static func clamp_bet(bet: int, p_chips: int) -> int:
	if p_chips < MIN_BET:
		return 0
	if bet > p_chips:
		# 余额不足以覆盖当前注额：降到能承受的最大整十数
		return mini(p_chips, int(p_chips / BET_STEP) * BET_STEP)
	if bet < MIN_BET:
		return MIN_BET
	if bet >= p_chips:
		return p_chips
	return int(bet / BET_STEP) * BET_STEP


func can_place(amount: int) -> bool:
	return legal(amount, chips)


## 扣注：成功返回 true，失败不改状态
func place(amount: int) -> bool:
	if not can_place(amount):
		return false
	chips -= amount
	return true


## 派彩：net 可正可负；负值时不允许把筹码扣成负数
func apply_net(net: int) -> void:
	chips += net
	if chips < 0:
		chips = 0


func refund(amount: int) -> void:
	chips += amount


func is_broke() -> bool:
	return chips < MIN_BET


func reset() -> void:
	chips = INITIAL
