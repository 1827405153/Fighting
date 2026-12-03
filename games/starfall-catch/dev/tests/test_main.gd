extends RefCounted
## main.gd 单元测试：初始状态、加分、扣命、游戏结束、判定距离、生成范围。
## 直接调用内部方法，不依赖帧循环，因此单条用例在毫秒级完成。

const Assert := preload("res://dev/tests/assert.gd")
const MainScene := preload("res://main.tscn")
const ItemScript := preload("res://scripts/item.gd")

const SPAWN_MARGIN := 48.0
const CATCH_RADIUS := 36.0

var _tree: SceneTree


func setup(tree: SceneTree) -> void:
	_tree = tree


func _new_main() -> Node:
	var main = MainScene.instantiate()
	_tree.root.add_child(main)
	return main


func _place_at_player(main: Node, kind: String) -> Node:
	var item = ItemScript.new()
	item.position = main.player.position
	main.add_child(item)
	item.setup(kind, 0.0)
	return item


func test_initial_state() -> void:
	var main := _new_main()
	Assert.eq(main.score, 0, "初始分数")
	Assert.eq(main.lives, 3, "初始生命")
	Assert.truthy(main.running, "初始应处于运行中")
	Assert.truthy("SCORE 0" in main.score_label.text, "HUD 分数")
	Assert.truthy("LIVES 3" in main.score_label.text, "HUD 生命")
	main.free()


func test_star_scores_ten() -> void:
	var main := _new_main()
	_place_at_player(main, "star")
	main._check_catches()
	Assert.eq(main.score, 10, "吃到星星后分数")
	Assert.eq(main.lives, 3, "吃星星不应扣命")
	main.free()


func test_bomb_costs_a_life() -> void:
	var main := _new_main()
	_place_at_player(main, "bomb")
	main._check_catches()
	Assert.eq(main.lives, 2, "撞到炸弹后生命")
	Assert.truthy(main.flash > 0.0, "受击应有闪屏效果")
	main.free()


func test_game_over_when_last_life_lost() -> void:
	var main := _new_main()
	main.lives = 1
	main._update_hud()
	_place_at_player(main, "bomb")
	main._check_catches()
	Assert.eq(main.lives, 0, "生命应归零")
	Assert.falsy(main.running, "生命归零后应停止运行")
	Assert.truthy("GAME OVER" in main.center_label.text, "应显示 GAME OVER")
	main.free()


func test_far_item_is_ignored() -> void:
	var main := _new_main()
	var item = ItemScript.new()
	item.position = main.player.position + Vector2(CATCH_RADIUS + 100.0, 0.0)
	main.add_child(item)
	item.setup("star", 0.0)
	main._check_catches()
	Assert.eq(main.score, 0, "判定范围外不应加分")
	Assert.truthy(item.is_catchable(), "判定范围外不应被收集")
	main.free()


func test_spawn_stays_inside_bounds() -> void:
	var main := _new_main()
	var width: float = main.get_viewport_rect().size.x
	for i in 30:
		main._spawn_item()
	for child in main.get_children():
		if not child.has_method("is_catchable"):
			continue
		Assert.between(child.position.x, SPAWN_MARGIN, width - SPAWN_MARGIN, "生成点 x 越界")
		Assert.near(child.position.y, -40.0, 0.01, "生成点 y")
	main.free()


func test_spawn_produces_both_kinds() -> void:
	var main := _new_main()
	var kinds := {}
	for i in 200:
		main._spawn_item()
	for child in main.get_children():
		if child.has_method("is_catchable"):
			kinds[child.get("kind")] = true
	Assert.truthy(kinds.has("star"), "200 次生成中应出现星星")
	Assert.truthy(kinds.has("bomb"), "200 次生成中应出现炸弹")
	main.free()
