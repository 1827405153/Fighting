extends RefCounted
## AC-3 峰值、AC-5 排行榜持久化与排序。

const TEST_PATH := "res://.test_leaderboard.cfg"


func run(t: TestContext) -> void:
	var lb := Leaderboard.new(TEST_PATH)
	lb.clear()
	lb.load_entries()
	t.eq(lb.entries.size(), 0, "初始为空榜")

	# AC-3 峰值跟踪
	var peak := 0
	for chips in [5000, 4000, 7000, 3000]:
		peak = Leaderboard.next_peak(peak, chips)
	t.eq(peak, 7000, "峰值取最大 7000")

	# 写入与排序
	lb.add(7000, 3000)
	lb.add(5000, 5000)
	lb.add(9000, 100)
	var top := lb.top(8)
	t.eq(top.size(), 3, "三条记录")
	t.eq(int(top[0]["peak"]), 9000, "按峰值降序：第一条 9000")
	t.eq(int(top[1]["peak"]), 7000, "第二条 7000")
	t.eq(int(top[2]["peak"]), 5000, "第三条 5000")
	t.eq(int(top[0]["final"]), 100, "记录同时保留最终金额")

	# 持久化往返
	var lb2 := Leaderboard.new(TEST_PATH)
	lb2.load_entries()
	t.eq(lb2.entries.size(), 3, "重新加载后仍有 3 条")
	t.eq(int(lb2.top(1)[0]["peak"]), 9000, "重新加载后排序一致")

	# 16 条上限
	lb2.clear()
	lb2.load_entries()
	for i in 20:
		lb2.add(1000 + i, 500 + i)
	t.eq(lb2.entries.size(), 16, "超过 16 条被截断")
	t.eq(int(lb2.top(1)[0]["peak"]), 1019, "保留最高峰值 1019")

	# 展示前 8 条
	t.eq(lb2.top(8).size(), 8, "展示前 8 条")
	t.eq(lb2.top(3).size(), 3, "top(3) 返回 3 条")

	# 峰值不得低于最终金额（领了救急金也算峰值）
	var e := lb2.add(500, 1200)
	t.eq(int(e["peak"]), 1200, "峰值自动不小于最终金额")

	lb2.clear()
