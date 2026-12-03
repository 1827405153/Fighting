extends RefCounted
## weapon.gd 单元测试：等级配置、边界钳制、满级判断。

const Assert := preload("res://dev/tests/assert.gd")
const Weapon := preload("res://scripts/core/weapon.gd")


func setup(_tree: SceneTree) -> void:
	pass


func test_level_configs() -> void:
	Assert.eq(Weapon.config(1)["rate"], 8.0, "L1 射速")
	Assert.eq(Weapon.config(2)["rate"], 12.0, "L2 射速")
	Assert.eq(Weapon.config(3)["rate"], 16.0, "L3 射速")
	Assert.eq(Weapon.config(1)["center"], 1, "L1 单列")
	Assert.eq(Weapon.config(3)["center"], 3, "L3 三列")
	Assert.falsy(Weapon.config(1)["wing"], "L1 无侧翼")
	Assert.truthy(Weapon.config(3)["wing"], "L3 有侧翼")


func test_clamping() -> void:
	Assert.eq(Weapon.config(0)["rate"], 8.0, "等级 0 钳到 1")
	Assert.eq(Weapon.config(9)["rate"], 16.0, "等级 9 钳到 3")
	Assert.eq(Weapon.upgrade(3), 3, "满级不再升")
	Assert.eq(Weapon.upgrade(0), 1, "非法等级升到 1")


func test_max_level() -> void:
	Assert.falsy(Weapon.is_max(2), "2 级未满")
	Assert.truthy(Weapon.is_max(3), "3 级已满")
