extends RefCounted
## score.gd 单元测试：基础分、连击窗口、倍率封顶、受击清零、波次奖励。

const Assert := preload("res://dev/tests/assert.gd")
const Score := preload("res://scripts/core/score.gd")


func setup(_tree: SceneTree) -> void:
	pass


func test_initial_state() -> void:
	var s = Score.new()
	Assert.eq(s.score, 0, "初始分数")
	Assert.eq(s.combo, 0, "初始连击")
	Assert.eq(s.multiplier, 1, "初始倍率")


func test_first_kill() -> void:
	var s = Score.new()
	var points = s.register_kill("diver", 1.0)
	Assert.eq(points, 100, "第一杀得分")
	Assert.eq(s.combo, 1, "连击 1")
	Assert.eq(s.multiplier, 1, "倍率 1")
	Assert.eq(s.score, 100, "总分")


func test_combo_window() -> void:
	var s = Score.new()
	s.register_kill("diver", 1.0)
	var second = s.register_kill("diver", 2.0)
	Assert.eq(s.combo, 2, "窗口内连击 2")
	Assert.eq(second, 100, "2 连击仍 1x")
	var third = s.register_kill("diver", 9.0)
	Assert.eq(s.combo, 1, "超时后连击重置")
	Assert.eq(third, 100, "重置后 1x")


func test_multiplier_caps() -> void:
	var s = Score.new()
	for i in 10:
		s.register_kill("diver", i * 0.1)
	Assert.eq(s.combo, 10, "10 连击")
	Assert.eq(s.multiplier, 2, "10 连击 2x")
	var points = s.register_kill("diver", 1.0)
	Assert.eq(points, 200, "2x 得分")

	for i in 60:
		s.register_kill("diver", 1.0 + i * 0.01)
	Assert.eq(s.multiplier, 5, "倍率封顶 5x")


func test_hit_resets_combo() -> void:
	var s = Score.new()
	s.register_kill("diver", 1.0)
	s.register_kill("diver", 1.1)
	s.register_hit()
	Assert.eq(s.combo, 0, "受击清零")
	Assert.eq(s.multiplier, 1, "受击倍率归 1")
	Assert.eq(s.max_combo, 2, "最大连击保留")


func test_wave_bonus() -> void:
	var s = Score.new()
	var normal = s.add_wave_bonus(3, false)
	Assert.eq(normal, 1500, "普通波次奖励")
	var perfect = s.add_wave_bonus(3, true)
	Assert.eq(perfect, 3000, "无伤双倍")
	Assert.eq(s.score, 4500, "累计分数")
