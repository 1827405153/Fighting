extends SceneTree
## 无头冒烟测试：验证主场景能实例化、吃星星加分、撞炸弹扣命、归零后游戏结束。
## 用法：godot --headless --path . --script res://tools/smoke_test.gd

var main: Node = null
var frame: int = 0
var failures: Array[String] = []


func _initialize() -> void:
	var packed = load("res://main.tscn")
	if packed == null:
		_fail("main.tscn 加载失败")
		return
	main = packed.instantiate()
	root.add_child(main)
	print("[1] 场景实例化成功，顶层子节点数 = ", main.get_child_count())


func _process(_delta: float) -> bool:
	frame += 1

	if frame == 2:
		_expect(main.score == 0, "初始分数应为 0，实际 %d" % main.score)
		_expect(main.lives == 3, "初始生命应为 3，实际 %d" % main.lives)
		# 在玩家位置放一颗星星
		_place("star")

	elif frame == 4:
		_expect(main.score == 10, "吃到星星后分数应为 10，实际 %d" % main.score)

	elif frame == 5:
		_expect(main.lives == 3, "此时生命仍应为 3")

	elif frame == 6:
		_place("bomb")

	elif frame == 8:
		_expect(main.lives == 2, "撞到炸弹后生命应为 2，实际 %d" % main.lives)

	elif frame == 9:
		_place("bomb")
		_place("bomb")

	elif frame == 12:
		_expect(main.lives == 0, "连续两次炸弹后生命应为 0，实际 %d" % main.lives)
		_expect(main.running == false, "生命归零后 running 应为 false")
		_expect("GAME OVER" in main.center_label.text, "应显示 GAME OVER，实际: %s" % main.center_label.text)

	elif frame == 14:
		_report()
		return true

	return false


func _place(kind: String) -> void:
	var item = preload("res://scripts/item.gd").new()
	item.position = main.player.position
	main.add_child(item)
	item.setup(kind, 0.0)


func _expect(cond: bool, msg: String) -> void:
	if cond:
		print("[PASS] ", msg)
	else:
		failures.append(msg)
		print("[FAIL] ", msg)


func _fail(msg: String) -> void:
	failures.append(msg)
	print("[FAIL] ", msg)
	quit(1)


func _report() -> void:
	if failures.is_empty():
		print("\n===== ALL CHECKS PASSED =====")
		quit(0)
	else:
		print("\n===== %d CHECK(S) FAILED =====" % failures.size())
		quit(1)
