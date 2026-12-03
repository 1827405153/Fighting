extends RefCounted
## 难度曲线：HP / 速度 / 弹速随波次增长，30 波封顶。纯逻辑，可单测。

const MAX_WAVE := 30
const HP_GROWTH := 1.08
const SPEED_GROWTH := 1.06
const BULLET_GROWTH := 1.04
const MAX_ENEMIES := 40


static func clamp_wave(wave: int) -> int:
	return clampi(wave, 1, MAX_WAVE)


static func hp_mult(wave: int) -> float:
	return pow(HP_GROWTH, clamp_wave(wave) - 1)


static func speed_mult(wave: int) -> float:
	return pow(SPEED_GROWTH, clamp_wave(wave) - 1)


static func bullet_mult(wave: int) -> float:
	return pow(BULLET_GROWTH, clamp_wave(wave) - 1)


static func enemy_count(wave: int) -> int:
	return mini(MAX_ENEMIES, 6 + 2 * clamp_wave(wave))


static func is_boss_wave(wave: int) -> bool:
	return wave > 0 and wave % 5 == 0


static func boss_index(wave: int) -> int:
	return maxi(1, wave / 5)


static func boss_hp(wave: int) -> float:
	var index := boss_index(wave)
	return 260.0 * (1.0 + 0.18 * (index - 1))
