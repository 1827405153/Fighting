extends RefCounted
## AC-2 庄家 S17：<17 必须补牌，>=17 停牌，软 17 停牌。

func run(t: TestContext) -> void:
	# 软 17 必须停（A+6）
	var soft17 := Hand.new(0)
	soft17.add({"rank": "A", "suit": "spade"})
	soft17.add({"rank": "6", "suit": "heart"})
	t.eq(soft17.total(), 17, "A+6 = 17")
	t.eq(soft17.is_soft(), true, "A+6 是软手")
	t.eq(Rules.dealer_should_hit(soft17), false, "软 17 停牌（S17）")

	# 硬 16 必须补
	var h16 := Hand.new(0)
	h16.add({"rank": "10", "suit": "spade"})
	h16.add({"rank": "6", "suit": "heart"})
	t.eq(Rules.dealer_should_hit(h16), true, "硬 16 补牌")

	# 硬 17 停
	var h17 := Hand.new(0)
	h17.add({"rank": "9", "suit": "spade"})
	h17.add({"rank": "8", "suit": "heart"})
	t.eq(Rules.dealer_should_hit(h17), false, "硬 17 停牌")

	# 2000 组随机手牌：判定必须与 total()<17 完全一致
	var rng := RandomNumberGenerator.new()
	rng.seed = 20261204
	var ranks := ["A", "2", "3", "4", "5", "6", "7", "8", "9", "10", "J", "Q", "K"]
	var mismatches := 0
	for i in 2000:
		var h := Hand.new(0)
		var n := rng.randi_range(2, 6)
		for _k in n:
			h.add({"rank": ranks[rng.randi_range(0, ranks.size() - 1)], "suit": "club"})
		var expected := h.total() < 17
		if Rules.dealer_should_hit(h) != expected:
			mismatches += 1
	t.eq(mismatches, 0, "2000 组随机手牌的 S17 判定")

	# 软手不得因"软"而改变阈值：软 16 要补，软 17 停
	var soft16 := Hand.new(0)
	soft16.add({"rank": "A", "suit": "spade"})
	soft16.add({"rank": "5", "suit": "heart"})
	t.eq(Rules.dealer_should_hit(soft16), true, "软 16 补牌")
