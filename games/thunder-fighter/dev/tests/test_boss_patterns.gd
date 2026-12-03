extends RefCounted
## boss_patterns.gd 单元测试：扇形朝下、旋转角度数量、矩形判定边界。

const Assert := preload("res://dev/tests/assert.gd")
const BossPatterns := preload("res://scripts/core/boss_patterns.gd")


func setup(_tree: SceneTree) -> void:
	pass


func test_downward_fan() -> void:
	var angles = BossPatterns.downward_fan(5, 0.28)
	Assert.eq(angles.size(), 5, "扇形 5 发")
	for angle in angles:
		Assert.truthy(sin(angle) > 0.0, "扇形必须朝下（+y）")


func test_rotating_angles() -> void:
	var angles = BossPatterns.rotating_angles(0.35, 8)
	Assert.eq(angles.size(), 8, "旋转弹幕 8 发")
	Assert.truthy(absf(angles[0] - 0.35) < 0.0001, "起始角保留")


func test_hitbox_matches_visual() -> void:
	Assert.truthy(BossPatterns.hits(Vector2(0.0, 0.0), 3.0), "中心命中")
	Assert.truthy(BossPatterns.hits(Vector2(47.0, 20.0), 3.0), "边缘命中")
	Assert.truthy(BossPatterns.hits(Vector2(-47.0, -20.0), 3.0), "左下边缘命中")
	Assert.falsy(BossPatterns.hits(Vector2(60.0, 0.0), 3.0), "右侧超出未命中")
	Assert.falsy(BossPatterns.hits(Vector2(0.0, 30.0), 3.0), "下方超出未命中")
