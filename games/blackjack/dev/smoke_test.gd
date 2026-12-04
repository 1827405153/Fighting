extends SceneTree
## 场景冒烟测试：AC-1 领取本金 / AC-2 救急金 / AC-6 按钮几何 / AC-13 键盘全通 / AC-14 帧率。
## 跑法：godot --path . --script res://dev/smoke_test.gd

var table: Node2D
var failures: Array = []
var checks := 0


func _initialize() -> void:
	table = load("res://main.tscn").instantiate()
	root.add_child(table)
	_run()


func _check(cond: bool, label: String) -> void:
	checks += 1
	if cond:
		print("[PASS] ", label)
	else:
		failures.append(label)
		print("[FAIL] ", label)


func _key(code: int) -> void:
	var ev := InputEventKey.new()
	ev.keycode = code
	ev.physical_keycode = code
	ev.pressed = true
	Input.parse_input_event(ev)
	var up := InputEventKey.new()
	up.keycode = code
	up.physical_keycode = code
	up.pressed = false
	Input.parse_input_event(up)


func _wait(sec: float) -> void:
	await create_timer(sec).timeout


func _run() -> void:
	await _wait(0.4)
	_check(table.phase == "title", "初始在标题页")

	# AC-1 领取本金
	_key(KEY_SPACE)
	await _wait(0.25)
	_check(table.phase == "claim", "标题页后进入领取页")
	_key(KEY_SPACE)
	await _wait(0.8)
	_check(table.phase == "betting", "领取后进入下注")
	_check(table.flow.bankroll.chips == 5000, "本金为 5000")
	_check(table.session_peak == 5000, "峰值初始化为 5000")

	# AC-6 按钮几何
	var consts: Dictionary = table.get_script().get_script_constant_map()
	var by: float = consts["BUTTON_Y"]
	var bh: float = consts["BUTTON_H"]
	var py: float = consts["PLAYER_Y"]
	var chip_row_y: float = consts["CHIP_ROW_Y"]
	var ch: float = consts["CARD_H"]
	_check(by >= 540.0 and by + bh <= 602.0, "按钮行位于 y∈[540,602]（实际 %.0f）" % by)
	_check(py + ch / 2.0 <= 500.0, "玩家手牌底边 ≤ 500（实际 %.0f）" % (py + ch / 2.0))

	# AC-1/AC-2 筹码按钮与梭哈
	await _wait(0.25)
	var all_in_rect := Rect2()
	for b in table._buttons:
		var r: Rect2 = b["rect"]
		if absf(r.position.y - chip_row_y) < 1.0 and r.position.x > 700.0:
			all_in_rect = r
	_check(all_in_rect.size.x > 0.0, "找到 ALL IN 筹码按钮")
	if all_in_rect.size.x > 0.0:
		var click := InputEventMouseButton.new()
		click.button_index = MOUSE_BUTTON_LEFT
		click.pressed = true
		click.position = all_in_rect.get_center()
		Input.parse_input_event(click)
		await _wait(0.3)
		_check(table.bet == table.flow.bankroll.chips, "ALL IN 把注额设为全部余额")

	# AC-4 自动纠正
	table.flow.bankroll.chips = 300
	table._clamp_bet()
	await _wait(0.2)
	_check(table.bet <= 300, "余额降到 300 后注额自动纠正（实际 %d）" % table.bet)
	table.flow.bankroll.chips = 5000
	table._set_bet(50)
	await _wait(0.15)

	# AC-2/3/4/5 科乐美秘技 ↑↑↓↓←→←→BA
	var seq := [KEY_UP, KEY_UP, KEY_DOWN, KEY_DOWN, KEY_LEFT, KEY_RIGHT, KEY_LEFT, KEY_RIGHT, KEY_B, KEY_A]
	var chips_before: int = table.flow.bankroll.chips
	var phase_before: String = table.phase
	var bet_before: int = table.bet
	for k in seq:
		_key(k)
	await _wait(0.4)
	_check(table.flow.bankroll.chips == chips_before + 10000,
			"科乐美秘技 +10,000（%d → %d）" % [chips_before, table.flow.bankroll.chips])
	_check(table.session_peak >= table.flow.bankroll.chips, "峰值同步更新")
	_check(table.phase == phase_before, "触发不改变游戏阶段")
	_check(table.message == "KONAMI CODE", "显示 KONAMI CODE")
	_check(table.bet == bet_before, "↑↑↓↓ 净变化为 0，注额不变")

	var chips_after: int = table.flow.bankroll.chips
	for k in seq:
		_key(k)
	await _wait(0.4)
	_check(table.flow.bankroll.chips == chips_after, "同一会话第二次触发不加钱")
	_check(table.sub_message == "CHEAT ALREADY USED", "第二次给出明确提示")

	var before_bet: int = table.bet
	_key(KEY_UP)
	await _wait(0.15)
	_check(table.bet == before_bet + 10, "↑ 加注 10")

	_key(KEY_SPACE)
	await _wait(2.2)
	_check(table.phase in ["player", "settled", "insurance"], "发牌后进入可操作状态")

	if table.phase == "insurance":
		_key(KEY_SPACE)
		await _wait(0.4)
	if table.phase == "player":
		_key(KEY_S)
		await _wait(2.4)
	_check(table.phase == "settled", "停牌后完成结算")
	_check(table.message != "", "结算有结果文字")
	_check(table.session_peak >= table.flow.bankroll.chips, "峰值不低于当前筹码")

	# AC-2 救急金
	table.flow.bankroll.chips = 0
	table.phase = "out"
	table._claim_bailout()
	await _wait(0.5)
	_check(table.flow.bankroll.chips == 1000, "救急金 +1000")
	_check(table.phase == "betting", "领取救急金后回到下注")

	# AC-4 结束会话（只写一条）
	var before_count: int = table.leaderboard.entries.size()
	table._end_session()
	await _wait(0.3)
	_check(table.phase == "leaderboard", "结束后进入排行榜")
	_check(table.leaderboard.entries.size() == before_count + 1, "写入一条记录")
	table._end_session()
	await _wait(0.2)
	_check(table.leaderboard.entries.size() == before_count + 1, "同一会话不重复写入")

	# 回归：排行榜按钮必须正确注册（曾因上一界面的按钮残影导致点不动）
	await _wait(0.3)
	_check(table._buttons.size() == 2, "排行榜只有 2 个按钮（实际 %d）" % table._buttons.size())
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	click.position = Vector2(527, 577)
	Input.parse_input_event(click)
	await _wait(0.35)
	_check(table.phase == "claim", "点 PLAY AGAIN 回到领取页（实际 %s）" % table.phase)

	# AC-14 帧率
	var t0 := Time.get_ticks_usec()
	for i in 300:
		await process_frame
	var avg_ms := float(Time.get_ticks_usec() - t0) / 300.0 / 1000.0
	print("[info] 平均帧时间 %.2f ms（%.1f FPS）" % [avg_ms, 1000.0 / maxf(avg_ms, 0.001)])
	_check(avg_ms <= 16.7, "平均帧时间 ≤ 16.7ms（60 FPS）")

	print("")
	if failures.is_empty():
		print("===== ALL CHECKS PASSED =====")
		print("  共 %d 项场景检查" % checks)
		quit(0)
	else:
		print("===== %d CHECK(S) FAILED =====" % failures.size())
		for f in failures:
			print("  - ", f)
		quit(1)
