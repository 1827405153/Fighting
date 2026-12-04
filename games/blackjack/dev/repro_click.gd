extends SceneTree
## 复现"排行榜点 PLAY AGAIN 卡住"。
## 跑法：godot --path . --script res://dev/repro_click.gd --quit-after 2000

var table: Node2D


func _initialize() -> void:
	table = load("res://main.tscn").instantiate()
	root.add_child(table)
	_run()


func _wait(s: float) -> void:
	await create_timer(s).timeout


func _run() -> void:
	await _wait(0.4)
	table._claim_bankroll()
	await _wait(0.8)
	print("[repro] phase=", table.phase, " chips=", table.flow.bankroll.chips)

	# 造一个已结算的局面再结束会话
	await table._deal(50)
	await _wait(2.0)
	print("[repro] after deal phase=", table.phase)

	table._end_session()
	await _wait(0.4)
	print("[repro] phase=", table.phase, " buttons=", table._buttons.size())
	for i in table._buttons.size():
		var b: Dictionary = table._buttons[i]
		print("   button[%d] rect=%s" % [i, str(b["rect"])])

	# 模拟点击 PLAY AGAIN 的中心 (527, 577)
	var ev := InputEventMouseButton.new()
	ev.button_index = MOUSE_BUTTON_LEFT
	ev.pressed = true
	ev.position = Vector2(527, 577)
	Input.parse_input_event(ev)

	await _wait(0.5)
	print("[repro] 点击后 phase=", table.phase, " chips=", table.flow.bankroll.chips,
			" lb=", table.leaderboard.entries.size())
	print("[repro] flow.state=", table.flow.state)

	# 帧率采样，检测是否真的卡住
	var t0 := Time.get_ticks_usec()
	for i in 120:
		await process_frame
	var avg := float(Time.get_ticks_usec() - t0) / 120.0 / 1000.0
	print("[repro] 平均帧时间 %.2f ms" % avg)
	quit(0)
