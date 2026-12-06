extends SceneTree
## 单元测试入口。纯逻辑，不建场景树，全量必须 < 5 秒（AGENTS.md §6）。
## 跑法：godot --headless --path . --script res://dev/tests/run_tests.gd

const SUITES := [
	"res://dev/tests/test_scoring.gd",
	"res://dev/tests/test_dealer.gd",
	"res://dev/tests/test_payout.gd",
	"res://dev/tests/test_actions.gd",
	"res://dev/tests/test_split.gd",
	"res://dev/tests/test_insurance.gd",
	"res://dev/tests/test_conservation.gd",
	"res://dev/tests/test_leaderboard.gd",
	"res://dev/tests/test_betting.gd",
	"res://dev/tests/test_input_sequence.gd",
]


func _initialize() -> void:
	var total_pass := 0
	var total_fail := 0
	var all_failures: Array = []
	var t0 := Time.get_ticks_msec()

	for path in SUITES:
		var script: GDScript = load(path)
		if script == null:
			print("  [缺] ", path)
			total_fail += 1
			continue
		var suite: RefCounted = script.new()
		var ctx := TestContext.new(path.get_file().get_basename())
		suite.run(ctx)
		total_pass += ctx.passed
		total_fail += ctx.failed
		for f in ctx.failures:
			all_failures.append(f)
		var mark := "OK  " if ctx.failed == 0 else "FAIL"
		print("  [%s] %-22s %3d 通过  %3d 失败" % [mark, ctx.suite, ctx.passed, ctx.failed])

	var ms := Time.get_ticks_msec() - t0
	print("")
	if all_failures.is_empty():
		print("===== ALL CHECKS PASSED =====")
		print("  共 %d 条断言，耗时 %d ms" % [total_pass, ms])
		quit(0)
	else:
		print("===== %d CHECK(S) FAILED =====" % total_fail)
		for f in all_failures:
			print("  - ", f)
		quit(1)
