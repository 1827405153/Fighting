extends RefCounted
## difficulty.gd 单元测试：增长公式、封顶、敌机数量、Boss 参数。

const Assert := preload("res://dev/tests/assert.gd")
const Difficulty := preload("res://scripts/core/difficulty.gd")


func setup(_tree: SceneTree) -> void:
	pass


func test_hp_growth() -> void:
	Assert.near(Difficulty.hp_mult(1), 1.0, 0.0001, "第 1 波 HP 倍率")
	Assert.near(Difficulty.hp_mult(5), pow(1.08, 4), 0.0001, "第 5 波 HP 倍率")


func test_growth_caps_at_30() -> void:
	Assert.near(Difficulty.hp_mult(30), Difficulty.hp_mult(31), 0.0001, "HP 30 波封顶")
	Assert.near(Difficulty.speed_mult(30), Difficulty.speed_mult(99), 0.0001, "速度封顶")
	Assert.near(Difficulty.bullet_mult(30), Difficulty.bullet_mult(40), 0.0001, "弹速封顶")


func test_enemy_count() -> void:
	Assert.eq(Difficulty.enemy_count(1), 8, "第 1 波敌机数")
	Assert.eq(Difficulty.enemy_count(5), 16, "第 5 波敌机数")
	Assert.eq(Difficulty.enemy_count(20), 40, "第 20 波封顶")
	Assert.eq(Difficulty.enemy_count(30), 40, "第 30 波仍封顶")


func test_boss_waves() -> void:
	Assert.truthy(Difficulty.is_boss_wave(5), "第 5 波是 Boss")
	Assert.falsy(Difficulty.is_boss_wave(6), "第 6 波不是 Boss")
	Assert.eq(Difficulty.boss_index(10), 2, "第 10 波是第 2 个 Boss")
	Assert.near(Difficulty.boss_hp(5), 800.0, 0.01, "首个 Boss 血量")
	Assert.near(Difficulty.boss_hp(10), 800.0 * 1.15, 0.01, "第二个 Boss 血量")
