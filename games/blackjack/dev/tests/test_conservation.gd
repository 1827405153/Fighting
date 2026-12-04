extends RefCounted
## AC-8 筹码守恒：1000 手随机对局。
##   手内（未结算）：筹码 + 桌上未结算注 == 该手开牌前的筹码
##   全局（结算后）：筹码 == 初始筹码 + 累计收益

func run(t: TestContext) -> void:
	var flow := GameFlow.new(4242, 100000)
	var rng := RandomNumberGenerator.new()
	rng.seed = 20261204

	var hands_played := 0
	var sum_profit := 0
	var invariant_breaks := 0
	var negative_chips := 0
	var stuck := 0

	while hands_played < 1000 and flow.state != "out_of_chips":
		var baseline: int = flow.bankroll.chips
		var bet := 10 * rng.randi_range(1, 10)
		if bet > flow.bankroll.chips:
			bet = 10
		if flow.begin(bet)["ok"] == false:
			break

		# 手内不变量：只在本手尚未结算时成立
		if flow.state != "settled":
			if flow.bankroll.chips + flow.table_total() != baseline:
				invariant_breaks += 1

		var guard := 0
		while flow.state != "settled" and guard < 60:
			guard += 1
			var acts := flow.allowed()
			if acts.has("no_insurance"):
				flow.act("no_insurance")
				continue
			var total: int = flow.hands[flow.active].total()
			if acts.has("double") and (total == 9 or total == 10 or total == 11):
				flow.act("double")
				continue
			if acts.has("hit") and total < 17:
				flow.act("hit")
				continue
			if acts.has("stand"):
				flow.act("stand")
				continue
			break

		if flow.state != "settled":
			stuck += 1
			break

		# 结算后：筹码变化必须等于本手净收益
		var hand_profit := 0
		for r in flow.results:
			hand_profit += int(r["profit"])
		sum_profit += hand_profit
		if flow.bankroll.chips != baseline + hand_profit:
			invariant_breaks += 1

		if flow.bankroll.chips < 0:
			negative_chips += 1

		hands_played += 1
		flow.next_hand()

	t.eq(hands_played, 1000, "完成 1000 手")
	t.eq(stuck, 0, "没有卡死的手")
	t.eq(invariant_breaks, 0, "无筹码守恒破坏")
	t.eq(negative_chips, 0, "筹码从未为负")
	t.eq(flow.bankroll.chips, 100000 + sum_profit, "累计收益与筹码变化一致")
