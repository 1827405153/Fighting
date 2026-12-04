extends RefCounted
## AC-1 步进、AC-2 梭哈、AC-4 自动纠正（spec 003）。

# ---- AC-1 步进 ----

func run(t: TestContext) -> void:
	# 常规 ±10
	t.eq(Bankroll.next_bet(50, 10, 5000), 60, "50 +10 = 60")
	t.eq(Bankroll.next_bet(50, -10, 5000), 40, "50 −10 = 40")
	t.eq(Bankroll.next_bet(10, -10, 5000), 10, "最小注不会被减到 10 以下")

	# Shift 大步进 ±100
	t.eq(Bankroll.next_bet(50, 100, 5000), 150, "50 +100 = 150")
	t.eq(Bankroll.next_bet(50, -100, 5000), 10, "50 −100 夹到最小注")

	# 上界 = 余额
	t.eq(Bankroll.next_bet(4990, 100, 5000), 5000, "超过余额时夹到 5000")
	t.eq(Bankroll.next_bet(5000, 10, 5000), 5000, "已是余额上限")

	# ---- AC-2 梭哈 ----
	t.eq(Bankroll.legal(5000, 5000), true, "梭哈 5000 合法")
	t.eq(Bankroll.legal(5050, 5050), true, "非整十余额也能梭哈（5050）")
	t.eq(Bankroll.is_all_in(5050, 5050), true, "识别为梭哈")
	t.eq(Bankroll.legal(15, 1000), false, "15 既非整十也非梭哈 → 非法")
	t.eq(Bankroll.legal(5, 1000), false, "低于最小注 → 非法")
	t.eq(Bankroll.legal(1001, 1000), false, "超过余额 → 非法")

	# ---- AC-3 上限已取消 ----
	var f := GameFlow.new(7, 1000)
	t.eq(f.bankroll.can_place(600), true, "600 不再被 500 上限挡住")
	var f2 := GameFlow.new(7, 1000)
	f2.shoe.force_order(["10", "9", "7", "10"])
	t.eq(f2.begin(1000)["ok"], true, "梭哈全部余额可以发牌")
	t.eq(f2.bankroll.chips, 0, "梭哈后余额为 0")

	# ---- AC-4 自动纠正 ----
	t.eq(Bankroll.clamp_bet(500, 300), 300, "余额 300 → 注额降到 300")
	t.eq(Bankroll.clamp_bet(500, 305), 300, "余额 305 → 降到 300（整十）")
	t.eq(Bankroll.clamp_bet(500, 5), 0, "余额不足最小注 → 注额 0")
	t.eq(Bankroll.clamp_bet(50, 5000), 50, "注额合法时不动")
	t.eq(Bankroll.clamp_bet(3, 5000), 10, "注额低于最小注 → 提到 10")
	t.eq(Bankroll.clamp_bet(5050, 5050), 5050, "梭哈状态保持不变")
