extends Node2D
## 掉落物：星星（加分）或炸弹（扣命）。完全用 _draw 画，不需要任何图片资源。

const STAR_COLOR := Color("ffd166")
const BOMB_COLOR := Color("ef476f")
const BOMB_DARK := Color("8e1c3b")

var kind: String = "star"
var radius: float = 14.0
var speed: float = 180.0
var spin: float = 0.0
var _dead: bool = false


func setup(p_kind: String, p_speed: float) -> void:
	kind = p_kind
	speed = p_speed * randf_range(0.88, 1.12)
	spin = randf_range(-3.0, 3.0)
	radius = 14.0 if kind == "star" else 17.0
	queue_redraw()


func _process(delta: float) -> void:
	position.y += speed * delta
	rotation += spin * delta
	if position.y > get_viewport_rect().size.y + 60.0:
		queue_free()


func is_catchable() -> bool:
	return not _dead


## 被玩家接到时调用：返回类型并自我销毁。
func collect() -> String:
	_dead = true
	var k := kind
	queue_free()
	return k


func _draw() -> void:
	if kind == "star":
		_draw_star()
	else:
		_draw_bomb()


func _draw_star() -> void:
	var pts := PackedVector2Array()
	for i in 10:
		var ang: float = -PI / 2.0 + float(i) * PI / 5.0
		var r: float = radius if i % 2 == 0 else radius * 0.46
		pts.append(Vector2(cos(ang), sin(ang)) * r)
	draw_colored_polygon(pts, STAR_COLOR)


func _draw_bomb() -> void:
	draw_circle(Vector2.ZERO, radius, BOMB_COLOR)
	draw_circle(Vector2.ZERO, radius * 0.62, BOMB_DARK)
	draw_circle(Vector2(-radius * 0.32, -radius * 0.34), radius * 0.18, Color(1, 1, 1, 0.65))
