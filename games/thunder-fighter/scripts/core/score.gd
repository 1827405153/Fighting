extends RefCounted
## 计分与连击：2.5 秒窗口，倍率 1–5x，受击清零。纯逻辑，可单测。

const COMBO_WINDOW := 2.5
const MAX_MULTIPLIER := 5
const WAVE_BONUS := 500

const BASE_POINTS := {
	"diver": 100,
	"strafer": 150,
	"zigzag": 200,
	"turret": 250,
	"tank": 400,
	"boss": 2000,
}

var score := 0
var combo := 0
var max_combo := 0
var multiplier := 1
var last_kill := -1000.0


func reset() -> void:
	score = 0
	combo = 0
	max_combo = 0
	multiplier = 1
	last_kill = -1000.0


func register_kill(kind: String, now: float) -> int:
	var gap := now - last_kill
	if gap >= 0.0 and gap <= COMBO_WINDOW:
		combo += 1
	else:
		combo = 1
	last_kill = now
	max_combo = maxi(max_combo, combo)
	multiplier = clampi(1 + combo / 10, 1, MAX_MULTIPLIER)
	var base := int(BASE_POINTS.get(kind, 0))
	var points := base * multiplier
	score += points
	return points


func register_hit() -> void:
	combo = 0
	multiplier = 1
	last_kill = -1000.0


func add_wave_bonus(wave: int, no_damage: bool) -> int:
	var points := WAVE_BONUS * maxi(1, wave)
	if no_damage:
		points *= 2
	score += points
	return points


func add_flat(points: int) -> void:
	score += maxi(0, points)
