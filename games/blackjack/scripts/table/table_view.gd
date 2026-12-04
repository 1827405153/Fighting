extends Node2D
## 桌面与交互层（自适应版）。
## 逻辑基准 1280×720：纵向位置固定，横向以视口中心为准；非 16:9 时绒布铺满、内容居中。
## 触屏设备启用大控件布局；竖屏只显示转屏提示。

# ============================================================
#  调色板（design.md §7.1）
# ============================================================
const FELT_CENTER := Color("1a5a47")
const FELT_EDGE := Color("0a2b22")
const FELT_DARK := Color("030c09")
const GOLD := Color("d4af37")
const GOLD_LIGHT := Color("f3e3a3")
const GOLD_DARK := Color("8c6b1f")
const IVORY := Color("f7f3e8")
const TEAL := Color("3fd0c9")
const RED := Color("c8102e")
const INK := Color("12161a")

const CHIP_COLORS := {
	10: Color("4a6fa5"), 25: Color("2e8b57"), 50: Color("8c2f39"),
	100: Color("22262b"), 500: Color("5b3a8c"),
}

const CLAIM_AMOUNT := 5000
const BAILOUT_AMOUNT := 1000
const BASE_H := 720.0

# ============================================================
#  运行期布局（由 _relayout 填充）
# ============================================================
var vp := Vector2(1280, 720)
var cx := 640.0
var mobile := false
var portrait := false
var safe_bottom := 0.0

var CARD_W := 110.0
var CARD_H := 154.0
var CARD_SPACING := 84.0
var DEALER_Y := 132.0
var PLAYER_Y := 414.0
var BET_Y := 296.0
var BET_RADIUS := 44.0
var CHIP_ROW_Y := 490.0
var CHIP_BTN_W := 84.0
var CHIP_BTN_H := 36.0
var BUTTON_Y := 552.0
var BUTTON_W := 140.0
var BUTTON_H := 50.0
var FOOTER_Y := 668.0
var card_scale := 1.0
var f_label := 12
var f_btn := 16
var f_hint := 8
var f_hud := 30

# ============================================================
#  状态
# ============================================================
var flow: GameFlow
var audio: AudioManager
var leaderboard: Leaderboard
var phase: String = "title"
var bet: int = 50
var busy: bool = false
var message: String = ""
var sub_message: String = ""
var banner_scale: float = 0.85
var _banner_tween: Tween

var session_peak: int = 0
var session_recorded: bool = false
var lb_highlight: int = -1
var display_chips: float = 0.0
var _count_tween: Tween

var konami: Konami
var cheat_used: bool = false
var cheat_flash: float = 0.0
var cheat_banner: bool = false
var _overlay: ColorRect

var _dealer_nodes: Array = []
var _hand_nodes: Array = []
var _font_display: Font
var _font_ui: Font
var _font_ui_bold: Font

var _buttons: Array = []
var _pressed_rect := Rect2()
var _pressed_at: int = -1000
var _hover: Vector2 = Vector2(-9999, -9999)
var _last_click_ms: int = 0


func _ready() -> void:
	_font_display = _load_font("res://fonts/georgia.ttf", "res://fonts/georgiab.ttf")
	_font_ui = _load_font("res://fonts/segoeui.ttf", "res://fonts/segoeuib.ttf")
	_font_ui_bold = _load_font("res://fonts/segoeuib.ttf", "res://fonts/segoeuib.ttf")

	flow = GameFlow.new(randi())
	leaderboard = Leaderboard.new()
	leaderboard.load_entries()
	konami = Konami.new()

	audio = AudioManager.new()
	add_child(audio)

	_overlay = ColorRect.new()
	_overlay.color = Color(0, 0, 0, 0)
	_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_overlay.z_index = 50
	add_child(_overlay)

	mobile = DisplayServer.is_touchscreen_available() or OS.get_environment("BJ_MOBILE") == "1"
	_relayout()
	get_viewport().size_changed.connect(_on_viewport_resized)

	phase = "title"
	queue_redraw()


func _load_font(path: String, fallback: String) -> Font:
	for p in [path, fallback]:
		if ResourceLoader.exists(p):
			var f := load(p)
			if f is Font:
				return f
	return ThemeDB.fallback_font


# ============================================================
#  布局
# ============================================================

func _relayout() -> void:
	vp = get_viewport_rect().size
	cx = vp.x * 0.5
	portrait = vp.y > vp.x * 1.02

	if mobile:
		card_scale = 0.86
		CARD_W = 110.0 * card_scale
		CARD_H = 154.0 * card_scale
		CARD_SPACING = 72.0
		DEALER_Y = 108.0
		PLAYER_Y = 372.0
		BET_Y = 262.0
		BET_RADIUS = 38.0
		CHIP_ROW_Y = 462.0
		CHIP_BTN_W = 96.0
		CHIP_BTN_H = 62.0
		BUTTON_Y = 540.0
		BUTTON_W = 176.0
		BUTTON_H = 92.0
		FOOTER_Y = 690.0
		safe_bottom = 20.0
		f_label = 15
		f_btn = 22
		f_hint = 11
		f_hud = 46
	else:
		card_scale = 1.0
		CARD_W = 110.0
		CARD_H = 154.0
		CARD_SPACING = 84.0
		DEALER_Y = 132.0
		PLAYER_Y = 414.0
		BET_Y = 296.0
		BET_RADIUS = 44.0
		CHIP_ROW_Y = 490.0
		CHIP_BTN_W = 84.0
		CHIP_BTN_H = 36.0
		BUTTON_Y = 552.0
		BUTTON_W = 140.0
		BUTTON_H = 50.0
		FOOTER_Y = 668.0
		safe_bottom = 0.0
		f_label = 12
		f_btn = 16
		f_hint = 8
		f_hud = 30

	# 视口比 720 高时（如 4:3），把 720 高的内容纵向居中，避免全挤在上半部分
	var oy := maxf(0.0, (vp.y - BASE_H) * 0.5)
	DEALER_Y += oy
	PLAYER_Y += oy
	BET_Y += oy
	CHIP_ROW_Y += oy
	BUTTON_Y += oy
	FOOTER_Y += oy

	_overlay.size = vp
	if _overlay != null:
		_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_reposition_cards()
	queue_redraw()


func _on_viewport_resized() -> void:
	_relayout()


func _reposition_cards() -> void:
	if flow == null:
		return
	for hi in _hand_nodes.size():
		var nodes: Array = _hand_nodes[hi]
		var count: int = flow.hands[hi].card_count() if hi < flow.hands.size() else nodes.size()
		for ci in nodes.size():
			(nodes[ci] as CardView).position = _card_pos(hi, ci, count, flow.hands.size())
	for i in _dealer_nodes.size():
		(_dealer_nodes[i] as CardView).position = _dealer_pos(i, flow.dealer.card_count())
	queue_redraw()


# ============================================================
#  输入
# ============================================================

func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		_on_key(event.keycode)
	elif event is InputEventMouseMotion:
		_hover = event.position
		if not mobile:
			queue_redraw()
	elif event is InputEventMouseButton and event.pressed \
			and event.button_index == MOUSE_BUTTON_LEFT:
		_on_click(event.position)


func _on_key(code: int) -> void:
	if code == KEY_M:
		audio.toggle_mute()
		sub_message = "MUTED" if audio.muted else ""
		queue_redraw()
		return

	# 竖屏只允许静音
	if portrait:
		return

	# 科乐美秘技：↑↑↓↓←→←→BA
	if code in [KEY_UP, KEY_DOWN, KEY_LEFT, KEY_RIGHT, KEY_B, KEY_A]:
		if konami.feed(code):
			if phase in ["betting", "player", "insurance", "settled", "out"]:
				_grant_cheat()
			return

	match phase:
		"title":
			if code == KEY_SPACE or code == KEY_ENTER:
				phase = "claim"
				queue_redraw()
		"claim":
			if code == KEY_SPACE or code == KEY_ENTER:
				_claim_bankroll()
		"betting":
			var step := Bankroll.FAST_STEP if Input.is_key_pressed(KEY_SHIFT) else Bankroll.BET_STEP
			if code == KEY_UP:
				_set_bet(Bankroll.next_bet(bet, step, flow.bankroll.chips))
			elif code == KEY_DOWN:
				_set_bet(Bankroll.next_bet(bet, -step, flow.bankroll.chips))
			elif code == KEY_SPACE or code == KEY_ENTER:
				_deal(bet)
			elif code == KEY_E:
				_end_session()
		"insurance":
			if code == KEY_I:
				_do("insurance")
			elif code == KEY_SPACE or code == KEY_ENTER:
				_do("no_insurance")
		"player":
			match code:
				KEY_H: _do("hit")
				KEY_S: _do("stand")
				KEY_D: _do("double")
				KEY_P: _do("split")
		"settled":
			if code == KEY_SPACE or code == KEY_ENTER or code == KEY_R:
				_next_hand()
			elif code == KEY_E:
				_end_session()
		"out":
			if code == KEY_SPACE or code == KEY_ENTER:
				_claim_bailout()
			elif code == KEY_E:
				_end_session()
		"leaderboard":
			if code == KEY_SPACE or code == KEY_ENTER:
				_start_new_session()
			elif code == KEY_ESCAPE:
				_go_title()


func _on_click(pos: Vector2) -> void:
	if busy:
		return
	var now := Time.get_ticks_msec()
	if now - _last_click_ms < 200:      # 触屏 + 模拟鼠标可能各来一次
		return
	_last_click_ms = now

	if phase == "title":
		phase = "claim"
		queue_redraw()
		return
	if portrait:
		return

	for b in _buttons:
		if (b["rect"] as Rect2).has_point(pos):
			_pressed_rect = b["rect"]
			_pressed_at = now
			queue_redraw()
			b["callback"].call()
			return


func _pressed_active(r: Rect2) -> bool:
	return _pressed_rect == r and Time.get_ticks_msec() - _pressed_at < 140


# ============================================================
#  会话与经济
# ============================================================

func _claim_bankroll() -> void:
	flow.bankroll.chips = CLAIM_AMOUNT
	flow.initial_chips = CLAIM_AMOUNT
	flow.next_hand()
	session_peak = CLAIM_AMOUNT
	session_recorded = false
	cheat_used = false
	cheat_flash = 0.0
	lb_highlight = -1
	bet = mini(50, CLAIM_AMOUNT)
	phase = "betting"
	_clear_cards()
	message = ""
	sub_message = ""
	audio.play("chip_payout")
	_count_to(float(CLAIM_AMOUNT))
	_clamp_bet()
	queue_redraw()


func _claim_bailout() -> void:
	if flow.bankroll.chips >= Bankroll.MIN_BET:
		_flash_error("funds")
		return
	flow.bankroll.chips += BAILOUT_AMOUNT
	flow.next_hand()
	_touch_peak()
	phase = "betting"
	message = ""
	sub_message = ""
	audio.play("chip_payout")
	_count_to(float(flow.bankroll.chips))
	_clamp_bet()
	queue_redraw()


func _go_title() -> void:
	phase = "title"
	_clear_cards()
	message = ""
	sub_message = ""
	queue_redraw()


func _start_new_session() -> void:
	phase = "claim"
	lb_highlight = -1
	_clear_cards()
	message = ""
	sub_message = ""
	queue_redraw()


func _touch_peak() -> void:
	session_peak = Leaderboard.next_peak(session_peak, flow.bankroll.chips)


func _end_session() -> void:
	_clear_cards()
	message = ""
	sub_message = ""
	if not session_recorded:
		var entry := leaderboard.add(session_peak, flow.bankroll.chips)
		session_recorded = true
		lb_highlight = leaderboard.index_of(entry)
	phase = "leaderboard"
	audio.play("chip_payout")
	queue_redraw()


func _count_to(target: float) -> void:
	display_chips = 0.0
	if _count_tween != null and _count_tween.is_valid():
		_count_tween.kill()
	_count_tween = create_tween()
	_count_tween.tween_method(func(v): display_chips = v; queue_redraw(),
			0.0, target, 0.6).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


# ============================================================
#  牌局流程
# ============================================================

func _deal(amount: int) -> void:
	if busy or portrait:
		return
	bet = amount
	var r := flow.begin(bet)
	if not r["ok"]:
		_flash_error(r["error"])
		return
	display_chips = float(flow.bankroll.chips)
	audio.play("chip_bet")
	await _sync_visuals(true)
	await _after_flow_changed()


func _do(action: String) -> void:
	if busy or portrait:
		return
	var r := flow.act(action)
	if not r["ok"]:
		_flash_error(r["error"])
		return
	if action == "double" or action == "split":
		audio.play("chip_bet")
	await _sync_visuals(true)
	await _after_flow_changed()


func _next_hand() -> void:
	flow.next_hand()
	_clear_cards()
	message = ""
	sub_message = ""
	display_chips = float(flow.bankroll.chips)
	phase = "out" if flow.state == "out_of_chips" else "betting"
	_clamp_bet()
	queue_redraw()


func _after_flow_changed() -> void:
	if flow.state == "settled" and _dealer_nodes.size() >= 2:
		var hole: CardView = _dealer_nodes[1]
		if not hole.face_up:
			await _flip_anim(hole)
			audio.play("flip")

	if flow.state == "settled":
		phase = "settled"
		_touch_peak()
		_clamp_bet()
		_settlement_message()
		audio.play(_result_sound())
		_banner_in()
	elif flow.state == "insurance":
		phase = "insurance"
		message = "INSURANCE?"
		sub_message = "I: TAKE   SPACE: NO THANKS"
	elif flow.state == "player":
		phase = "player"
		message = ""
		sub_message = ""
	elif flow.state == "out_of_chips":
		phase = "out"
		message = "OUT OF CHIPS"
		sub_message = ""
	queue_redraw()


func _result_sound() -> String:
	for r in flow.results:
		match String(r["outcome"]):
			"blackjack":
				return "blackjack"
			"bust":
				return "bust"
			"win":
				return "win"
	for r in flow.results:
		if String(r["outcome"]) == "push":
			return "chip_payout"
	return "lose"


func _settlement_message() -> void:
	var profit := flow.total_profit()
	var label := "PUSH"
	var has_bj := false
	var has_win := false
	for r in flow.results:
		match String(r["outcome"]):
			"blackjack":
				has_bj = true
			"win":
				has_win = true
	if has_bj:
		label = "BLACKJACK"
	elif has_win:
		label = "YOU WIN"
	elif profit < 0:
		label = "DEALER WINS"
	message = label
	var sign_text := "+" if profit > 0 else ("" if profit == 0 else "−")
	sub_message = "%s%d" % [sign_text, absi(profit)]
	display_chips = float(flow.bankroll.chips)
	if profit != 0:
		_count_to(float(flow.bankroll.chips))


func _banner_in() -> void:
	banner_scale = 0.85
	if _banner_tween != null and _banner_tween.is_valid():
		_banner_tween.kill()
	_banner_tween = create_tween()
	_banner_tween.tween_method(func(v): banner_scale = v; queue_redraw(),
			0.85, 1.0, AnimConsts.BANNER).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _flash_error(code: String) -> void:
	audio.play("lose")
	sub_message = "CAN'T DO THAT"
	queue_redraw()
	var tw := create_tween()
	tw.tween_interval(0.7)
	tw.tween_callback(func(): sub_message = ""; queue_redraw())


# ============================================================
#  卡牌节点
# ============================================================

## 牌阵布局：保证左右各留 SAFE_SIDE 的边，避免牌压到 HUD 与牌靴盒。
## 手牌多时自动加大重叠（缩小 spacing），而不是向外扩张。
const SAFE_SIDE := 240.0

func _hand_layout(count_in_hand: int, hand_count: int) -> Dictionary:
	var avail := maxf(vp.x - SAFE_SIDE * 2.0, CARD_W + 40.0)
	var per := avail / float(maxi(hand_count, 1))
	var spacing := CARD_SPACING
	if count_in_hand > 1:
		var max_w := per - 16.0
		spacing = minf(CARD_SPACING, maxf(CARD_W * 0.35, (max_w - CARD_W) / float(count_in_hand - 1)))
	return {"spacing": spacing, "per": per}


func _card_pos(hand_index: int, card_index: int, count_in_hand: int, hand_count: int) -> Vector2:
	var lay := _hand_layout(count_in_hand, hand_count)
	var spacing: float = lay["spacing"]
	var per: float = lay["per"]
	var center_x := cx + (float(hand_index) - float(hand_count - 1) / 2.0) * per
	var hand_width := CARD_W + float(maxi(count_in_hand - 1, 0)) * spacing
	var start_x := center_x - hand_width / 2.0 + CARD_W / 2.0
	return Vector2(start_x + float(card_index) * spacing, PLAYER_Y)


func _dealer_pos(index: int, count: int) -> Vector2:
	var lay := _hand_layout(count, 1)
	var spacing: float = lay["spacing"]
	var hand_width := CARD_W + float(maxi(count - 1, 0)) * spacing
	var start_x := cx - hand_width / 2.0 + CARD_W / 2.0
	return Vector2(start_x + float(index) * spacing, DEALER_Y)


func _make_card(card_data: Dictionary, face_up: bool) -> CardView:
	var n := CardView.new()
	n.rank = String(card_data["rank"])
	n.suit = String(card_data["suit"])
	n.face_up = face_up
	n.scale = Vector2(card_scale, card_scale)
	add_child(n)
	return n


func _deal_anim(node: CardView, target: Vector2) -> void:
	node.position = Vector2(vp.x - 60.0, 60.0)
	node.rotation = deg_to_rad(-8.0)
	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(node, "position", target, AnimConsts.DEAL) \
			.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(node, "rotation", 0.0, AnimConsts.DEAL) \
			.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	await tw.finished


func _flip_anim(node: CardView) -> void:
	var tw := create_tween()
	tw.tween_property(node, "scale:x", 0.02, AnimConsts.FLIP * 0.5)
	await tw.finished
	node.face_up = not node.face_up
	node.queue_redraw()
	var tw2 := create_tween()
	tw2.tween_property(node, "scale:x", card_scale, AnimConsts.FLIP * 0.5)
	await tw2.finished


func _sync_visuals(animate: bool) -> void:
	busy = animate
	var hand_count: int = flow.hands.size()

	while _dealer_nodes.size() < flow.dealer.card_count():
		var idx := _dealer_nodes.size()
		var face_up := not (idx == 1)
		if idx == 1 and flow.state == "settled":
			face_up = false
		var node := _make_card(flow.dealer.cards[idx], face_up)
		_dealer_nodes.append(node)
		var target := _dealer_pos(idx, flow.dealer.card_count())
		if animate:
			await _deal_anim(node, target)
			audio.play("deal")

	while _hand_nodes.size() < hand_count:
		_hand_nodes.append([])
	for hi in hand_count:
		var hand: Hand = flow.hands[hi]
		var nodes: Array = _hand_nodes[hi]
		while nodes.size() < hand.card_count():
			var ci := nodes.size()
			var node := _make_card(hand.cards[ci], true)
			nodes.append(node)
			var target := _card_pos(hi, ci, hand.card_count(), hand_count)
			if animate:
				await _deal_anim(node, target)
				audio.play("deal")

	for hi in hand_count:
		var hand: Hand = flow.hands[hi]
		var nodes: Array = _hand_nodes[hi]
		for ci in nodes.size():
			var node: CardView = nodes[ci]
			var target := _card_pos(hi, ci, hand.card_count(), hand_count)
			if animate:
				var tw := create_tween()
				tw.tween_property(node, "position", target, 0.18).set_trans(Tween.TRANS_CUBIC)
			else:
				node.position = target

	for i in _dealer_nodes.size():
		var node: CardView = _dealer_nodes[i]
		if not animate:
			node.position = _dealer_pos(i, flow.dealer.card_count())

	busy = false
	queue_redraw()


func _clear_cards() -> void:
	for n in _dealer_nodes:
		n.queue_free()
	_dealer_nodes.clear()
	for arr in _hand_nodes:
		for n in arr:
			n.queue_free()
	_hand_nodes.clear()


# ============================================================
#  绘制
# ============================================================

func _draw() -> void:
	# 按钮表每帧重建，避免跨界面残留
	_buttons.clear()
	_draw_table()

	if portrait:
		_draw_rotate_overlay()
		return

	match phase:
		"title":
			_draw_title()
			return
		"claim":
			_draw_claim()
			return
		"leaderboard":
			_draw_leaderboard()
			return

	_draw_hud()
	_draw_bet_ring()
	_draw_action_buttons()
	_draw_banner()
	_draw_hand_markers()


func _draw_table() -> void:
	# 1. 房间底色铺满
	draw_rect(Rect2(Vector2.ZERO, vp), Color("070c0a"), true)

	# 2. 绒布（铺满，内缩 44）
	var felt := Rect2(44, 44, vp.x - 88.0, vp.y - 88.0)
	_stroke_fill(felt, 50, Color("0b3a2c"), Color(0, 0, 0, 0), 0.0)
	for i in 3:
		var inset := 1.0 + float(i) * 4.0
		_stroke_round(Rect2(felt.position.x + inset, felt.position.y + inset,
				felt.size.x - inset * 2.0, felt.size.y - inset * 2.0),
				int(50 - i * 2), Color(0.0, 0.0, 0.0, 0.022), 4.0)
	for i in 34:
		var t := 1.0 - float(i) / 34.0
		draw_circle(Vector2(cx, vp.y * 0.45), 520.0 * t + 40.0,
				Color(FELT_CENTER.r, FELT_CENTER.g, FELT_CENTER.b, 0.010 + 0.022 * (1.0 - t)))

	# 3. 木质外沿 + 高光 + 皮革 + 金线
	_stroke_round(Rect2(10, 10, vp.x - 20.0, vp.y - 20.0), 66, Color("3a2418"), 28.0)
	_stroke_round(Rect2(13, 13, vp.x - 26.0, vp.y - 26.0), 64, Color("5a3a24"), 2.0)
	_stroke_round(Rect2(34, 34, vp.x - 68.0, vp.y - 68.0), 54, Color("123b2f"), 14.0)
	_stroke_round(Rect2(42, 42, vp.x - 84.0, vp.y - 84.0), 50, Color(GOLD.r, GOLD.g, GOLD.b, 0.55), 1.5)

	_draw_chip_tray()
	_draw_shoe_box()

	if phase == "title" or phase == "claim" or phase == "leaderboard" or phase == "settled":
		return

	if phase == "betting":
		_draw_arc_text("BLACKJACK PAYS 3 TO 2", Vector2(cx, BET_Y), BET_RADIUS + 52.0,
				-PI / 2.0, 2.6, f_hint + 3,
				Color(GOLD_LIGHT.r, GOLD_LIGHT.g, GOLD_LIGHT.b, 0.34), _font_display)


func _stroke_round(rect: Rect2, radius: int, color: Color, width: float) -> void:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0, 0, 0, 0)
	sb.set_corner_radius_all(radius)
	sb.set_border_width_all(int(maxf(width, 1.0)))
	sb.border_color = color
	draw_style_box(sb, rect)


func _stroke_fill(rect: Rect2, radius: int, fill: Color, border: Color, width: float) -> void:
	var sb := StyleBoxFlat.new()
	sb.bg_color = fill
	sb.set_corner_radius_all(radius)
	sb.set_border_width_all(int(maxf(width, 1.0)))
	sb.border_color = border
	draw_style_box(sb, rect)


func _draw_arc_text(text: String, center: Vector2, radius: float, mid_angle: float,
		spread: float, size: int, color: Color, font: Font) -> void:
	var n := text.length()
	if n == 0 or font == null:
		return
	var step := spread / maxf(float(n - 1), 1.0)
	for i in n:
		var a := mid_angle - spread / 2.0 + step * float(i)
		var pos := center + Vector2(cos(a), sin(a)) * radius
		var ch := text.substr(i, 1)
		var w := font.get_string_size(ch, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
		draw_set_transform(pos, a + PI / 2.0, Vector2.ONE)
		draw_string(font, Vector2(-w / 2.0, float(size) * 0.35), ch,
				HORIZONTAL_ALIGNMENT_LEFT, -1, size, color)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## 窄视口时右下角的托盘会撞上动作按钮，直接不画
func _tray_visible() -> bool:
	return vp.x >= 1120.0


func _draw_chip_tray() -> void:
	if not _tray_visible():
		return
	var w := 210.0
	var tray := Rect2(vp.x - 44.0 - w - 12.0, vp.y - 44.0 - 74.0, w, 74.0)
	_stroke_fill(tray, 12, Color(0.035, 0.10, 0.08, 0.92),
			Color(GOLD.r, GOLD.g, GOLD.b, 0.28), 1.0)
	_stroke_fill(tray.grow(-4.0), 10, Color(0, 0, 0, 0.22), Color(0, 0, 0, 0), 0.0)
	var values := [10, 25, 50, 100, 500]
	for i in values.size():
		var c := Vector2(tray.position.x + 30.0 + float(i) * 41.0, tray.position.y + 36.0)
		_draw_chip(c, 18.0, values[i])


func _draw_shoe_box() -> void:
	if not _tray_visible():
		return
	var r := Rect2(vp.x - 44.0 - 98.0, 56.0, 98.0, 78.0)
	_stroke_fill(r, 7, Color("2a1a12"), Color(GOLD.r, GOLD.g, GOLD.b, 0.40), 1.0)
	for i in 3:
		var cr := Rect2(r.position.x + 12.0 + float(i) * 3.0,
				r.position.y + 8.0 + float(i) * 4.0, 54.0, 38.0)
		_stroke_fill(cr, 3, Color("4a0e1e"),
				Color(GOLD_DARK.r, GOLD_DARK.g, GOLD_DARK.b, 0.55), 1.0)
	draw_string(_font_ui_bold, Vector2(r.position.x, r.end.y - 12.0),
			"%d" % flow.shoe.remaining(), HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 11,
			Color(GOLD_LIGHT.r, GOLD_LIGHT.g, GOLD_LIGHT.b, 0.65))


func _draw_chip(c: Vector2, r: float, denom: int, dim: float = 1.0) -> void:
	var col: Color = CHIP_COLORS.get(denom, Color.GRAY)
	var body := Color(col.r, col.g, col.b, dim)
	var dark := Color(col.r * 0.5, col.g * 0.5, col.b * 0.5, dim)
	draw_circle(c + Vector2(0, r * 0.18), r, dark)
	draw_circle(c, r, body)
	for k in 12:
		var ang := TAU * float(k) / 12.0 + PI / 12.0
		var dir := Vector2(cos(ang), sin(ang))
		draw_line(c + dir * (r * 0.74), c + dir * (r * 0.97),
				Color(1, 1, 1, 0.5 * dim), maxf(1.0, r * 0.10))
	draw_arc(c, r, 0.0, TAU, 28, Color(0, 0, 0, 0.35 * dim), maxf(1.0, r * 0.06))
	draw_arc(c, r * 0.70, 0.0, TAU, 26, Color(0, 0, 0, 0.22 * dim), maxf(1.0, r * 0.05))
	draw_circle(c, r * 0.58, Color(1, 1, 1, 0.13 * dim))
	var fs := int(clampf(r * 0.62, 7.0, 12.0))
	draw_string(_font_ui_bold, Vector2(c.x - r, c.y + fs * 0.36), str(denom),
			HORIZONTAL_ALIGNMENT_CENTER, r * 2.0, fs, Color(1, 1, 1, 0.95 * dim))


# ============================================================
#  竖屏
# ============================================================

func _draw_rotate_overlay() -> void:
	draw_rect(Rect2(Vector2.ZERO, vp), Color("050907"), true)
	# 竖屏时逻辑画布很高，所有尺寸都按视口比例算
	var k := vp.y / 720.0
	var icon_center := Vector2(cx, vp.y * 0.40)
	var iw := 52.0 * k
	var ih := 88.0 * k
	_stroke_fill(Rect2(icon_center.x - iw / 2.0, icon_center.y - ih / 2.0, iw, ih), int(8 * k),
			Color(0, 0, 0, 0), Color(GOLD.r, GOLD.g, GOLD.b, 0.7), maxf(2.0, 2.0 * k))
	draw_arc(icon_center + Vector2(iw * 1.1, 0), ih * 0.3, -PI * 0.45, PI * 0.45, 20,
			Color(GOLD.r, GOLD.g, GOLD.b, 0.45), maxf(2.0, 2.0 * k))

	var fv := FontVariation.new()
	fv.base_font = _font_display
	fv.spacing_glyph = mini(int(5 * k), 8)
	# 字号按宽度自适应，避免长文案溢出
	var tsize := int(26 * k)
	var label := "ROTATE TO LANDSCAPE"
	while tsize > 10 and fv.get_string_size(label,
			HORIZONTAL_ALIGNMENT_LEFT, -1, tsize).x > vp.x * 0.84:
		tsize -= 2
	draw_string(fv, Vector2(0, vp.y * 0.55), label,
			HORIZONTAL_ALIGNMENT_CENTER, vp.x, tsize,
			Color(GOLD_LIGHT.r, GOLD_LIGHT.g, GOLD_LIGHT.b, 0.95))
	draw_string(_font_ui, Vector2(0, vp.y * 0.55 + 34 * k),
			"This game is played in landscape", HORIZONTAL_ALIGNMENT_CENTER, vp.x, int(14 * k),
			Color(IVORY.r, IVORY.g, IVORY.b, 0.55))


# ============================================================
#  标题 / 领取 / 排行榜
# ============================================================

func _draw_title() -> void:
	var fv := FontVariation.new()
	fv.base_font = _font_display
	fv.spacing_glyph = 14
	var title_size := 76 if not mobile else 64
	draw_string(fv, Vector2(0, vp.y * 0.45), "BLACKJACK", HORIZONTAL_ALIGNMENT_CENTER, vp.x,
			title_size, Color(GOLD_LIGHT.r, GOLD_LIGHT.g, GOLD_LIGHT.b, 1.0))

	draw_line(Vector2(cx - 150, vp.y * 0.45 + 42), Vector2(cx + 150, vp.y * 0.45 + 42),
			Color(GOLD.r, GOLD.g, GOLD.b, 0.6), 1.0)

	var fv2 := FontVariation.new()
	fv2.base_font = _font_display
	fv2.spacing_glyph = 8
	draw_string(fv2, Vector2(0, vp.y * 0.45 + 80), "PAYS 3 TO 2",
			HORIZONTAL_ALIGNMENT_CENTER, vp.x, 24, Color(GOLD.r, GOLD.g, GOLD.b, 0.75))

	var fv3 := FontVariation.new()
	fv3.base_font = _font_ui_bold
	fv3.spacing_glyph = 5
	var pulse := 0.55 + 0.25 * sin(Time.get_ticks_msec() / 600.0)
	draw_string(fv3, Vector2(0, vp.y * 0.75), "PRESS SPACE OR TAP TO SIT DOWN",
			HORIZONTAL_ALIGNMENT_CENTER, vp.x, 16,
			Color(GOLD_LIGHT.r, GOLD_LIGHT.g, GOLD_LIGHT.b, pulse))

	draw_string(_font_ui, Vector2(0, vp.y - 52), "M  MUTE     SPACE  CONTINUE",
			HORIZONTAL_ALIGNMENT_CENTER, vp.x, 12, Color(GOLD.r, GOLD.g, GOLD.b, 0.35))


func _draw_claim() -> void:
	var fv := FontVariation.new()
	fv.base_font = _font_ui_bold
	fv.spacing_glyph = 6
	draw_string(fv, Vector2(0, vp.y * 0.35), "STARTING BANKROLL",
			HORIZONTAL_ALIGNMENT_CENTER, vp.x, 15, Color(GOLD.r, GOLD.g, GOLD.b, 0.8))

	draw_string(_font_display, Vector2(0, vp.y * 0.48), _thousands(CLAIM_AMOUNT),
			HORIZONTAL_ALIGNMENT_CENTER, vp.x, 84, IVORY)

	draw_line(Vector2(cx - 140, vp.y * 0.53), Vector2(cx + 140, vp.y * 0.53),
			Color(GOLD.r, GOLD.g, GOLD.b, 0.5), 1.0)

	draw_string(_font_ui, Vector2(0, vp.y * 0.59), "Take a seat. The house is already dealing.",
			HORIZONTAL_ALIGNMENT_CENTER, vp.x, 14, Color(IVORY.r, IVORY.g, IVORY.b, 0.55))

	var bw := 300.0 if not mobile else 380.0
	var bh := 54.0 if not mobile else 92.0
	var by := vp.y * 0.68
	_draw_registered_button(Rect2(cx - bw / 2.0, by, bw, bh), true,
			"CLAIM & SIT DOWN", "SPACE", true, func(): _claim_bankroll())

	draw_string(_font_ui, Vector2(0, vp.y - 52), "M  MUTE", HORIZONTAL_ALIGNMENT_CENTER,
			vp.x, 12, Color(GOLD.r, GOLD.g, GOLD.b, 0.35))


func _draw_leaderboard() -> void:
	var fv := FontVariation.new()
	fv.base_font = _font_ui_bold
	fv.spacing_glyph = 7
	draw_string(fv, Vector2(0, vp.y * 0.17), "LEADERBOARD", HORIZONTAL_ALIGNMENT_CENTER,
			vp.x, 16, Color(GOLD.r, GOLD.g, GOLD.b, 0.85))

	var title := FontVariation.new()
	title.base_font = _font_display
	title.spacing_glyph = 4
	draw_string(title, Vector2(0, vp.y * 0.27), "SESSION RECORDS", HORIZONTAL_ALIGNMENT_CENTER,
			vp.x, 40, Color(GOLD_LIGHT.r, GOLD_LIGHT.g, GOLD_LIGHT.b, 0.95))

	var rows := leaderboard.top(Leaderboard.SHOW_ENTRIES)
	var left := cx - 284.0
	draw_string(fv, Vector2(left + 24, vp.y * 0.33), "PEAK", HORIZONTAL_ALIGNMENT_RIGHT, 160, 11,
			Color(GOLD.r, GOLD.g, GOLD.b, 0.5))
	draw_string(fv, Vector2(left + 224, vp.y * 0.33), "FINAL", HORIZONTAL_ALIGNMENT_RIGHT, 160, 11,
			Color(GOLD.r, GOLD.g, GOLD.b, 0.5))

	if rows.is_empty():
		draw_string(_font_ui, Vector2(0, vp.y * 0.48), "NO RECORDS YET — GO MAKE ONE",
				HORIZONTAL_ALIGNMENT_CENTER, vp.x, 15, Color(IVORY.r, IVORY.g, IVORY.b, 0.45))
	else:
		var y := vp.y * 0.38
		for i in rows.size():
			var row: Dictionary = rows[i]
			var is_current := i == lb_highlight
			if is_current:
				_stroke_fill(Rect2(left - 10, y - 24, 568, 34), 4,
						Color(GOLD.r, GOLD.g, GOLD.b, 0.10),
						Color(GOLD.r, GOLD.g, GOLD.b, 0.55), 1.0)
			var col := Color(GOLD_LIGHT.r, GOLD_LIGHT.g, GOLD_LIGHT.b, 1.0) if is_current \
					else Color(IVORY.r, IVORY.g, IVORY.b, 0.72)
			draw_string(_font_display, Vector2(left + 4, y), "%d" % (i + 1),
					HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color(col.r, col.g, col.b, 0.55))
			draw_string(_font_display, Vector2(left + 24, y), _thousands(int(row["peak"])),
					HORIZONTAL_ALIGNMENT_RIGHT, 160, 20, col)
			draw_string(_font_display, Vector2(left + 224, y), _thousands(int(row["final"])),
					HORIZONTAL_ALIGNMENT_RIGHT, 160, 20, col)
			y += 44.0

	var bw := 210.0
	var by := vp.y - 44.0 - BUTTON_H
	_draw_registered_button(Rect2(cx - bw - 8, by, bw, BUTTON_H), true,
			"PLAY AGAIN", "SPACE", true, func(): _start_new_session())
	_draw_registered_button(Rect2(cx + 8, by, bw, BUTTON_H), true,
			"TITLE", "ESC", false, func(): _go_title())

	draw_string(_font_ui, Vector2(0, vp.y - 26), "PEAK = 本局最高筹码   FINAL = 结束时的筹码",
			HORIZONTAL_ALIGNMENT_CENTER, vp.x, 12, Color(GOLD.r, GOLD.g, GOLD.b, 0.35))


# ============================================================
#  HUD
# ============================================================

func _draw_hud() -> void:
	var fv := FontVariation.new()
	fv.base_font = _font_ui_bold
	fv.spacing_glyph = 3
	draw_string(fv, Vector2(56, 70), "BANKROLL", HORIZONTAL_ALIGNMENT_LEFT, -1, f_label,
			Color(GOLD.r, GOLD.g, GOLD.b, 0.7))
	draw_string(_font_display, Vector2(56, 102), _thousands(int(round(display_chips))),
			HORIZONTAL_ALIGNMENT_LEFT, -1, f_hud, IVORY)
	draw_string(fv, Vector2(56, 126), "PEAK  %s" % _thousands(session_peak),
			HORIZONTAL_ALIGNMENT_LEFT, -1, f_label - 1,
			Color(GOLD.r, GOLD.g, GOLD.b, 0.55))

	if flow.dealer != null and flow.dealer.card_count() > 0:
		draw_string(fv, Vector2(0, DEALER_Y + CARD_H / 2.0 + 20), "DEALER  %s" % _dealer_score_text(),
				HORIZONTAL_ALIGNMENT_CENTER, vp.x, f_label,
				Color(GOLD_LIGHT.r, GOLD_LIGHT.g, GOLD_LIGHT.b, 0.55))

	if not flow.hands.is_empty():
		var h: Hand = flow.hands[flow.active] if flow.active < flow.hands.size() else flow.hands[0]
		var tag := "YOU" if flow.hands.size() == 1 else "HAND %d/%d" % [flow.active + 1, flow.hands.size()]
		draw_string(fv, Vector2(0, PLAYER_Y + CARD_H / 2.0 + 28), "%s  %d" % [tag, h.total()],
				HORIZONTAL_ALIGNMENT_CENTER, vp.x, f_label,
				Color(GOLD_LIGHT.r, GOLD_LIGHT.g, GOLD_LIGHT.b, 0.6))

	if phase == "betting" and not cheat_banner:
		draw_string(fv, Vector2(0, BET_Y + BET_RADIUS + 24), "BET %d" % bet,
				HORIZONTAL_ALIGNMENT_CENTER, vp.x, f_label + 1,
				Color(GOLD_LIGHT.r, GOLD_LIGHT.g, GOLD_LIGHT.b, 0.8))

	if sub_message != "" and message == "":
		draw_string(_font_ui, Vector2(0, PLAYER_Y + CARD_H / 2.0 + 46), sub_message,
				HORIZONTAL_ALIGNMENT_CENTER, vp.x, f_label,
				Color(GOLD_LIGHT.r, GOLD_LIGHT.g, GOLD_LIGHT.b, 0.6))


func _dealer_score_text() -> String:
	if flow.dealer.card_count() == 1:
		return "%d + ?" % flow.dealer.total()
	# 发牌动画期间：逻辑上两张牌已发，但视觉节点可能还只有 1 个
	if _dealer_nodes.size() < 2:
		return "?"
	if not _dealer_nodes[1].face_up:
		return "?"
	return "%d" % flow.dealer.total()


func _draw_hand_markers() -> void:
	if flow.hands.size() <= 1:
		return
	for i in flow.hands.size():
		var lay := _hand_layout(flow.hands[i].card_count(), flow.hands.size())
		var span: float = lay["per"]
		var center_x := cx + (float(i) - float(flow.hands.size() - 1) / 2.0) * span
		var col := Color(GOLD.r, GOLD.g, GOLD.b, 0.8) if i == flow.active \
				else Color(GOLD.r, GOLD.g, GOLD.b, 0.2)
		draw_line(Vector2(center_x - 40, PLAYER_Y + CARD_H / 2.0 + 10),
				Vector2(center_x + 40, PLAYER_Y + CARD_H / 2.0 + 10), col, 2.0)


func _draw_bet_ring() -> void:
	if phase == "settled" or phase == "insurance" or phase == "out" or cheat_banner:
		return
	var center := Vector2(cx, BET_Y)
	var segments := 28
	for i in segments:
		if i % 2 == 1:
			continue
		var a0 := TAU * float(i) / float(segments)
		var a1 := TAU * float(i + 1) / float(segments)
		draw_arc(center, BET_RADIUS, a0, a1, 6, Color(GOLD.r, GOLD.g, GOLD.b, 0.38), 1.5)

	if phase == "betting" or _table_bet() > 0:
		_draw_chip_stack(center)


func _draw_chip_stack(center: Vector2) -> void:
	var amount := bet if phase == "betting" else _table_bet()
	var remaining := amount
	var stack: Array = []
	for d in [500, 100, 50, 25, 10]:
		while remaining >= d and stack.size() < 7:
			stack.append(d)
			remaining -= d
	if stack.is_empty():
		draw_circle(center, 18.0, Color(GOLD.r, GOLD.g, GOLD.b, 0.06))
		draw_arc(center, 18.0, 0.0, TAU, 28, Color(GOLD.r, GOLD.g, GOLD.b, 0.25), 1.0)
		return
	for i in stack.size():
		var c := Vector2(center.x, center.y + 8.0 - float(i) * 7.0)
		_draw_chip(c, 19.0, stack[i])


func _table_bet() -> int:
	var total := 0
	for h in flow.hands:
		total += h.bet
	return total


# ============================================================
#  按钮
# ============================================================

func _draw_action_buttons() -> void:
	_buttons.clear()
	if phase == "betting":
		_draw_chip_buttons()

	var specs := _button_specs()
	if specs.is_empty():
		return
	var total_w := float(specs.size()) * BUTTON_W + float(specs.size() - 1) * 10.0
	var x := cx - total_w / 2.0

	draw_line(Vector2(x, BUTTON_Y - 18), Vector2(x + total_w, BUTTON_Y - 18),
			Color(GOLD.r, GOLD.g, GOLD.b, 0.18), 1.0)

	for spec in specs:
		var rect := Rect2(x, BUTTON_Y, BUTTON_W, BUTTON_H)
		var enabled: bool = spec["enabled"]
		_draw_ornate_button(rect, enabled, spec["label"], spec["hint"], spec.get("primary", false))
		if enabled:
			_buttons.append({"rect": rect, "callback": spec["callback"]})
		x += BUTTON_W + 10.0

	draw_string(_font_ui, Vector2(0, FOOTER_Y - safe_bottom),
			"M  MUTE      ↑/↓  BET      SHIFT+↑/↓  ±100      H / S / D / P  ACTIONS",
			HORIZONTAL_ALIGNMENT_CENTER, vp.x, f_hint + 4,
			Color(GOLD.r, GOLD.g, GOLD.b, 0.30))


func _draw_chip_buttons() -> void:
	var specs := [
		{"label": "10", "delta": 10}, {"label": "25", "delta": 25},
		{"label": "50", "delta": 50}, {"label": "100", "delta": 100},
		{"label": "500", "delta": 500}, {"label": "ALL IN", "delta": -1},
	]
	var gap := 8.0
	var total := float(specs.size()) * CHIP_BTN_W + float(specs.size() - 1) * gap
	var x := cx - total / 2.0
	var enabled := flow.bankroll.chips >= Bankroll.MIN_BET
	for s in specs:
		var rect := Rect2(x, CHIP_ROW_Y, CHIP_BTN_W, CHIP_BTN_H)
		var is_all_in: bool = int(s["delta"]) < 0
		_draw_ornate_button(rect, enabled, s["label"], "", false)
		if is_all_in and enabled:
			_stroke_fill(rect.grow(-5.0), 3, Color(GOLD.r, GOLD.g, GOLD.b, 0.12),
					Color(GOLD.r, GOLD.g, GOLD.b, 0.35), 1.0)
		if enabled:
			var d: int = int(s["delta"])
			_buttons.append({"rect": rect, "callback": func(): _add_bet(d)})
		x += CHIP_BTN_W + gap


func _draw_ornate_button(rect: Rect2, enabled: bool, label: String, hint: String,
		primary: bool = false) -> void:
	var a := 1.0 if enabled else 0.32
	var wide := rect.size.x >= 110.0
	var pad := 24.0 if wide else 12.0
	var max_w := rect.size.x - pad * 2.0
	var pressed := enabled and _pressed_active(rect)
	var hovered := enabled and not mobile and rect.has_point(_hover)

	_stroke_fill(rect, 5, Color(0.016, 0.070, 0.055, 0.65),
			Color(GOLD.r, GOLD.g, GOLD.b, (0.95 if hovered else 0.78) * a), 1.0)
	_stroke_fill(rect.grow(-4.0), 4, Color(0, 0, 0, 0),
			Color(GOLD.r, GOLD.g, GOLD.b, 0.26 * a), 1.0)
	draw_line(rect.position + Vector2(7, 1.5), rect.position + Vector2(rect.size.x - 7, 1.5),
			Color(1, 1, 1, 0.09 * a), 1.0)
	if primary and enabled:
		_stroke_fill(rect.grow(-8.0), 3, Color(GOLD.r, GOLD.g, GOLD.b, 0.10),
				Color(GOLD.r, GOLD.g, GOLD.b, 0.16), 1.0)
	if pressed:
		_stroke_fill(rect, 5, Color(1, 1, 1, 0.10), Color(1, 1, 1, 0.18), 1.0)

	if enabled and wide:
		for sx in [rect.position.x + 12.0, rect.end.x - 12.0]:
			draw_line(Vector2(sx, rect.position.y + 14),
					Vector2(sx, rect.end.y - 14), Color(GOLD.r, GOLD.g, GOLD.b, 0.30), 1.0)
			var cy2 := rect.position.y + rect.size.y / 2.0
			var d2 := 3.0
			draw_colored_polygon(PackedVector2Array([
				Vector2(sx, cy2 - d2), Vector2(sx + d2, cy2),
				Vector2(sx, cy2 + d2), Vector2(sx - d2, cy2),
			]), Color(GOLD.r, GOLD.g, GOLD.b, 0.55))

	var lf := FontVariation.new()
	lf.base_font = _font_display
	lf.spacing_glyph = 2
	var has_hint := hint != ""
	var size := f_btn
	while size > 9 and lf.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x > max_w:
		size -= 1

	var asc := lf.get_ascent(size)
	var desc := lf.get_descent(size)
	var cy := rect.position.y + rect.size.y * (0.46 if has_hint else 0.5)
	var baseline := cy + (asc - desc) * 0.5
	var label_col := Color(GOLD_LIGHT.r, GOLD_LIGHT.g, GOLD_LIGHT.b, a)
	draw_string(lf, Vector2(rect.position.x, baseline), label,
			HORIZONTAL_ALIGNMENT_CENTER, rect.size.x, size, label_col)

	if has_hint:
		var hf := FontVariation.new()
		hf.base_font = _font_ui_bold
		hf.spacing_glyph = 2
		draw_string(hf, Vector2(rect.position.x, rect.end.y - 9.0), hint,
				HORIZONTAL_ALIGNMENT_CENTER, rect.size.x, f_hint,
				Color(label_col.r, label_col.g, label_col.b, 0.45))


func _draw_registered_button(rect: Rect2, enabled: bool, label: String, hint: String,
		primary: bool, callback: Callable) -> void:
	_draw_ornate_button(rect, enabled, label, hint, primary)
	if enabled:
		_buttons.append({"rect": rect, "callback": callback})


func _button_specs() -> Array:
	match phase:
		"betting":
			var can_deal := bet >= Bankroll.MIN_BET and bet <= flow.bankroll.chips
			return [
				{"label": "DEAL", "hint": "SPACE", "enabled": can_deal, "primary": true,
					"callback": func(): _deal(bet)},
				{"label": "BET −", "hint": "DOWN", "enabled": bet > Bankroll.MIN_BET,
					"callback": func(): _set_bet(Bankroll.next_bet(bet, -Bankroll.BET_STEP, flow.bankroll.chips))},
				{"label": "BET +", "hint": "UP", "enabled": bet < flow.bankroll.chips,
					"callback": func(): _set_bet(Bankroll.next_bet(bet, Bankroll.BET_STEP, flow.bankroll.chips))},
				{"label": "CASH OUT", "hint": "E", "enabled": true,
					"callback": func(): _end_session()},
			]
		"insurance":
			return [
				{"label": "INSURANCE", "hint": "I", "enabled": true, "primary": true,
					"callback": func(): _do("insurance")},
				{"label": "NO THANKS", "hint": "SPACE", "enabled": true,
					"callback": func(): _do("no_insurance")},
			]
		"player":
			return [
				{"label": "HIT", "hint": "H", "enabled": true, "primary": true,
					"callback": func(): _do("hit")},
				{"label": "STAND", "hint": "S", "enabled": true,
					"callback": func(): _do("stand")},
				{"label": "DOUBLE", "hint": "D", "enabled": flow.can_double(),
					"callback": func(): _do("double")},
				{"label": "SPLIT", "hint": "P", "enabled": flow.can_split(),
					"callback": func(): _do("split")},
			]
		"settled":
			return [
				{"label": "NEXT HAND", "hint": "SPACE", "enabled": true, "primary": true,
					"callback": func(): _next_hand()},
				{"label": "CASH OUT", "hint": "E", "enabled": true,
					"callback": func(): _end_session()},
			]
		"out":
			return [
				{"label": "BAILOUT +1000", "hint": "SPACE", "enabled": true, "primary": true,
					"callback": func(): _claim_bailout()},
				{"label": "CASH OUT", "hint": "E", "enabled": true,
					"callback": func(): _end_session()},
			]
		_:
			return []


# ============================================================
#  结算文字
# ============================================================

func _draw_banner() -> void:
	if message == "":
		return
	var is_result := phase == "settled"
	var size := (50 if is_result else 30) if not mobile else (56 if is_result else 34)
	var col := Color(GOLD_LIGHT.r, GOLD_LIGHT.g, GOLD_LIGHT.b, 1.0)
	if message == "DEALER WINS":
		col = Color(0.95, 0.55, 0.55, 1.0)

	var by := vp.y * 0.4
	draw_set_transform(Vector2(cx, by), 0.0, Vector2(banner_scale, banner_scale))
	draw_string(_font_display, Vector2(-80, 0), message, HORIZONTAL_ALIGNMENT_CENTER,
			160, size, col)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	if is_result and sub_message != "":
		var positive := sub_message.begins_with("+")
		var pcol := Color(0.55, 0.85, 0.62, 1.0) if positive else Color(0.9, 0.5, 0.5, 1.0)
		if sub_message == "0":
			pcol = Color(GOLD_LIGHT.r, GOLD_LIGHT.g, GOLD_LIGHT.b, 0.8)
		draw_string(_font_display, Vector2(0, by + 56), sub_message,
				HORIZONTAL_ALIGNMENT_CENTER, vp.x, 26, pcol)
	elif sub_message != "":
		draw_string(_font_ui, Vector2(0, by + 26), sub_message, HORIZONTAL_ALIGNMENT_CENTER,
				vp.x, f_hint + 3, Color(GOLD_LIGHT.r, GOLD_LIGHT.g, GOLD_LIGHT.b, 0.55))


# ============================================================
#  金额与赌注
# ============================================================

func _set_bet(value: int) -> void:
	bet = Bankroll.clamp_bet(value, flow.bankroll.chips)
	queue_redraw()


func _add_bet(delta: int) -> void:
	if flow.bankroll.chips < Bankroll.MIN_BET:
		return
	var target := flow.bankroll.chips if delta < 0 else bet + delta
	_set_bet(mini(target, flow.bankroll.chips))
	audio.play("chip_bet")
	queue_redraw()


func _clamp_bet() -> void:
	var clamped := Bankroll.clamp_bet(bet, flow.bankroll.chips)
	if clamped == bet:
		return
	bet = clamped
	sub_message = "BET ADJUSTED TO BALANCE"
	queue_redraw()
	var tw := create_tween()
	tw.tween_interval(1.0)
	tw.tween_callback(_clear_adjust_hint)


func _clear_adjust_hint() -> void:
	if sub_message == "BET ADJUSTED TO BALANCE":
		sub_message = ""
	queue_redraw()


# ============================================================
#  科乐美秘技
# ============================================================

func _grant_cheat() -> void:
	if cheat_used:
		sub_message = "CHEAT ALREADY USED"
		audio.play("lose")
		queue_redraw()
		var t0 := create_tween()
		t0.tween_interval(1.4)
		t0.tween_callback(_clear_cheat_text)
		return

	cheat_used = true
	cheat_banner = true
	flow.bankroll.chips += 10000
	_touch_peak()
	message = "KONAMI CODE"
	sub_message = "+10,000"
	cheat_flash = 1.0
	audio.play("blackjack")
	_count_to(float(flow.bankroll.chips))
	_banner_in()
	queue_redraw()

	var t1 := create_tween()
	t1.tween_interval(2.2)
	t1.tween_callback(_clear_cheat_text)


func _clear_cheat_text() -> void:
	if message == "KONAMI CODE" or sub_message == "CHEAT ALREADY USED" \
			or sub_message == "+10,000":
		message = ""
		sub_message = ""
		cheat_banner = false
		queue_redraw()


func _process(delta: float) -> void:
	if phase == "title" or phase == "claim" or phase == "leaderboard":
		queue_redraw()
	if cheat_flash > 0.0:
		cheat_flash = maxf(0.0, cheat_flash - delta / 0.6)
		if _overlay != null:
			_overlay.color = Color(GOLD.r, GOLD.g, GOLD.b, 0.20 * cheat_flash)
		queue_redraw()


func _thousands(n: int) -> String:
	var s := str(absi(n))
	var out := ""
	var count := 0
	for i in range(s.length() - 1, -1, -1):
		out = s[i] + out
		count += 1
		if count % 3 == 0 and i > 0:
			out = "," + out
	return ("-" if n < 0 else "") + out
