extends Node2D
## 样张渲染器（T-12 人工验收点）。
## 跑法：godot --path . --scene res://dev/sample_cards.tscn
## 产物：res://samples/cards_sample.png
##
## 上面一行是放大 2.2 倍的样子（看细节），下面一行是 1:1 的真实游戏尺寸（看可读性）。

const OUT := "res://samples/cards_sample.png"

const FELT_CENTER := Color("1a5a47")
const FELT_EDGE := Color("0a2b22")
const GOLD := Color("d4af37")
const GOLD_LIGHT := Color("f3e3a3")


func _ready() -> void:
	_build()
	# 等两帧确保绘制完成再抓图
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	var err := img.save_png(OUT)
	print("[sample] saved=", err == OK, " size=", img.get_size())
	get_tree().quit()


func _build() -> void:
	_add_felt()

	# 大图：A♠ / 10♥ / K♦ / 牌背
	var specs := [
		{"rank": "A", "suit": "spade", "up": true},
		{"rank": "10", "suit": "heart", "up": true},
		{"rank": "K", "suit": "diamond", "up": true},
		{"rank": "Q", "suit": "club", "up": false},
	]
	var x := 190.0
	for s in specs:
		_add_card(s["rank"], s["suit"], s["up"], Vector2(x, 250), 2.2)
		x += 272.0

	# 分隔线
	var sep := Line2D.new()
	sep.points = PackedVector2Array([Vector2(120, 470), Vector2(1160, 470)])
	sep.width = 1.0
	sep.default_color = Color(GOLD.r, GOLD.g, GOLD.b, 0.35)
	add_child(sep)

	_add_label("1 : 1  ACTUAL SIZE", Vector2(120, 492), 15, Color(GOLD_LIGHT.r, GOLD_LIGHT.g, GOLD_LIGHT.b, 0.75))

	# 真实尺寸：三张 + 牌背
	var small := [
		{"rank": "A", "suit": "spade", "up": true},
		{"rank": "10", "suit": "heart", "up": true},
		{"rank": "K", "suit": "diamond", "up": true},
		{"rank": "Q", "suit": "club", "up": false},
	]
	var sx := 300.0
	for s in small:
		_add_card(s["rank"], s["suit"], s["up"], Vector2(sx, 610), 1.0)
		sx += 140.0

	_add_label("ART DECO  ·  ZERO-ASSET VECTOR CARDS  ·  v0.1 SAMPLE",
			Vector2(120, 690), 13, Color(GOLD.r, GOLD.g, GOLD.b, 0.55))


func _add_card(rank: String, suit: String, up: bool, pos: Vector2, s: float) -> void:
	var c := CardView.new()
	c.rank = rank
	c.suit = suit
	c.face_up = up
	c.position = pos
	c.scale = Vector2(s, s)
	add_child(c)


func _add_felt() -> void:
	var bg := ColorRect.new()
	bg.size = Vector2(1280, 720)
	bg.color = FELT_EDGE
	bg.z_index = -20
	add_child(bg)

	# 中央光：叠加 48 层同心圆近似径向渐变
	for i in 48:
		var t := 1.0 - float(i) / 48.0
		var r := 560.0 * t + 40.0
		var col := FELT_CENTER
		col.a = 0.055 * (1.0 - t) + 0.012
		var node := _CircleDraw.new()
		node.radius = r
		node.color = col
		node.position = Vector2(640, 330)
		node.z_index = -19
		add_child(node)

	# 四角暗角
	for corner in [Vector2(0, 0), Vector2(1280, 0), Vector2(0, 720), Vector2(1280, 720)]:
		var v := _Vignette.new()
		v.position = corner
		v.z_index = -18
		add_child(v)


func _add_label(text: String, pos: Vector2, size: int, color: Color) -> void:
	var l := Label.new()
	l.text = text
	l.position = pos
	var f: Font = null
	if ResourceLoader.exists("res://fonts/georgia.ttf"):
		f = load("res://fonts/georgia.ttf")
	if f:
		l.add_theme_font_override("font", f)
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	add_child(l)


class _CircleDraw extends Node2D:
	var radius: float = 100.0
	var color: Color = Color(1, 1, 1, 0.05)

	func _draw() -> void:
		draw_circle(Vector2.ZERO, radius, color)


class _Vignette extends Node2D:
	func _draw() -> void:
		# 每个角画一个大圆，向外淡出
		for i in 10:
			var a := 0.030 * (1.0 - float(i) / 10.0)
			draw_circle(Vector2.ZERO, 260.0 + float(i) * 26.0, Color(0.01, 0.05, 0.04, a))
