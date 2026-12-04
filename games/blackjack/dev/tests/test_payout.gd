extends RefCounted
## AC-3 黑杰克 3:2、AC-4 平局退本金，以及输/爆牌/庄家爆牌。

func _flow(ranks: Array, seed_value: int = 7) -> GameFlow:
	var f := GameFlow.new(seed_value, 1000)
	f.shoe.force_order(ranks)
	return f


func run(t: TestContext) -> void:
	# AC-3 黑杰克 3:2：下注 100 → 1150
	var f := _flow(["A", "9", "K", "7"])
	var r := f.begin(100)
	t.eq(r["ok"], true, "begin 成功")
	t.eq(f.hands[0].is_blackjack(), true, "玩家是黑杰克")
	t.eq(f.state, "settled", "玩家黑杰克立即结算")
	t.eq(f.results[0]["outcome"], "blackjack", "结果 blackjack")
	t.eq(f.results[0]["profit"], 150, "黑杰克净赢 150")
	t.eq(f.bankroll.chips, 1150, "筹码 1000 → 1150")

	# AC-4 平局：玩家 17 vs 庄家 17
	var p := _flow(["10", "9", "7", "8"])
	p.begin(100)
	p.act("stand")
	t.eq(p.results[0]["outcome"], "push", "17 vs 17 是 push")
	t.eq(p.results[0]["profit"], 0, "push 净变 0")
	t.eq(p.bankroll.chips, 1000, "push 筹码不变")

	# 玩家赢：20 vs 19
	var w := _flow(["10", "9", "K", "10"])
	w.begin(100)
	w.act("stand")
	t.eq(w.results[0]["outcome"], "win", "20 vs 19 玩家赢")
	t.eq(w.results[0]["profit"], 100, "赢 1:1")
	t.eq(w.bankroll.chips, 1100, "筹码 1100")

	# 玩家输
	var l := _flow(["10", "9", "7", "10"])
	l.begin(100)
	# 玩家 17，庄家 19 → 直接 stand
	l.act("stand")
	t.eq(l.results[0]["outcome"], "lose", "17 vs 19 玩家输")
	t.eq(l.bankroll.chips, 900, "筹码 900")

	# 玩家爆牌
	var b := _flow(["10", "9", "6", "10", "K"])
	b.begin(100)
	b.act("hit")
	t.eq(b.hands[0].is_bust(), true, "16 + K = 26 爆牌")
	t.eq(b.results[0]["outcome"], "bust", "结果 bust")
	t.eq(b.bankroll.chips, 900, "爆牌损失注额")

	# 庄家爆牌：玩家 18 不动，庄家 16 + 9 = 25
	var d := _flow(["10", "9", "8", "7", "9"])
	d.begin(100)
	d.act("stand")
	t.eq(d.dealer.is_bust(), true, "庄家 16+9 爆牌")
	t.eq(d.results[0]["outcome"], "win", "庄家爆牌玩家赢")
	t.eq(d.bankroll.chips, 1100, "筹码 1100")

	# 双方黑杰克 → push
	var bb := _flow(["A", "A", "K", "K"])
	bb.begin(100)
	if bb.state == "insurance":
		bb.decline_insurance()
	t.eq(bb.results[0]["outcome"], "push", "双黑杰克 push")
	t.eq(bb.bankroll.chips, 1000, "push 退还本金")
