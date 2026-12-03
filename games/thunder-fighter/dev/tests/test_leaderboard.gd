extends RefCounted
## shared/leaderboard_db.gd 单元测试：
## 名字规则、Top-N、同分排序、损坏回退、原子保存与备份恢复。

const Assert := preload("res://dev/tests/assert.gd")
const DB := preload("res://scripts/shared/leaderboard_db.gd")

const TEST_PATH := "res://build/test_leaderboard.json"


func setup(_tree: SceneTree) -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://build"))
	_cleanup()


func _new_board():
	return DB.new("test", 10, TEST_PATH)


func _cleanup() -> void:
	for suffix in ["", ".tmp", ".bak"]:
		var file_path: String = TEST_PATH + suffix
		if FileAccess.file_exists(file_path):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(file_path))


func test_name_rules() -> void:
	Assert.truthy(DB.is_valid_name("AB"), "2 字符合法")
	Assert.truthy(DB.is_valid_name("player 1"), "字母数字空格合法")
	Assert.falsy(DB.is_valid_name("A"), "1 字符非法")
	var long := "A".repeat(21)
	Assert.falsy(DB.is_valid_name(long), "21 字符非法")
	Assert.falsy(DB.is_valid_name("!!!"), "全是非法字符")
	Assert.eq(DB.sanitize_name("  ab-c_d!  "), "AB-C_D", "清洗与转大写")


func test_top_ten_and_order() -> void:
	var board = _new_board()
	for i in 12:
		board.add("P%d" % i, i * 100, 1, 0, 1000 + i)
	Assert.eq(board.entries.size(), 10, "截断到 Top-10")
	Assert.eq(board.entries[0]["score"], 1100, "最高分排第一")
	Assert.eq(board.entries[9]["score"], 200, "最低分留在榜内")


func test_tie_earlier_first() -> void:
	var board = _new_board()
	board.add("LATE", 500, 1, 0, 200)
	board.add("EARLY", 500, 1, 0, 100)
	Assert.eq(board.entries[0]["name"], "EARLY", "同分先到先排")


func test_rank_returned() -> void:
	var board = _new_board()
	board.add("AAA", 100, 1, 0, 1)
	var rank = board.add("BBB", 900, 2, 0, 2)
	Assert.eq(rank, 1, "高分返回第 1 名")


func test_corrupt_payload() -> void:
	var board = _new_board()
	Assert.falsy(board.load_from_text("not json"), "非法 JSON 返回 false")
	Assert.eq(board.entries.size(), 0, "损坏后空榜")
	Assert.falsy(board.load_from_text("{\"entries\": 5}"), "结构错误返回 false")
	Assert.eq(board.entries.size(), 0, "结构错误后空榜")


func test_round_trip() -> void:
	var board = _new_board()
	board.add("ACE", 1234, 7, 12, 999)
	var text = board.to_text()
	var other = _new_board()
	Assert.truthy(other.load_from_text(text), "反序列化成功")
	Assert.eq(other.entries.size(), 1, "一条记录")
	Assert.eq(other.entries[0]["name"], "ACE", "名字保留")
	Assert.eq(other.entries[0]["score"], 1234, "分数保留")
	Assert.eq(other.entries[0]["wave"], 7, "波次保留")


func test_atomic_save_and_reload() -> void:
	_cleanup()
	var board = _new_board()
	board.add("ACE", 1234, 7, 12, 999)
	Assert.truthy(board.save(), "保存成功")
	Assert.falsy(FileAccess.file_exists(TEST_PATH + ".tmp"), "临时文件已清理")

	var other = _new_board()
	Assert.truthy(other.load_saved(), "读取成功")
	Assert.eq(other.entries.size(), 1, "重启后仍有记录")
	Assert.eq(other.entries[0]["name"], "ACE", "名字保留")
	_cleanup()


func test_backup_fallback() -> void:
	_cleanup()
	var board = _new_board()
	board.add("FIRST", 500, 3, 5, 100)
	board.save()
	board.add("SECOND", 900, 4, 6, 200)
	board.save()

	var file := FileAccess.open(TEST_PATH, FileAccess.WRITE)
	file.store_string("{broken")
	file.close()

	var other = _new_board()
	Assert.truthy(other.load_saved(), "主档损坏时回退备份")
	Assert.eq(other.entries.size(), 1, "备份中保留上一次记录")
	Assert.eq(other.entries[0]["name"], "FIRST", "备份内容正确")
	_cleanup()
