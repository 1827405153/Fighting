extends RefCounted
## AC-1 点数计算：A 的软硬取值、多 A、JQK=10、边界。

const CASES := [
	[["A"], 11, true],
	[["A", "A"], 12, true],
	[["A", "A", "A"], 13, true],
	[["A", "A", "9"], 21, true],
	[["A", "9"], 20, true],
	[["A", "6"], 17, true],
	[["A", "6", "10"], 17, false],
	[["A", "10"], 21, true],
	[["A", "K"], 21, true],
	[["A", "5", "5"], 21, true],
	[["A", "5", "6"], 12, false],
	[["A", "A", "5"], 17, true],
	[["K", "Q"], 20, false],
	[["K", "Q", "J"], 30, false],
	[["10", "9"], 19, false],
	[["10", "10"], 20, false],
	[["2", "3"], 5, false],
	[["2", "3", "4", "5"], 14, false],
	[["7", "8"], 15, false],
	[["7", "8", "9"], 24, false],
	[["A", "2", "3", "4", "5"], 15, false],
	[["A", "2", "3", "4", "5", "6"], 21, false],
	[["A", "2", "3", "4", "5", "6", "7"], 28, false],
	[["2", "2"], 4, false],
	[["2", "2", "A"], 15, true],
	[["3", "A"], 14, true],
	[["9", "9"], 18, false],
	[["9", "9", "3"], 21, false],
	[["9", "9", "4"], 22, false],
	[["5", "5", "A"], 21, true],
	[["5", "5", "A", "A"], 12, false],
	[["J", "A"], 21, true],
	[["Q", "A", "5"], 16, false],
	[["K", "A", "5"], 16, false],
	[["10", "A", "9"], 20, false],
	[["6", "A"], 17, true],
	[["6", "A", "10"], 17, false],
	[["4", "4", "4"], 12, false],
	[["A", "4", "4", "4"], 13, false],
	[["A", "A", "A", "A"], 14, true],
	[["10", "10", "A"], 21, false],
	[["10", "10", "A", "A"], 22, false],
]


func run(t: TestContext) -> void:
	for c in CASES:
		var ranks: Array = c[0]
		var expected: int = c[1]
		var soft: bool = c[2]
		var h := Hand.new(0)
		for r in ranks:
			h.add({"rank": String(r), "suit": "spade"})
		var label := " ".join(PackedStringArray(ranks))
		t.eq(h.total(), expected, "total(%s)" % label)
		t.eq(h.is_soft(), soft, "soft(%s)" % label)

	# 黑杰克判定
	var bj := Hand.new(0)
	bj.add({"rank": "A", "suit": "spade"})
	bj.add({"rank": "K", "suit": "heart"})
	t.eq(bj.is_blackjack(), true, "A+K 是黑杰克")

	var split_bj := Hand.new(0)
	split_bj.from_split = true
	split_bj.add({"rank": "A", "suit": "spade"})
	split_bj.add({"rank": "K", "suit": "heart"})
	t.eq(split_bj.is_blackjack(), false, "分牌后的 21 不是黑杰克")

	var three := Hand.new(0)
	three.add({"rank": "7", "suit": "spade"})
	three.add({"rank": "7", "suit": "heart"})
	three.add({"rank": "7", "suit": "club"})
	t.eq(three.is_blackjack(), false, "三张 21 不是黑杰克")

	# 爆牌
	var bust := Hand.new(0)
	bust.add({"rank": "K", "suit": "spade"})
	bust.add({"rank": "Q", "suit": "heart"})
	bust.add({"rank": "2", "suit": "club"})
	t.eq(bust.is_bust(), true, "22 爆牌")
