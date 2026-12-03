extends SceneTree
## 单元测试入口：自动发现并执行 dev/tests/test_*.gd 里的 test_* 方法。
## 用法（快速，通常 < 1 秒）：
##   godot --headless --path . --script res://dev/tests/run_tests.gd
## 退出码：0 全部通过；1 有失败或没有找到用例。

const Assert := preload("res://dev/tests/assert.gd")
const TESTS_DIR := "res://dev/tests"

var _passed := 0
var _failed := 0
var _done := false


## 在首帧执行：此时 root 已真正进入场景树，get_viewport_rect() 等调用才有效。
func _process(_delta: float) -> bool:
	if _done:
		return true
	_done = true
	_run_all()
	return true


func _run_all() -> void:
	var started := Time.get_ticks_msec()
	var suites := _discover()

	if suites.is_empty():
		printerr("没有找到任何测试文件（dev/tests/test_*.gd）")
		quit(1)
		return

	for path in suites:
		_run_suite(path)

	var elapsed := Time.get_ticks_msec() - started
	print("")
	if _failed == 0:
		print("===== ALL CHECKS PASSED — %d passed · %d ms =====" % [_passed, elapsed])
		quit(0)
	else:
		printerr("===== %d FAILED · %d passed · %d ms =====" % [_failed, _passed, elapsed])
		quit(1)


func _discover() -> Array[String]:
	var out: Array[String] = []
	var dir := DirAccess.open(TESTS_DIR)
	if dir == null:
		return out

	dir.list_dir_begin()
	var file_name := dir.get_next()
	while file_name != "":
		if not dir.current_is_dir() and file_name.begins_with("test_") and file_name.ends_with(".gd"):
			out.append(TESTS_DIR + "/" + file_name)
		file_name = dir.get_next()
	dir.list_dir_end()

	out.sort()
	return out


func _run_suite(path: String) -> void:
	var script: GDScript = load(path)
	if script == null:
		printerr("无法加载测试文件：", path)
		_failed += 1
		return

	var suite = script.new()
	if suite.has_method("setup"):
		suite.setup(self)

	print("▶ ", path.get_file())

	for method in suite.get_method_list():
		var test_name: String = method["name"]
		if not test_name.begins_with("test_"):
			continue

		Assert.errors.clear()
		var started := Time.get_ticks_usec()
		var result = suite.call(test_name)
		if result is String and result != "":
			Assert.errors.append(result)
		var ms := (Time.get_ticks_usec() - started) / 1000.0

		if Assert.errors.is_empty():
			_passed += 1
			print("  ✔ %s (%.2f ms)" % [test_name, ms])
		else:
			_failed += 1
			print("  ✘ %s (%.2f ms)" % [test_name, ms])
			for err in Assert.errors:
				print("      - ", err)
