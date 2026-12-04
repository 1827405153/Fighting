extends RefCounted
## AC-6 分牌：上限 4 手、每手独立结算、拆 A 单张且按 1:1。

func _flow(ranks: Array) -> GameFlow:
	var f := GameFlow.new(13, 1000)
	f.shoe.force_order(ranks)
	return f


func run(t: TestContext) -> void:
	# 普通分牌：8+8 → 两手
	var f := _flow(["8", "9", "8", "7", "3", "2", "5"])
	f.begin(100)
	t.eq(f.can_split(), true, "8+8 可拆")
	f.act("split")
	t.eq(f.hands.size(), 2, "拆成两手")
	t.eq(f.hands[0].bet, 100, "第一手注额 100")
	t.eq(f.hands[1].bet, 100, "第二手注额 100")
	t.eq(f.hands[0].from_split, true, "标记 from_split")
	t.eq(f.hands[0].card_count(), 2, "拆后每手补一张")
	t.eq(f.bankroll.chips, 800, "拆牌扣第二注后 800")

	f.act("stand")
	f.act("stand")
	t.eq(f.state, "settled", "两手停牌后结算")
	t.eq(f.results.size(), 2, "两手各自结算")

	# 拆 A：每手仅一张，21 按 1:1（不是 3:2）
	var a := _flow(["A", "9", "A", "7", "K", "Q", "5"])
	a.begin(100)
	a.act("split")
	t.eq(a.hands.size(), 2, "拆 A 成两手")
	t.eq(a.hands[0].card_count(), 2, "拆 A 后每手两张（A + 一张）")
	t.eq(a.hands[0].split_aces, true, "标记 split_aces")
	t.eq(a.hands[0].stood, true, "拆 A 后自动停牌")
	t.eq(a.hands[0].total(), 21, "A+K = 21")
	t.eq(a.hands[0].is_blackjack(), false, "拆 A 的 21 不是黑杰克")
	t.eq(a.state, "settled", "拆 A 后直接进入庄家与结算")
	for r in a.results:
		if r["outcome"] != "push":
			t.eq(r["profit"] <= a.hands[0].bet, true, "拆 A 的 21 最多按 1:1")

	# 4 手上限：连续拆 8
	var m := _flow(["8", "9", "8", "7", "8", "8", "8", "8", "8", "8"])
	m.begin(100)
	m.act("split")
	t.eq(m.hands.size(), 2, "第一次拆 → 2 手")
	m.act("split")
	t.eq(m.hands.size(), 3, "第二次拆 → 3 手")
	m.act("split")
	t.eq(m.hands.size(), 4, "第三次拆 → 4 手")
	t.eq(m.can_split(), false, "4 手后禁止再拆")
	var over := m.act("split")
	t.eq(over["ok"], false, "第 5 手被拒绝")
