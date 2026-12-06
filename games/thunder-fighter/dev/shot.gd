extends Node2D
## 截图工具：按状态依次出图（手机适配验收用）
## godot --path . --scene res://dev/shot.tscn --resolution 393x852

var game: Node


func _ready() -> void:
	game = load("res://scenes/game.tscn").instantiate()
	add_child(game)
	await _sleep(0.6)
	await _save("tf_title.png")

	game.start_game()
	await _sleep(0.9)
	# 模拟拖动，验证触屏移动
	var p := Vector2(200, 700)
	var t := InputEventScreenTouch.new()
	t.position = p
	t.pressed = true
	Input.parse_input_event(t)
	for i in 8:
		var d := InputEventScreenDrag.new()
		d.position = p
		d.relative = Vector2(-8.0, -6.0)
		Input.parse_input_event(d)
		await _sleep(0.02)
	await _sleep(0.5)
	await _save("tf_playing.png")

	var r := InputEventScreenTouch.new()
	r.position = p
	r.pressed = false
	Input.parse_input_event(r)

	# 序列横幅
	game.boost_used = false
	game._apply_boost()
	await _sleep(0.4)
	await _save("tf_boost.png")

	game._pause()
	await _sleep(0.3)
	await _save("tf_paused.png")

	game._on_game_over()
	await _sleep(0.3)
	await _save("tf_gameover.png")

	game._begin_name_entry()
	await _sleep(0.3)
	await _save("tf_name.png")

	game._submit("NOVA-07")
	await _sleep(0.3)
	await _save("tf_board.png")

	print("[shot] done vp=", game.vp, " mobile=", game.mobile, " landscape=", game.landscape)
	get_tree().quit()


func _sleep(t: float) -> void:
	await get_tree().create_timer(t).timeout


func _save(name: String) -> void:
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	print("[shot] ", name, " ", img.get_width(), "x", img.get_height(),
			" save=", img.save_png("res://samples/" + name) == OK)
