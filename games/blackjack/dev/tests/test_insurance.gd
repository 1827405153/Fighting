extends RefCounted
## AC-7 保险：上限半注、庄家黑杰克赔 2:1、非黑杰克时保险判负。

func _flow(ranks: Array) -> GameFlow:
	var f := GameFlow.new(17, 1000)
	f.shoe.force_order(ranks)
	return f


func run(t: TestContext) -> void:
	# 庄家明 A，玩家 17，暗牌 K → 黑杰克
	var f := _flow(["10", "A", "7", "K"])
	f.begin(100)
	t.eq(f.state, "insurance", "明牌 A 触发保险阶段")
	t.eq(f.insurance_amount(), 50, "保险额是半注 50")
	t.eq(f.allowed().has("insurance"), true, "允许买保险")
	t.eq(f.allowed().has("no_insurance"), true, "允许不买")

	f.take_insurance()
	t.eq(f.state, "settled", "庄家黑杰克 → 立即结算")
	var ins_profit := 0
	for r in f.results:
		if r["outcome"] == "insurance":
			ins_profit = int(r["profit"])
	t.eq(ins_profit, 100, "保险赔 2:1 → +100")
	t.eq(f.bankroll.chips, 1000, "输注 100、保险赢 100 → 打平")

	# 不买保险，庄家黑杰克 → 只输注
	var g := _flow(["10", "A", "7", "K"])
	g.begin(100)
	g.decline_insurance()
	t.eq(g.state, "settled", "拒绝保险后立即结算")
	t.eq(g.bankroll.chips, 900, "只输 100")

	# 庄家非黑杰克：保险判负，牌局继续
	var h := _flow(["10", "A", "7", "9"])
	h.begin(100)
	h.take_insurance()
	t.eq(h.state, "player", "庄家非黑杰克 → 进入玩家回合")
	h.act("stand")
	t.eq(h.results.size(), 2, "手牌 + 保险各一条结果")
	var loss_profit := 0
	for r in h.results:
		if r["outcome"] == "insurance":
			loss_profit = int(r["profit"])
	t.eq(loss_profit, -50, "保险判负 -50")
	t.eq(h.bankroll.chips, 850, "输注 100 + 保险 50 = 850")

	# 明牌不是 A 时不提供保险
	var k := _flow(["10", "9", "7", "10"])
	k.begin(100)
	t.eq(k.state, "player", "明牌非 A 不进入保险阶段")
	t.eq(k.allowed().has("insurance"), false, "无保险选项")
