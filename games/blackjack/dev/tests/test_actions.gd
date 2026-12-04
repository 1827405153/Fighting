extends RefCounted
## AC-5 加倍：仅两张牌可用、加倍后只补一张、筹码扣减正确。

func _flow(ranks: Array) -> GameFlow:
	var f := GameFlow.new(11, 1000)
	f.shoe.force_order(ranks)
	return f


func run(t: TestContext) -> void:
	# 11 点加倍，补到 21，庄家 19 → 赢
	var f := _flow(["5", "9", "6", "10", "10"])
	f.begin(100)
	t.eq(f.can_double(), true, "两张牌可加倍")
	var r := f.act("double")
	t.eq(r["ok"], true, "double 执行成功")
	t.eq(f.hands[0].bet, 200, "注额翻倍到 200")
	t.eq(f.hands[0].doubled, true, "标记 doubled")
	t.eq(f.hands[0].card_count(), 3, "加倍后只有 3 张（补 1 张）")
	t.eq(f.hands[0].total(), 21, "5+6+10 = 21")
	t.eq(f.results[0]["outcome"], "win", "21 vs 19 赢")
	t.eq(f.bankroll.chips, 1200, "净赢 200（注额翻倍）")

	# 三张牌后禁止加倍
	var g := _flow(["5", "9", "6", "10", "2", "3"])
	g.begin(100)
	g.act("hit")
	t.eq(g.hands[0].card_count(), 3, "已三张")
	t.eq(g.can_double(), false, "三张牌禁止加倍")
	var bad := g.act("double")
	t.eq(bad["ok"], false, "非法 double 被拒绝")
	t.eq(bad["error"], "cannot_double", "错误码 cannot_double")

	# 筹码不足时禁止加倍
	var h := _flow(["5", "9", "6", "10"])
	h.bankroll.chips = 100
	h.begin(100)
	t.eq(h.bankroll.chips, 0, "下注后筹码为 0")
	t.eq(h.can_double(), false, "筹码不足禁止加倍")

	# 下注合法性（spec 003：上限改为余额，600 现在合法）
	var i1 := _flow(["5", "9", "6", "10"])
	t.eq(i1.begin(15)["ok"], false, "非 10 倍数（且非梭哈）被拒绝")
	var i2 := _flow(["5", "9", "6", "10"])
	t.eq(i2.begin(5)["ok"], false, "低于最小注被拒绝")
	var i3 := _flow(["5", "9", "6", "10"])
	t.eq(i3.begin(1005)["ok"], false, "超过余额被拒绝")
	var i4 := _flow(["5", "9", "6", "10"])
	t.eq(i4.begin(600)["ok"], true, "600 合法（500 上限已取消）")
	var i5 := _flow(["5", "9", "6", "10"])
	t.eq(i5.begin(10)["ok"], true, "最小注合法")
