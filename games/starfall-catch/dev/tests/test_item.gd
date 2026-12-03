extends RefCounted
## item.gd 单元测试：类型、尺寸、速度范围、收集逻辑、下落与飞出屏幕。

const Assert := preload("res://dev/tests/assert.gd")
const ItemScript := preload("res://scripts/item.gd")

var _tree: SceneTree


func setup(tree: SceneTree) -> void:
	_tree = tree


func _new_item(kind: String, speed: float) -> Node:
	var item = ItemScript.new()
	_tree.root.add_child(item)
	item.setup(kind, speed)
	return item


func test_star_setup() -> void:
	var item := _new_item("star", 200.0)
	Assert.eq(item.kind, "star", "类型")
	Assert.eq(item.radius, 14.0, "星星半径")
	Assert.between(item.speed, 176.0, 224.0, "速度应在基础值 ±12% 内")
	Assert.between(item.spin, -3.0, 3.0, "自旋范围")
	item.free()


func test_bomb_setup() -> void:
	var item := _new_item("bomb", 200.0)
	Assert.eq(item.kind, "bomb", "类型")
	Assert.eq(item.radius, 17.0, "炸弹半径")
	item.free()


func test_collect_returns_kind() -> void:
	var item := _new_item("bomb", 100.0)
	Assert.truthy(item.is_catchable(), "初始应可被收集")
	var kind = item.collect()
	Assert.eq(kind, "bomb", "collect 应返回自身类型")
	Assert.falsy(item.is_catchable(), "收集后不应再接一次")


func test_falls_at_speed() -> void:
	var item := _new_item("star", 100.0)
	item.position = Vector2(100.0, 100.0)
	var before: float = item.position.y
	item._process(0.5)
	Assert.near(item.position.y - before, item.speed * 0.5, 0.01, "0.5 秒下落距离")
	item.free()


func test_freed_when_offscreen() -> void:
	var item := _new_item("star", 100.0)
	item.position = Vector2(100.0, item.get_viewport_rect().size.y + 100.0)
	item._process(0.016)
	Assert.truthy(item.is_queued_for_deletion(), "飞出屏幕后应排队删除")
