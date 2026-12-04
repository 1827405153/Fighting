extends Node2D
## 桌面与交互层：绒布桌面、发牌/翻牌动效、HUD、老钱风按钮、结算、经济系统与排行榜。
## 只读 GameFlow 的状态并表现，不参与规则判定。

const CARD_W := 110.0
const CARD_H := 154.0
const CARD_SPACING := 84.0
const DEALER_Y := 132.0
const PLAYER_Y := 414.0
const SHOE_POS := Vector2(1180, 92)
const BET_CENTER := Vector2(640, 296)
const BET_RADIUS := 44.0
const BUTTON_Y := 552.0
const BUTTON_W := 140.0
const BUTTON_H := 50.0
const CHIP_ROW_Y := 490.0
const CHIP_BTN_W := 84.0
const CHIP_BTN_H := 36.0
const FOOTER_Y := 668.0

const CLAIM_AMOUNT := 5000
const BAILOUT_AMOUNT := 1000

# 调色板（design.md §7.1）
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

## 会话（一次"领取本金 → 结束"）
var session_peak: int = 0
var session_recorded: bool = false
var lb_highlight: int = -1
var display_chips: float = 0.0
var _count_tween: Tween

## 科乐美秘技（spec 004）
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


func _ready() -> void:
	_font_display = _load_font("res://fonts/georgia.ttf", "res://fonts/georgiab.ttf")
	_font_ui = _load_font("res://fonts/segoeui.ttf", "res://fonts/segoeuib.ttf")
	_font_ui_bold = _load_font("res://fonts/segoeuib.ttf", "res://fonts/segoeuib.ttf")

	flow = GameFlow.new(randi())
	leaderboard = Leaderboard.new()
	leaderboard.load_entries()

	konami = Konami.new()
	_overlay = ColorRect.new()
	_overlay.size = Vector2(1280, 720)
	_overlay.color = Color(0, 0, 0, 0)
	_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_overlay.z_index = 50
	add_child(_overlay)

	audio = AudioManager.new()
	add_child(audio)
	phase = "title"
	queue_redraw()


func _process(delta: float) -> void:
	# 标题页有呼吸提示，需要持续重绘；其余状态只在变化时重绘（AC-14）
	if phase == "title" or phase == "claim" or phase == "leaderboard":
		queue_redraw()

	# 科乐美金光：0.6 秒内线性衰减（AC-4）
	if cheat_flash > 0.0:
		cheat_flash = maxf(0.0, cheat_flash - delta / 0.6)
		if _overlay != null:
			_overlay.color = Color(GOLD.r, GOLD.g, GOLD.b, 0.20 * cheat_flash)
		queue_redraw()


func _load_font(path: String, fallback: String) -> Font:
	for p in [path, fallback]:
		if ResourceLoader.exists(p):
			var f := load(p)
			if f is Font:
				return f
	return ThemeDB.fallback_font


# ============================================================
#  输入
# ============================================================

func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		_on_key(event.keycode)
	elif event is InputEventMouseButton and event.pressed \
			and event.button_index == MOUSE_BUTTON_LEFT:
		_on_click(event.position)


func _on_key(code: int) -> void:
	if code == KEY_M:
		audio.toggle_mute()
		sub_message = "MUTED" if audio.muted else ""
		queue_redraw()
		return

	# 科乐美秘技：↑↑↓↓←→←→BA（AC-1）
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
	# 触屏：标题页任意位置可点（iPhone 上没有空格键）
	if phase == "title":
		phase = "claim"
		queue_redraw()
		return
	for b in _buttons:
		if b["rect"].has_point(pos):
			b["callback"].call()
			return


# ============================================================
#  会话与经济
# ============================================================

## AC-1 领取本金
func _claim_bankroll() -> void:
	flow.bankroll.chips = CLAIM_AMOUNT
	flow.initial_chips = CLAIM_AMOUNT
	flow.next_hand()          # 把状态机复位到 betting
	session_peak = CLAIM_AMOUNT
	_clamp_bet()
	session_recorded = false
	lb_highlight = -1
	bet = mini(50, CLAIM_AMOUNT)
	phase = "betting"
	_clear_cards()
	message = ""
	sub_message = ""
	audio.play("chip_payout")
	_count_to(float(CLAIM_AMOUNT))
	queue_redraw()


## AC-2 救急金
func _claim_bailout() -> void:
	if flow.bankroll.chips >= Bankroll.MIN_BET:
		_flash_error("funds")
		return
	flow.bankroll.chips += BAILOUT_AMOUNT
	flow.next_hand()
	_touch_peak()
	_clamp_bet()
	phase = "betting"
	message = ""
	sub_message = ""
	audio.play("chip_payout")
	_count_to(float(flow.bankroll.chips))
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


## AC-3 峰值跟踪
func _touch_peak() -> void:
	session_peak = Leaderboard.next_peak(session_peak, flow.bankroll.chips)


## AC-4 结束会话并写入排行榜（同一会话只写一次）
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
	if busy:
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
	if busy:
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


## 视觉同步完成后，根据 flow 状态切换 phase 并触发结算表现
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
#  卡牌节点与动画
# ============================================================

func _card_pos(hand_index: int, card_index: int, count_in_hand: int, hand_count: int) -> Vector2:
	var center_x := 640.0
	if hand_count > 1:
		var span := 300.0
		center_x = 640.0 + (float(hand_index) - float(hand_count - 1) / 2.0) * span
	var hand_width := CARD_W + float(maxi(count_in_hand - 1, 0)) * CARD_SPACING
	var start_x := center_x - hand_width / 2.0 + CARD_W / 2.0
	return Vector2(start_x + float(card_index) * CARD_SPACING, PLAYER_Y)


func _dealer_pos(index: int, count: int) -> Vector2:
	var hand_width := CARD_W + float(maxi(count - 1, 0)) * CARD_SPACING
	var start_x := 640.0 - hand_width / 2.0 + CARD_W / 2.0
	return Vector2(start_x + float(index) * CARD_SPACING, DEALER_Y)


func _make_card(card_data: Dictionary, face_up: bool) -> CardView:
	var n := CardView.new()
	n.rank = String(card_data["rank"])
	n.suit = String(card_data["suit"])
	n.face_up = face_up
	add_child(n)
	return n


func _deal_anim(node: CardView, target: Vector2) -> void:
	node.position = SHOE_POS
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
	tw2.tween_property(node, "scale:x", 1.0, AnimConsts.FLIP * 0.5)
	await tw2.finished


## 把视觉节点补齐到与逻辑状态一致；animate=true 时新牌播放发牌动画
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
			if animate:
				var tw := create_tween()
				tw.tween_property(node, "position",
						_card_pos(hi, ci, hand.card_count(), hand_count),
						0.18).set_trans(Tween.TRANS_CUBIC)
			else:
				node.position = _card_pos(hi, ci, hand.card_count(), hand_count)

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
#  绘制分发
# ============================================================

func _draw() -> void:
	# 按钮表每帧重建：不同界面的按钮绝不互相残留（排行榜点不动的根因）
	_buttons.clear()
	_draw_table()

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


# ============================================================
#  桌面
# ============================================================

func _draw_table() -> void:
	# 1. 房间底色
	draw_rect(Rect2(0, 0, 1280, 720), Color("070c0a"), true)

	# 5. 绒布先画（桌沿之后覆盖溢出）
	var felt := Rect2(44, 44, 1192, 632)
	_stroke_fill(felt, 50, Color("0b3a2c"), Color(0, 0, 0, 0), 0.0)
	# 内侧阴影：一圈圈很淡的深色描边，做出凹陷厚度（避免色阶断层）
	for i in 3:
		var inset := 1.0 + float(i) * 4.0
		_stroke_round(Rect2(felt.position.x + inset, felt.position.y + inset,
				felt.size.x - inset * 2.0, felt.size.y - inset * 2.0),
				int(50 - i * 2), Color(0.0, 0.0, 0.0, 0.022), 4.0)
	for i in 34:
		var t := 1.0 - float(i) / 34.0
		draw_circle(Vector2(640, 320), 520.0 * t + 40.0,
				Color(FELT_CENTER.r, FELT_CENTER.g, FELT_CENTER.b, 0.010 + 0.022 * (1.0 - t)))

	# 2. 木质外沿 + 打磨高光
	_stroke_round(Rect2(10, 10, 1260, 700), 66, Color("3a2418"), 28.0)
	_stroke_round(Rect2(13, 13, 1254, 694), 64, Color("5a3a24"), 2.0)
	# 3. 皮革包边
	_stroke_round(Rect2(34, 34, 1212, 652), 54, Color("123b2f"), 14.0)
	# 4. 金色滚边
	_stroke_round(Rect2(42, 42, 1196, 636), 50, Color(GOLD.r, GOLD.g, GOLD.b, 0.55), 1.5)

	# 桌面固定装饰
	_draw_chip_tray()
	_draw_shoe_box()

	if phase == "title" or phase == "claim" or phase == "leaderboard" or phase == "settled":
		return

	if phase == "betting":
		# 下注区弧形标语（下注态没有手牌，空间干净）
		_draw_arc_text("BLACKJACK PAYS 3 TO 2", BET_CENTER, 96.0, -PI / 2.0, 2.6, 11,
				Color(GOLD_LIGHT.r, GOLD_LIGHT.g, GOLD_LIGHT.b, 0.34), _font_display)
	# 打牌态不画标语：庄家点数与手牌已经占满纵向空间

func _stroke_round(rect: Rect2, radius: int, color: Color, width: float) -> void:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0, 0, 0, 0)
	sb.set_corner_radius_all(radius)
	sb.set_border_width_all(int(maxf(width, 1.0)))
	sb.border_color = color
	draw_style_box(sb, rect)


# ============================================================
#  标题 / 领取 / 排行榜
# ============================================================

func _draw_title() -> void:
	var fv := FontVariation.new()
	fv.base_font = _font_display
	fv.spacing_glyph = 14
	draw_string(fv, Vector2(0, 320), "BLACKJACK", HORIZONTAL_ALIGNMENT_CENTER, 1280, 76,
			Color(GOLD_LIGHT.r, GOLD_LIGHT.g, GOLD_LIGHT.b, 1.0))

	draw_line(Vector2(490, 362), Vector2(790, 362), Color(GOLD.r, GOLD.g, GOLD.b, 0.6), 1.0)

	var fv2 := FontVariation.new()
	fv2.base_font = _font_display
	fv2.spacing_glyph = 8
	draw_string(fv2, Vector2(0, 400), "PAYS 3 TO 2", HORIZONTAL_ALIGNMENT_CENTER, 1280, 24,
			Color(GOLD.r, GOLD.g, GOLD.b, 0.75))

	var fv3 := FontVariation.new()
	fv3.base_font = _font_ui_bold
	fv3.spacing_glyph = 5
	var pulse := 0.55 + 0.25 * sin(Time.get_ticks_msec() / 600.0)
	draw_string(fv3, Vector2(0, 540), "PRESS SPACE OR TAP TO SIT DOWN", HORIZONTAL_ALIGNMENT_CENTER,
			1280, 16, Color(GOLD_LIGHT.r, GOLD_LIGHT.g, GOLD_LIGHT.b, pulse))

	draw_string(_font_ui, Vector2(0, FOOTER_Y), "M  MUTE     SPACE  CONTINUE",
			HORIZONTAL_ALIGNMENT_CENTER, 1280, 12, Color(GOLD.r, GOLD.g, GOLD.b, 0.35))


## AC-1 领取本金页
func _draw_claim() -> void:
	var fv := FontVariation.new()
	fv.base_font = _font_ui_bold
	fv.spacing_glyph = 6
	draw_string(fv, Vector2(0, 250), "STARTING BANKROLL", HORIZONTAL_ALIGNMENT_CENTER,
			1280, 15, Color(GOLD.r, GOLD.g, GOLD.b, 0.8))

	var amount := "%s" % _thousands(CLAIM_AMOUNT)
	draw_string(_font_display, Vector2(0, 348), amount, HORIZONTAL_ALIGNMENT_CENTER,
			1280, 84, IVORY)

	draw_line(Vector2(500, 380), Vector2(780, 380), Color(GOLD.r, GOLD.g, GOLD.b, 0.5), 1.0)

	draw_string(_font_ui, Vector2(0, 424), "Take a seat. The house is already dealing.",
			HORIZONTAL_ALIGNMENT_CENTER, 1280, 14,
			Color(IVORY.r, IVORY.g, IVORY.b, 0.55))

	_draw_centered_button(Rect2(640 - 150, 486, 300, 54), true,
			"CLAIM & SIT DOWN", "SPACE", true)

	draw_string(_font_ui, Vector2(0, FOOTER_Y), "M  MUTE", HORIZONTAL_ALIGNMENT_CENTER,
			1280, 12, Color(GOLD.r, GOLD.g, GOLD.b, 0.35))


## AC-5 排行榜页
func _draw_leaderboard() -> void:
	var fv := FontVariation.new()
	fv.base_font = _font_ui_bold
	fv.spacing_glyph = 7
	draw_string(fv, Vector2(0, 120), "LEADERBOARD", HORIZONTAL_ALIGNMENT_CENTER, 1280, 16,
			Color(GOLD.r, GOLD.g, GOLD.b, 0.85))

	var title := FontVariation.new()
	title.base_font = _font_display
	title.spacing_glyph = 4
	draw_string(title, Vector2(0, 190), "SESSION RECORDS", HORIZONTAL_ALIGNMENT_CENTER,
			1280, 40, Color(GOLD_LIGHT.r, GOLD_LIGHT.g, GOLD_LIGHT.b, 0.95))

	var rows := leaderboard.top(Leaderboard.SHOW_ENTRIES)
	var header_y := 236
	var hf := FontVariation.new()
	hf.base_font = _font_ui_bold
	hf.spacing_glyph = 3
	draw_string(hf, Vector2(400, header_y), "PEAK", HORIZONTAL_ALIGNMENT_RIGHT, 160, 11,
			Color(GOLD.r, GOLD.g, GOLD.b, 0.5))
	draw_string(hf, Vector2(600, header_y), "FINAL", HORIZONTAL_ALIGNMENT_RIGHT, 160, 11,
			Color(GOLD.r, GOLD.g, GOLD.b, 0.5))

	if rows.is_empty():
		draw_string(_font_ui, Vector2(0, 340), "NO RECORDS YET — GO MAKE ONE",
				HORIZONTAL_ALIGNMENT_CENTER, 1280, 15,
				Color(IVORY.r, IVORY.g, IVORY.b, 0.45))
	else:
		var y := 272.0
		for i in rows.size():
			var row: Dictionary = rows[i]
			var is_current := i == lb_highlight
			if is_current:
				_stroke_fill(Rect2(356, y - 24, 568, 34), 4,
						Color(GOLD.r, GOLD.g, GOLD.b, 0.10),
						Color(GOLD.r, GOLD.g, GOLD.b, 0.55), 1.0)
			var col := Color(GOLD_LIGHT.r, GOLD_LIGHT.g, GOLD_LIGHT.b, 1.0) if is_current \
					else Color(IVORY.r, IVORY.g, IVORY.b, 0.72)
			draw_string(_font_display, Vector2(380, y), "%d" % (i + 1),
					HORIZONTAL_ALIGNMENT_LEFT, -1, 18,
					Color(col.r, col.g, col.b, 0.55))
			draw_string(_font_display, Vector2(400, y), _thousands(int(row["peak"])),
					HORIZONTAL_ALIGNMENT_RIGHT, 160, 20, col)
			draw_string(_font_display, Vector2(600, y), _thousands(int(row["final"])),
					HORIZONTAL_ALIGNMENT_RIGHT, 160, 20, col)
			y += 44.0

	# 底部按钮
	var bw := 210.0
	_draw_registered_button(Rect2(640 - bw - 8, 552, bw, BUTTON_H), true,
			"PLAY AGAIN", "SPACE", true, func(): _start_new_session())
	_draw_registered_button(Rect2(640 + 8, 552, bw, BUTTON_H), true,
			"TITLE", "ESC", false, func(): _go_title())

	draw_string(_font_ui, Vector2(0, FOOTER_Y),
			"PEAK = 本局最高筹码   FINAL = 结束时的筹码", HORIZONTAL_ALIGNMENT_CENTER,
			1280, 12, Color(GOLD.r, GOLD.g, GOLD.b, 0.35))


# ============================================================
#  HUD 与桌面元素
# ============================================================

func _draw_hud() -> void:
	var fv := FontVariation.new()
	fv.base_font = _font_ui_bold
	fv.spacing_glyph = 3
	draw_string(fv, Vector2(56, 70), "BANKROLL", HORIZONTAL_ALIGNMENT_LEFT, -1, 12,
			Color(GOLD.r, GOLD.g, GOLD.b, 0.7))
	draw_string(_font_display, Vector2(56, 102), "%s" % _thousands(int(round(display_chips))),
			HORIZONTAL_ALIGNMENT_LEFT, -1, 30, IVORY)
	draw_string(fv, Vector2(56, 126), "PEAK  %s" % _thousands(session_peak),
			HORIZONTAL_ALIGNMENT_LEFT, -1, 11,
			Color(GOLD.r, GOLD.g, GOLD.b, 0.55))

	if flow.dealer != null and flow.dealer.card_count() > 0:
		draw_string(fv, Vector2(0, DEALER_Y + CARD_H / 2.0 + 18), "DEALER  %s" % _dealer_score_text(),
				HORIZONTAL_ALIGNMENT_CENTER, 1280, 12,
				Color(GOLD_LIGHT.r, GOLD_LIGHT.g, GOLD_LIGHT.b, 0.55))

	if not flow.hands.is_empty():
		var h: Hand = flow.hands[flow.active] if flow.active < flow.hands.size() else flow.hands[0]
		var tag := "YOU" if flow.hands.size() == 1 else "HAND %d/%d" % [flow.active + 1, flow.hands.size()]
		draw_string(fv, Vector2(0, PLAYER_Y + CARD_H / 2.0 + 26), "%s  %d" % [tag, h.total()],
				HORIZONTAL_ALIGNMENT_CENTER, 1280, 12,
				Color(GOLD_LIGHT.r, GOLD_LIGHT.g, GOLD_LIGHT.b, 0.6))

	if phase == "betting" and not cheat_banner:
		draw_string(fv, Vector2(0, BET_CENTER.y + BET_RADIUS + 22), "BET %d" % bet,
				HORIZONTAL_ALIGNMENT_CENTER, 1280, 13,
				Color(GOLD_LIGHT.r, GOLD_LIGHT.g, GOLD_LIGHT.b, 0.8))

	# 副提示只在没有 banner 的界面由 HUD 负责，避免和 banner 重复
	if sub_message != "" and message == "":
		draw_string(_font_ui, Vector2(0, 522), sub_message, HORIZONTAL_ALIGNMENT_CENTER,
				1280, 13, Color(GOLD_LIGHT.r, GOLD_LIGHT.g, GOLD_LIGHT.b, 0.6))

func _dealer_score_text() -> String:
	if flow.dealer.card_count() == 1:
		return "%d + ?" % flow.dealer.total()
	if not _dealer_nodes.is_empty() and not _dealer_nodes[1].face_up:
		return "?"
	return "%d" % flow.dealer.total()


func _draw_hand_markers() -> void:
	if flow.hands.size() <= 1:
		return
	for i in flow.hands.size():
		var center_x := 640.0 + (float(i) - float(flow.hands.size() - 1) / 2.0) * 300.0
		var col := Color(GOLD.r, GOLD.g, GOLD.b, 0.8) if i == flow.active \
				else Color(GOLD.r, GOLD.g, GOLD.b, 0.2)
		draw_line(Vector2(center_x - 40, PLAYER_Y + CARD_H / 2.0 + 10),
				Vector2(center_x + 40, PLAYER_Y + CARD_H / 2.0 + 10), col, 2.0)


func _draw_bet_ring() -> void:
	# 结算、保险询问、破产时注区不参与交互，隐藏以免和提示文字打架
	if phase == "settled" or phase == "insurance" or phase == "out" or cheat_banner:
		return
	var segments := 28
	for i in segments:
		if i % 2 == 1:
			continue
		var a0 := TAU * float(i) / float(segments)
		var a1 := TAU * float(i + 1) / float(segments)
		draw_arc(BET_CENTER, BET_RADIUS, a0, a1, 6, Color(GOLD.r, GOLD.g, GOLD.b, 0.38), 1.5)

	if phase == "betting" or _table_bet() > 0:
		_draw_chip_stack(BET_CENTER)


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

	# 只标最上面一枚，其余叠着
	for i in stack.size():
		var d: int = stack[i]
		var c := Vector2(center.x, center.y + 8.0 - float(i) * 7.0)
		_draw_chip(c, 19.0, d)

func _table_bet() -> int:
	var total := 0
	for h in flow.hands:
		total += h.bet
	return total


# ============================================================
#  按钮（老钱风）
# ============================================================

func _draw_action_buttons() -> void:
	_buttons.clear()
	if phase == "betting":
		_draw_chip_buttons()

	var specs := _button_specs()
	if specs.is_empty():
		return
	var total_w := float(specs.size()) * BUTTON_W + float(specs.size() - 1) * 10.0
	var x := 640.0 - total_w / 2.0

	draw_line(Vector2(x, BUTTON_Y - 18), Vector2(x + total_w, BUTTON_Y - 18),
			Color(GOLD.r, GOLD.g, GOLD.b, 0.18), 1.0)

	for spec in specs:
		var rect := Rect2(x, BUTTON_Y, BUTTON_W, BUTTON_H)
		var enabled: bool = spec["enabled"]
		_draw_ornate_button(rect, enabled, spec["label"], spec["hint"], spec.get("primary", false))
		if enabled:
			_buttons.append({"rect": rect, "callback": spec["callback"]})
		x += BUTTON_W + 10.0

	draw_string(_font_ui, Vector2(0, FOOTER_Y),
			"M  MUTE      ↑/↓  BET      SHIFT+↑/↓  ±100      H / S / D / P  ACTIONS",
			HORIZONTAL_ALIGNMENT_CENTER, 1280, 12, Color(GOLD.r, GOLD.g, GOLD.b, 0.30))

func _draw_ornate_button(rect: Rect2, enabled: bool, label: String, hint: String,
		primary: bool = false) -> void:
	var a := 1.0 if enabled else 0.32
	var wide := rect.size.x >= 110.0
	# 内边距：宽按钮给端饰留位置，小按钮只留呼吸空间
	var pad := 24.0 if wide else 12.0
	var max_w := rect.size.x - pad * 2.0

	_stroke_fill(rect, 5, Color(0.016, 0.070, 0.055, 0.65),
			Color(GOLD.r, GOLD.g, GOLD.b, 0.78 * a), 1.0)
	_stroke_fill(rect.grow(-4.0), 4, Color(0, 0, 0, 0),
			Color(GOLD.r, GOLD.g, GOLD.b, 0.26 * a), 1.0)
	draw_line(rect.position + Vector2(7, 1.5), rect.position + Vector2(rect.size.x - 7, 1.5),
			Color(1, 1, 1, 0.09 * a), 1.0)
	if primary and enabled:
		_stroke_fill(rect.grow(-8.0), 3, Color(GOLD.r, GOLD.g, GOLD.b, 0.10),
				Color(GOLD.r, GOLD.g, GOLD.b, 0.16), 1.0)

	# 端饰只给宽按钮，避免小按钮拥挤
	if enabled and wide:
		for sx in [rect.position.x + 12.0, rect.end.x - 12.0]:
			draw_line(Vector2(sx, rect.position.y + 14),
					Vector2(sx, rect.end.y - 14), Color(GOLD.r, GOLD.g, GOLD.b, 0.30), 1.0)
			var cy := rect.position.y + rect.size.y / 2.0
			var d := 3.0
			draw_colored_polygon(PackedVector2Array([
				Vector2(sx, cy - d), Vector2(sx + d, cy),
				Vector2(sx, cy + d), Vector2(sx - d, cy),
			]), Color(GOLD.r, GOLD.g, GOLD.b, 0.55))

	var lf := FontVariation.new()
	lf.base_font = _font_display
	lf.spacing_glyph = 2
	var has_hint := hint != ""
	var size := 16 if wide else 14
	# 自动缩字，保证文字不顶到边框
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
				HORIZONTAL_ALIGNMENT_CENTER, rect.size.x, 8,
				Color(label_col.r, label_col.g, label_col.b, 0.45))

func _draw_centered_button(rect: Rect2, enabled: bool, label: String, hint: String,
		primary: bool = false) -> void:
	_draw_registered_button(rect, enabled, label, hint, primary, func(): _claim_bankroll())


## 画按钮并登记点击区域（带任意回调）
func _draw_registered_button(rect: Rect2, enabled: bool, label: String, hint: String,
		primary: bool, callback: Callable) -> void:
	_draw_ornate_button(rect, enabled, label, hint, primary)
	if enabled:
		_buttons.append({"rect": rect, "callback": callback})


func _stroke_fill(rect: Rect2, radius: int, fill: Color, border: Color, width: float) -> void:
	var sb := StyleBoxFlat.new()
	sb.bg_color = fill
	sb.set_corner_radius_all(radius)
	sb.set_border_width_all(int(maxf(width, 1.0)))
	sb.border_color = border
	draw_style_box(sb, rect)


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

func _draw_banner() -> void:
	if message == "":
		return
	var is_result := phase == "settled"
	var size := 50 if is_result else 30
	var col := Color(GOLD_LIGHT.r, GOLD_LIGHT.g, GOLD_LIGHT.b, 1.0)
	if message == "DEALER WINS":
		col = Color(0.95, 0.55, 0.55, 1.0)

	draw_set_transform(Vector2(640, 288), 0.0, Vector2(banner_scale, banner_scale))
	draw_string(_font_display, Vector2(-640, 0), message, HORIZONTAL_ALIGNMENT_CENTER,
			1280, size, col)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	if is_result and sub_message != "":
		var positive := sub_message.begins_with("+")
		var pcol := Color(0.55, 0.85, 0.62, 1.0) if positive else Color(0.9, 0.5, 0.5, 1.0)
		if sub_message == "0":
			pcol = Color(GOLD_LIGHT.r, GOLD_LIGHT.g, GOLD_LIGHT.b, 0.8)
		draw_string(_font_display, Vector2(0, 344), sub_message, HORIZONTAL_ALIGNMENT_CENTER,
				1280, 26, pcol)
	elif sub_message != "":
		draw_string(_font_ui, Vector2(0, 314), sub_message, HORIZONTAL_ALIGNMENT_CENTER,
				1280, 13, Color(GOLD_LIGHT.r, GOLD_LIGHT.g, GOLD_LIGHT.b, 0.55))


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


func _draw_chip(c: Vector2, r: float, denom: int, dim: float = 1.0) -> void:
	var col: Color = CHIP_COLORS.get(denom, Color.GRAY)
	var body := Color(col.r, col.g, col.b, dim)
	var dark := Color(col.r * 0.5, col.g * 0.5, col.b * 0.5, dim)
	# 侧壁（厚度）
	draw_circle(c + Vector2(0, r * 0.18), r, dark)
	# 面
	draw_circle(c, r, body)
	# 12 段边缘刻痕
	for k in 12:
		var ang := TAU * float(k) / 12.0 + PI / 12.0
		var dir := Vector2(cos(ang), sin(ang))
		draw_line(c + dir * (r * 0.74), c + dir * (r * 0.97),
				Color(1, 1, 1, 0.5 * dim), maxf(1.0, r * 0.10))
	# 外圈描边 + 内圈凹槽
	draw_arc(c, r, 0.0, TAU, 28, Color(0, 0, 0, 0.35 * dim), maxf(1.0, r * 0.06))
	draw_arc(c, r * 0.70, 0.0, TAU, 26, Color(0, 0, 0, 0.22 * dim), maxf(1.0, r * 0.05))
	draw_circle(c, r * 0.58, Color(1, 1, 1, 0.13 * dim))
	# 面额
	var fs := int(clampf(r * 0.62, 7.0, 12.0))
	draw_string(_font_ui_bold, Vector2(c.x - r, c.y + fs * 0.36), str(denom),
			HORIZONTAL_ALIGNMENT_CENTER, r * 2.0, fs, Color(1, 1, 1, 0.95 * dim))


func _draw_chip_tray() -> void:
	# 托盘凹槽
	var r := Rect2(996, 560, 222, 74)
	_stroke_fill(r, 12, Color(0.035, 0.10, 0.08, 0.92),
			Color(GOLD.r, GOLD.g, GOLD.b, 0.28), 1.0)
	_stroke_fill(r.grow(-4.0), 10, Color(0, 0, 0, 0.22), Color(0, 0, 0, 0), 0.0)
	# 5 枚筹码（面额 10/25/50/100/500）
	var values := [10, 25, 50, 100, 500]
	for i in values.size():
		var c := Vector2(r.position.x + 30.0 + float(i) * 41.0, r.position.y + 34.0)
		_draw_chip(c, 18.0, values[i])

func _draw_shoe_box() -> void:
	var r := Rect2(1090, 60, 98, 78)
	_stroke_fill(r, 7, Color("2a1a12"), Color(GOLD.r, GOLD.g, GOLD.b, 0.40), 1.0)
	for i in 3:
		var cr := Rect2(r.position.x + 12.0 + float(i) * 3.0,
				r.position.y + 8.0 + float(i) * 4.0, 54.0, 38.0)
		_stroke_fill(cr, 3, Color("4a0e1e"),
				Color(GOLD_DARK.r, GOLD_DARK.g, GOLD_DARK.b, 0.55), 1.0)
	draw_string(_font_ui_bold, Vector2(r.position.x, r.end.y - 12.0),
			"%d" % flow.shoe.remaining(), HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 11,
			Color(GOLD_LIGHT.r, GOLD_LIGHT.g, GOLD_LIGHT.b, 0.65))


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


## AC-4 自动纠正：余额变化后把注额夹到可承受范围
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


func _draw_chip_buttons() -> void:
	var specs := [
		{"label": "10", "delta": 10}, {"label": "25", "delta": 25},
		{"label": "50", "delta": 50}, {"label": "100", "delta": 100},
		{"label": "500", "delta": 500}, {"label": "ALL IN", "delta": -1},
	]
	var total := float(specs.size()) * CHIP_BTN_W + float(specs.size() - 1) * 8.0
	var x := 640.0 - total / 2.0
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
		x += CHIP_BTN_W + 8.0


## AC-2/3/4：发钱 + 表现；每会话一次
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
		queue_redraw()
