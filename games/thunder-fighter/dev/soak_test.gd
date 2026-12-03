extends SceneTree
## 渲染 soak 测试：自动开局跑 600 帧，验证绘制与更新循环不报错。
## 用法（需要渲染，不要加 --headless）：
##   godot --path . --script res://dev/soak_test.gd

var game: Node = null
var frames := 0


func _initialize() -> void:
	game = load("res://scenes/game.tscn").instantiate()
	root.add_child(game)


func _process(_delta: float) -> bool:
	frames += 1
	if frames == 2:
		_save_shot("res://build/shot_title.png")
	if frames == 4:
		game.start_game()
	if frames == 6:
		game.world.wave = 5
		game.world._start_wave()
		if game.world.boss != null:
			game.world.boss["entering"] = false
			game.world.boss["pos"] = Vector2(270.0, 220.0)
			game.world.boss["timer"] = 0.0
	if frames == 12:
		_save_shot("res://build/shot_game.png")
	if frames == 120:
		_save_shot("res://build/shot_boss.png")
	if frames == 180:
		_save_shot("res://build/shot_late.png")
	if frames % 120 == 0:
		print("[soak] frame=", frames,
			" wave=", game.world.wave,
			" enemies=", game.world.enemies.size(),
			" bullets=", game.world.player_bullets.size(),
			" score=", game.world.score_board.score)
	if frames >= 600:
		print("===== SOAK PASSED =====")
		quit(0)
		return true
	return false


func _save_shot(res_path: String) -> void:
	var image: Image = root.get_texture().get_image()
	if image == null:
		return
	var err := image.save_png(res_path)
	print("[shot] ", res_path, " err=", err)