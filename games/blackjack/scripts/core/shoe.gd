extends RefCounted
class_name Shoe
## 六副牌牌靴（312 张）。Fisher–Yates 洗牌，剩余 25% 时提示重洗。

const DECKS := 6
const RANKS := ["A", "2", "3", "4", "5", "6", "7", "8", "9", "10", "J", "Q", "K"]
const SUITS := ["spade", "heart", "diamond", "club"]
const RESHUFFLE_RATIO := 0.25

var _cards: Array = []
var _draw_index: int = 0
var _rng: RandomNumberGenerator


func _init(seed_value: int = -1) -> void:
	_rng = RandomNumberGenerator.new()
	if seed_value >= 0:
		_rng.seed = seed_value
	else:
		_rng.randomize()
	_build()


func _build() -> void:
	_cards.clear()
	for _d in DECKS:
		for s in SUITS:
			for r in RANKS:
				_cards.append({"rank": r, "suit": s})
	_draw_index = 0


func shuffle() -> void:
	_build()
	# Fisher–Yates
	for i in range(_cards.size() - 1, 0, -1):
		var j := _rng.randi_range(0, i)
		var tmp = _cards[i]
		_cards[i] = _cards[j]
		_cards[j] = tmp
	_draw_index = 0


func draw() -> Dictionary:
	if _draw_index >= _cards.size():
		shuffle()
	var card: Dictionary = _cards[_draw_index]
	_draw_index += 1
	return card


func total_cards() -> int:
	return _cards.size()


func remaining() -> int:
	return _cards.size() - _draw_index


func needs_reshuffle() -> bool:
	return float(remaining()) <= float(_cards.size()) * RESHUFFLE_RATIO


## 测试用：直接推入指定牌（从牌堆顶出牌）
func force_order(ranks: Array) -> void:
	# 把指定顺序的牌放到 _cards 最前（保持剩余牌随机）
	var forced: Array = []
	for r in ranks:
		forced.append({"rank": String(r), "suit": "spade"})
	var rest: Array = []
	for i in range(_draw_index, _cards.size()):
		rest.append(_cards[i])
	_cards = forced + rest
	_draw_index = 0
