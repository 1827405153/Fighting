extends RefCounted
## leaderboard.gd 单元测试：名字规则、Top-10、同分排序、损坏回退、序列化。

const Assert := preload("res://dev/tests/assert.gd")
const Leaderboard := preload("res://scripts/core/leaderboard.gd")


func setup(_tree: SceneTree) -> void:
	pass


func test_name_rules() -> void:
	Assert.truthy(Leaderboard.is_valid_name("AB"), "2 字符合法")
	Assert.truthy(Leaderboard.is_valid_name("player 1"), "字母数字空格合法")
	Assert.falsy(Leaderboard.is_valid_name("A"), "1 字符非法")
	var long := "A".repeat(21)
	Assert.falsy(Leaderboard.is_valid_name(long), "21 字符非法")
	Assert.falsy(Leaderboard.is_valid_name("!!!"), "全是非法字符")
	Assert.eq(Leaderboard.sanitize_name("  ab-c_d!  "), "AB-C_D", "清洗与转大写")


func test_top_ten_and_order() -> void:
	var board = Leaderboard.new()
	for i in 12:
		board.add("P%d" % i, i * 100, 1, 0, 1000 + i)
	Assert.eq(board.entries.size(), 10, "截断到 Top-10")
	Assert.eq(board.entries[0]["score"], 1100, "最高分排第一")
	Assert.eq(board.entries[9]["score"], 200, "最低分留在榜内")


func test_tie_earlier_first() -> void:
	var board = Leaderboard.new()
	board.add("LATE", 500, 1, 0, 200)
	board.add("EARLY", 500, 1, 0, 100)
	Assert.eq(board.entries[0]["name"], "EARLY", "同分先到先排")


func test_rank_returned() -> void:
	var board = Leaderboard.new()
	board.add("AAA", 100, 1, 0, 1)
	var rank = board.add("BBB", 900, 2, 0, 2)
	Assert.eq(rank, 1, "高分返回第 1 名")


func test_corrupt_payload() -> void:
	var board = Leaderboard.new()
	Assert.falsy(board.load_from_text("not json"), "非法 JSON 返回 false")
	Assert.eq(board.entries.size(), 0, "损坏后空榜")
	Assert.falsy(board.load_from_text("{\"entries\": 5}"), "结构错误返回 false")
	Assert.eq(board.entries.size(), 0, "结构错误后空榜")


func test_round_trip() -> void:
	var board = Leaderboard.new()
	board.add("ACE", 1234, 7, 12, 999)
	var text = board.to_text()
	var other = Leaderboard.new()
	Assert.truthy(other.load_from_text(text), "反序列化成功")
	Assert.eq(other.entries.size(), 1, "一条记录")
	Assert.eq(other.entries[0]["name"], "ACE", "名字保留")
	Assert.eq(other.entries[0]["score"], 1234, "分数保留")
	Assert.eq(other.entries[0]["wave"], 7, "波次保留")
