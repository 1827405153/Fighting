extends SceneTree
## 手机端专项检查（spec 009 AC-2/3/4/6/9）
## 用法：godot --headless --path . --resolution 393x852 --script res://dev/mobile_check.gd
## 需配合环境变量 BJ_MOBILE=1 模拟触屏设备。

var game: Node
var passed := 0
var failed := 0


func _initialize() -> void:
	game = load("res://scenes/game.tscn").instantiate()
	root.add_child(game)
	# headless 下窗口尺寸不一定跟随 --resolution，这里显式设定手机竖屏尺寸
	root.size = Vector2i(393, 852)
	await _frames(4)
	_check(game.mobile, "AC-2 触屏模式已启用（BJ_MOBILE=1）")
	_check(not game.landscape, "AC-1 竖屏下不显示转屏遮罩")

	var vp: Vector2 = game.vp
	# headless 的窗口固定为方形，方向断言交给截图验收（samples/tf_*.png）
	if int(vp.x) == int(vp.y):
		print("  [skip] headless 方形视口 %.0f×%.0f，方向由截图验收" % [vp.x, vp.y])
	else:
		_check(vp.y > vp.x, "AC-1 竖屏视口（%.0f×%.0f）" % [vp.x, vp.y])
	_check(game.landscape == (vp.x > vp.y * 1.05), "AC-1 横屏判定与视口一致")

	# AC-3：手机端没有聚焦
	game.start_game()
	await _frames(2)
	var has_focus_btn := false
	for b in game._buttons:
		if String(b.get("action", "")) == "focus":
			has_focus_btn = true
	_check(not has_focus_btn, "AC-3 手机端不存在 FOCUS 控件")

	# AC-2：拖动移动
	var p := Vector2(200.0, 700.0)
	var before: Vector2 = game.world.player_pos
	game._on_press(p)
	_check(game.world.touch_active, "AC-2 按下后进入拖动状态")
	for i in 6:
		game._on_drag(Vector2(-10.0, -8.0))
	await _frames(12)
	var after: Vector2 = game.world.player_pos
	var moved: Vector2 = after - before
	_check(moved.x < -20.0 and moved.y < -15.0,
			"AC-2 飞船跟随拖动（位移 %.1f, %.1f）" % [moved.x, moved.y])
	game._on_release()
	_check(not game.world.touch_active, "AC-2 松手后停止拖动")

	# AC-4：暂停
	game._pause()
	await _frames(2)
	_check(game.state == game.State.PAUSED, "AC-4 暂停状态")
	_check(not game.world.running, "AC-4 暂停时世界冻结")

	# AC-6/9：安全区与按钮尺寸
	var top_ok: bool = game.SAFE_TOP >= 12.0 and game.SAFE_BOTTOM >= 12.0
	_check(top_ok, "AC-6 安全区上下各留 ≥12 逻辑单位")
	_check(game.BTN_H >= 96.0, "AC-9 菜单按钮高度 ≥96（实际 %.0f）" % game.BTN_H)

	game._resume()
	game.start_game()
	await _frames(2)
	var pause_btn_ok := false
	for b in game._buttons:
		if String(b.get("action", "")) == "pause":
			var r: Rect2 = b["rect"]
			pause_btn_ok = r.size.x >= 56.0 and r.end.y <= vp.y - game.SAFE_BOTTOM
	_check(pause_btn_ok, "AC-9 暂停按钮 ≥56 且在安全区内")

	print("")
	if failed == 0:
		print("===== ALL CHECKS PASSED — %d passed =====" % passed)
		quit(0)
	else:
		print("===== %d CHECK(S) FAILED =====" % failed)
		quit(1)


func _check(cond: bool, label: String) -> void:
	if cond:
		passed += 1
		print("  [ok] ", label)
	else:
		failed += 1
		print("  [FAIL] ", label)


func _frames(n: int) -> void:
	for i in n:
		await process_frame
