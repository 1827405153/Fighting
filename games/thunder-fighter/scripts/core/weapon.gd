extends RefCounted
## 武器等级配置：射速 / 伤害 / 弹道数量。纯逻辑，可单测。

const MAX_LEVEL := 3
const WING_DAMAGE := 0.5
const WING_ANGLE := 0.35
const BULLET_SPEED := 900.0

const LEVELS := [
	{"rate": 8.0, "damage": 1.0, "center": 1, "wing": false},
	{"rate": 12.0, "damage": 1.0, "center": 2, "wing": false},
	{"rate": 16.0, "damage": 1.0, "center": 3, "wing": true},
]


static func config(level: int) -> Dictionary:
	return LEVELS[clampi(level, 1, MAX_LEVEL) - 1]


static func upgrade(level: int) -> int:
	return clampi(level + 1, 1, MAX_LEVEL)


static func is_max(level: int) -> bool:
	return level >= MAX_LEVEL
