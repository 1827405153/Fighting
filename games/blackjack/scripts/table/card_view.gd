extends Node2D
class_name CardView
## 矢量卡牌绘制。
## 零位图素材（AC-9）：牌面、牌背、花色、投影全部由 _draw() 生成。
## 任意缩放锐利（AC-10）：所有几何以 110×154 设计单位定义，靠节点 scale 放大。
##
## 用法：
##   var c := CardView.new()
##   c.rank = "A"; c.suit = "spade"; c.face_up = true
##   c.scale = Vector2(2.5, 2.5)     # 放大到 275×385
##   add_child(c)

# ---- 设计尺寸 ----
const DESIGN_W := 110.0
const DESIGN_H := 154.0

# ---- 调色板（design.md §7.1）----
const IVORY := Color("f7f3e8")
const IVORY_EDGE := Color("e3d9c0")
const INK := Color("12161a")
const RED := Color("c8102e")
const GOLD := Color("d4af37")
const GOLD_LIGHT := Color("f3e3a3")
const GOLD_DARK := Color("8c6b1f")
const BACK_BG := Color("4a0e1e")
const BACK_LINE := Color(0.83, 0.69, 0.22, 0.18)

# ---- 牌面数据 ----
var rank: String = "A"          # A,2..10,J,Q,K
var suit: String = "spade"      # spade, heart, diamond, club
var face_up: bool = true

var _font: Font
var _font_bold: Font


func _ready() -> void:
	_font = _load_font("res://fonts/georgia.ttf")
	_font_bold = _load_font("res://fonts/georgiab.ttf")


func _load_font(path: String) -> Font:
	if ResourceLoader.exists(path):
		var f := load(path)
		if f is Font:
			return f
	return ThemeDB.fallback_font


func red_suit() -> bool:
	return suit == "heart" or suit == "diamond"


func suit_color() -> Color:
	return RED if red_suit() else INK


func _draw() -> void:
	if face_up:
		_draw_face()
	else:
		_draw_back()


# ============================================================
#  牌面
# ============================================================

func _draw_face() -> void:
	var body := Rect2(-DESIGN_W / 2.0, -DESIGN_H / 2.0, DESIGN_W, DESIGN_H)

	# 1. 投影：三层偏移圆角矩形叠加，模拟柔影（无真实模糊）
	_rounded(_offset(body, Vector2(0, 6)), 9, Color(0, 0, 0, 0.12))
	_rounded(_offset(body, Vector2(0, 10)), 10, Color(0, 0, 0, 0.08))
	_rounded(_offset(body, Vector2(0, 14)), 11, Color(0, 0, 0, 0.05))

	# 2. 牌身 + 内描边
	_rounded(body, 8, IVORY, 1, IVORY_EDGE)

	# 3. 内框：所有牌一道极淡金线，J/Q/K 再加一道更明显的
	_rounded(body.grow(-5.0), 5, Color(0, 0, 0, 0), 1,
			Color(GOLD_DARK.r, GOLD_DARK.g, GOLD_DARK.b, 0.20))
	if rank == "J" or rank == "Q" or rank == "K":
		_rounded(body.grow(-9.0), 4, Color(0, 0, 0, 0), 1,
				Color(GOLD_DARK.r, GOLD_DARK.g, GOLD_DARK.b, 0.45))

	# 4. 角标：左上，右下旋转 180°
	_draw_corner(Vector2(-46, -62))
	draw_set_transform(Vector2.ZERO, PI, Vector2.ONE)
	_draw_corner(Vector2(-46, -62))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	# 5. 中央图案
	if rank == "A":
		_draw_suit(Vector2(0, 0), 31.0, suit_color())
	elif rank == "J" or rank == "Q" or rank == "K":
		_draw_court()
	else:
		_draw_pips(int(rank))


func _draw_corner(origin: Vector2) -> void:
	var c := suit_color()
	# "10" 比其他角标宽，字号收小才不越界
	var size := 20 if rank == "10" else 22
	_draw_text(rank, origin + Vector2(0, 24), _font_bold, size, c, HORIZONTAL_ALIGNMENT_LEFT)
	# 花色跟随角标实际宽度居中（"10" 比 "A" 宽，固定偏移会压在数字上）
	var w := 0.0
	if _font_bold != null:
		w = _font_bold.get_string_size(rank, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	_draw_suit(origin + Vector2(w * 0.5, 36), 13.0, c)


const PIP_ROWS := [-36.0, -18.0, 0.0, 18.0, 36.0]
const PIP_COLS := [-16.0, 0.0, 16.0]

const PIPS := {
	2: [[1, 0], [1, 4]],
	3: [[1, 0], [1, 2], [1, 4]],
	4: [[0, 0], [2, 0], [0, 4], [2, 4]],
	5: [[0, 0], [2, 0], [1, 2], [0, 4], [2, 4]],
	6: [[0, 0], [2, 0], [0, 2], [2, 2], [0, 4], [2, 4]],
	7: [[0, 0], [2, 0], [1, 1], [0, 2], [2, 2], [0, 4], [2, 4]],
	8: [[0, 0], [2, 0], [1, 1], [0, 2], [2, 2], [1, 3], [0, 4], [2, 4]],
	9: [[0, 0], [2, 0], [0, 1], [2, 1], [1, 2], [0, 3], [2, 3], [0, 4], [2, 4]],
	10: [[0, 0], [2, 0], [0, 1], [2, 1], [0, 2], [2, 2], [0, 3], [2, 3], [0, 4], [2, 4]],
}


func _draw_pips(value: int) -> void:
	if not PIPS.has(value):
		return
	var c := suit_color()
	for cell in PIPS[value]:
		var px: float = PIP_COLS[cell[0]]
		var py: float = PIP_ROWS[cell[1]]
		var inverted: bool = py > 0.5
		if inverted:
			draw_set_transform(Vector2(px, py), PI, Vector2.ONE)
			_draw_suit(Vector2.ZERO, 10.0, c)
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		else:
			_draw_suit(Vector2(px, py), 10.0, c)


func _draw_court() -> void:
	var c := suit_color()
	var gold_soft := Color(GOLD_DARK.r, GOLD_DARK.g, GOLD_DARK.b, 0.45)
	var fill := Color(GOLD.r, GOLD.g, GOLD.b, 0.16)

	# Art Deco 角花：每角一对短线
	for p in [Vector2(-46, -68), Vector2(46, -68), Vector2(46, 68), Vector2(-46, 68)]:
		var sx: float = 1.0 if p.x > 0.0 else -1.0
		var sy: float = 1.0 if p.y > 0.0 else -1.0
		draw_line(p, p + Vector2(-sx * 17.0, 0), gold_soft, 1.0)
		draw_line(p, p + Vector2(0, -sy * 17.0), gold_soft, 1.0)

	# 冠冕：同一族，J=1 尖 / Q=3 尖 / K=5 尖
	var spikes := 1
	if rank == "Q":
		spikes = 3
	elif rank == "K":
		spikes = 5
	_draw_coronet(spikes, fill, gold_soft)

	# 冠冕下的花色徽章
	_draw_suit(Vector2(0, 44), 13.0, c)


## 冠冕：底带 + N 个尖 + 尖顶圆珠。全部几何，无贴图。
func _draw_coronet(spikes: int, fill: Color, line: Color) -> void:
	var half := 25.0
	var base_top := 12.0
	var base_h := 9.0
	var peak_y := -30.0

	# 尖
	for i in spikes:
		var t := 0.5
		if spikes > 1:
			t = float(i) / float(spikes - 1)
		var px := -half + t * half * 2.0
		# 中间最高，两侧依次降低
		var h := peak_y + absf(t - 0.5) * 22.0
		var tri := PackedVector2Array([
			Vector2(px - 8.0, base_top),
			Vector2(px + 8.0, base_top),
			Vector2(px, h),
		])
		draw_colored_polygon(tri, fill)
		draw_polyline(PackedVector2Array([tri[0], tri[2], tri[1]]), line, 1.0)
		draw_circle(Vector2(px, h - 2.0), 2.6, line)

	# 底带
	var band := Rect2(-half, base_top, half * 2.0, base_h)
	draw_rect(band, fill, true)
	draw_rect(band, line, false, 1.0)
	# 底带中缝
	draw_line(Vector2(-half + 4.0, base_top + base_h * 0.5),
			Vector2(half - 4.0, base_top + base_h * 0.5),
			Color(line.r, line.g, line.b, 0.55), 1.0)


# ============================================================
#  牌背
# ============================================================

func _draw_back() -> void:
	var body := Rect2(-DESIGN_W / 2.0, -DESIGN_H / 2.0, DESIGN_W, DESIGN_H)

	_rounded(_offset(body, Vector2(0, 6)), 9, Color(0, 0, 0, 0.12))
	_rounded(_offset(body, Vector2(0, 10)), 10, Color(0, 0, 0, 0.08))
	_rounded(_offset(body, Vector2(0, 14)), 11, Color(0, 0, 0, 0.05))

	_rounded(body, 8, BACK_BG, 1, GOLD_DARK)

	# 45° 金色网格：两组斜线，逐条用 Liang–Barsky 裁到牌内
	var inset := body.grow(-4.0)
	var step := 9.0
	var h := inset.size.y
	var t := inset.position.x - h
	while t < inset.end.x + h:
		var seg := _clip_segment(Vector2(t, inset.position.y), Vector2(t + h, inset.end.y), inset)
		if seg.size() == 2:
			draw_line(seg[0], seg[1], BACK_LINE, 1.0)
		t += step

	t = inset.position.x - h
	while t < inset.end.x + h:
		var seg := _clip_segment(Vector2(t, inset.end.y), Vector2(t + h, inset.position.y), inset)
		if seg.size() == 2:
			draw_line(seg[0], seg[1], Color(BACK_LINE.r, BACK_LINE.g, BACK_LINE.b, 0.10), 1.0)
		t += step

	# 中央菱形徽记 + 21
	draw_set_transform(Vector2.ZERO, PI / 4.0, Vector2.ONE)
	_rounded(Rect2(-21, -21, 42, 42), 3, Color(0, 0, 0, 0), 1, GOLD)
	_rounded(Rect2(-17, -17, 34, 34), 2, Color(0, 0, 0, 0), 1,
			Color(GOLD.r, GOLD.g, GOLD.b, 0.5))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	_draw_text_centered("21", Vector2(0, 0), _font_bold, 22, GOLD_LIGHT)


# ============================================================
#  基元
# ============================================================

func _rounded(rect: Rect2, radius: int, color: Color,
		border: int = 0, border_color: Color = Color(0, 0, 0, 0)) -> void:
	var sb := StyleBoxFlat.new()
	sb.bg_color = color
	sb.set_corner_radius_all(radius)
	sb.set_border_width_all(border)
	if border > 0:
		sb.border_color = border_color
	draw_style_box(sb, rect)


## Liang–Barsky 线段裁剪：返回 [a, b] 或空数组（完全在矩形外）。
## _draw() 没有裁剪能力，牌背网格必须自己裁。
func _clip_segment(p0: Vector2, p1: Vector2, rect: Rect2) -> Array:
	var d := p1 - p0
	var t0 := 0.0
	var t1 := 1.0
	var checks := [
		[-d.x, p0.x - rect.position.x],
		[d.x, rect.end.x - p0.x],
		[-d.y, p0.y - rect.position.y],
		[d.y, rect.end.y - p0.y],
	]
	for c in checks:
		var p: float = c[0]
		var q: float = c[1]
		if absf(p) < 1e-9:
			if q < 0.0:
				return []
		else:
			var r := q / p
			if p < 0.0:
				t0 = maxf(t0, r)
			else:
				t1 = minf(t1, r)
			if t0 > t1:
				return []
	return [p0 + d * t0, p0 + d * t1]


## 四种花色全部由点集构成（无贴图）。
func _draw_suit(center: Vector2, size: float, color: Color) -> void:
	match suit:
		"heart":
			draw_colored_polygon(_heart(center, size), color)
		"diamond":
			draw_colored_polygon(_diamond(center, size), color)
		"spade":
			var h := _heart(center, size * 0.92)
			var rotated := PackedVector2Array()
			for p in h:
				rotated.append(center - (p - center))
			draw_colored_polygon(rotated, color)
			# 茎
			draw_colored_polygon(PackedVector2Array([
				center + Vector2(-size * 0.10, size * 0.30),
				center + Vector2(size * 0.10, size * 0.30),
				center + Vector2(size * 0.18, size * 0.62),
				center + Vector2(-size * 0.18, size * 0.62),
			]), color)
		"club":
			var r := size * 0.34
			draw_circle(center + Vector2(0, -size * 0.26), r, color)
			draw_circle(center + Vector2(-size * 0.33, size * 0.10), r, color)
			draw_circle(center + Vector2(size * 0.33, size * 0.10), r, color)
			draw_colored_polygon(PackedVector2Array([
				center + Vector2(-size * 0.10, size * 0.22),
				center + Vector2(size * 0.10, size * 0.22),
				center + Vector2(size * 0.18, size * 0.62),
				center + Vector2(-size * 0.18, size * 0.62),
			]), color)
		_:
			draw_circle(center, size * 0.4, color)


## 经典心形曲线：x = 16sin³t, y = -(13cos t − 5cos2t − 2cos3t − cos4t)
func _heart(center: Vector2, size: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	var n := 40
	var scale := size / 32.0
	for i in n:
		var t := TAU * float(i) / float(n)
		var hx := 16.0 * pow(sin(t), 3.0)
		var hy := -(13.0 * cos(t) - 5.0 * cos(2.0 * t) - 2.0 * cos(3.0 * t) - cos(4.0 * t))
		# 曲线纵向范围约 -17..12，整体下移让视觉重心居中
		pts.append(center + Vector2(hx, hy + 2.5) * scale)
	return pts


func _diamond(center: Vector2, size: float) -> PackedVector2Array:
	var h := size * 0.52
	var w := size * 0.36
	return PackedVector2Array([
		center + Vector2(0, -h), center + Vector2(w, 0),
		center + Vector2(0, h), center + Vector2(-w, 0),
	])


func _draw_text(text: String, pos: Vector2, font: Font, size: int,
		color: Color, align: int = HORIZONTAL_ALIGNMENT_LEFT) -> void:
	if font == null:
		return
	draw_string(font, pos, text, align, -1, size, color)


func _draw_text_centered(text: String, center: Vector2, font: Font, size: int,
		color: Color) -> void:
	if font == null:
		return
	var w := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	var asc := font.get_ascent(size)
	var desc := font.get_descent(size)
	draw_string(font, Vector2(center.x - w / 2.0, center.y + (asc - desc) / 2.0),
			text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, color)

## Rect2 没有 translated()，自己实现偏移。
func _offset(r: Rect2, d: Vector2) -> Rect2:
	return Rect2(r.position + d, r.size)