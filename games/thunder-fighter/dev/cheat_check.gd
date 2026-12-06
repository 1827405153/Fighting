extends SceneTree
## 秘籍场景检查（spec 010 AC-2/3）：效果数值 + 每局一次
## 用法：godot --headless --path . --script res://dev/cheat_check.gd

var passed := 0
var failed := 0


func _initialize() -> void:
	var game = load("res://scenes/game.tscn").instantiate()
	root.add_child(game)
	await process_frame
	await process_frame

	game.start_game()
	await process_frame

	# AC-2 效果
	game.world.weapon_level = 1
	game.world.bombs = 2
	game.world.invuln = 0.0
	game.cheat_used = false
	game._grant_cheat()
	_check(game.world.weapon_level == 3, "武器拉满（实际 %d）" % game.world.weapon_level)
	_check(game.world.bombs == 99, "炸弹 99（实际 %d）" % game.world.bombs)
	_check(game.world.invuln >= 5.0, "无敌 ≥5 秒（实际 %.1f）" % game.world.invuln)
	_check(game.cheat_used, "标记已使用秘籍")
	_check(game._cheat_msg == "KONAMI CODE", "横幅文案正确")

	# AC-3 每局一次
	game.world.weapon_level = 1
	game.world.bombs = 2
	game._grant_cheat()
	_check(game.world.weapon_level == 1 and game.world.bombs == 2, "第二次触发不生效")
	_check(game._cheat_msg == "CHEAT ALREADY USED", "重复输入提示已使用")

	# 重开一局后可以再用
	game.start_game()
	await process_frame
	_check(not game.cheat_used, "新一局重置秘籍状态")
	game._grant_cheat()
	_check(game.world.bombs == 99, "新一局可以再次触发")

	# AC-5 方向键仍能移动
	game.world.weapon_level = 1
	game.world.bombs = 2
	game.world.invuln = 0.0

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
