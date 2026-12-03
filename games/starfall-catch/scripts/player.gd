extends Node2D
## 玩家飞船：左右移动，边界内夹紧，带一点转向倾斜。

const SPEED := 560.0
const EDGE_MARGIN := 64.0

var _dir: float = 0.0
var _tilt: float = 0.0


func _process(delta: float) -> void:
	if Input.is_action_pressed("ui_left") or Input.is_key_pressed(KEY_A):
		_dir = -1.0
	elif Input.is_action_pressed("ui_right") or Input.is_key_pressed(KEY_D):
		_dir = 1.0
	else:
		_dir = 0.0

	var width: float = get_viewport_rect().size.x
	position.x = clampf(
		position.x + _dir * SPEED * delta,
		EDGE_MARGIN,
		maxf(EDGE_MARGIN, width - EDGE_MARGIN)
	)

	_tilt = lerpf(_tilt, _dir * 0.16, minf(1.0, delta * 12.0))
	rotation = _tilt


func _draw() -> void:
	var hull := PackedVector2Array([
		Vector2(0, -28), Vector2(24, 20), Vector2(0, 10), Vector2(-24, 20)
	])
	draw_colored_polygon(hull, Color("4cc9f0"))

	var cockpit := PackedVector2Array([
		Vector2(0, -14), Vector2(12, 14), Vector2(0, 6), Vector2(-12, 14)
	])
	draw_colored_polygon(cockpit, Color("f8f9fa"))

	# 尾焰
	var flame := PackedVector2Array([
		Vector2(-8, 20), Vector2(0, 34), Vector2(8, 20)
	])
	draw_colored_polygon(flame, Color(1, 0.72, 0.3, 0.85))
