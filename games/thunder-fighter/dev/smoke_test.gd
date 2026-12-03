extends SceneTree
## 场景冒烟测试：开局 → 生成 → 炸弹 → 命中加分 → 强制阵亡 → 名字入榜。
## 用法：godot --headless --path . --script res://dev/smoke_test.gd

var game: Node = null
var frame := 0


func _initialize() -> void:
	var packed = load("res://scenes/game.tscn")
	if packed == null:
		printerr("game.tscn 加载失败")
		quit(1)
		return
	game = packed.instantiate()
	root.add_child(game)


func _process(_delta: float) -> bool:
	frame += 1

	if frame == 2:
		game.start_game()
		print("[1] start_game -> state=", game.state)

	elif frame == 10:
		print("[2] wave=", game.world.wave, " enemies=", game.world.enemies.size())
		game.world.use_bomb()
		print("[3] bombs=", game.world.bombs, " enemy_bullets=", game.world.enemy_bullets.size())

	elif frame == 12:
		var target: Vector2 = game.world.player_pos + Vector2(0.0, -140.0)
		game.world.enemies.append({
			"hp": 1.0,
			"radius": 8.0,
			"kind": "diver",
			"score_kind": "diver",
			"pos": target,
			"base_x": target.x,
			"speed": 0.0,
			"vel": Vector2.ZERO,
			"t": 0.0,
			"fire_timer": 99.0,
			"fire_interval": 0.0,
		})

	elif frame == 40:
		print("[4] score after hit=", game.world.score_board.score)
		if game.world.score_board.score <= 0:
			printerr("[FAIL] 子弹命中后应有得分")
			quit(1)
			return true
		game.world.lives = 1
		game.world.invuln = 0.0
		game.world._hit_player()
		print("[5] lives=", game.world.lives, " state=", game.state)

	elif frame == 42:
		if game.state != game.State.GAMEOVER:
			printerr("[FAIL] 期望 GAME OVER，实际 state=", game.state)
			quit(1)
			return true
		game._begin_name_entry()
		game.name_text = "TESTER"
		game._submit("TESTER")
		print("[6] rank=", game.last_rank, " entries=", game.board.entries.size())

	elif frame == 44:
		if game.board.entries.is_empty():
			printerr("[FAIL] 排行榜没有记录")
			quit(1)
			return true
		print("[7] top1=", game.board.entries[0]["name"], " ", game.board.entries[0]["score"])
		print("===== ALL CHECKS PASSED =====")
		quit(0)
		return true

	return false
