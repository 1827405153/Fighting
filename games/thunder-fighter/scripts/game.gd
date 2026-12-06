extends Node2D
## 雷霆战机：状态机、UI 绘制与输入处理（spec 009：手机适配版）。
##
## 布局模型：设计基准 540 宽；`stretch/aspect = expand` 下高度随手机变长。
## 横纵坐标一律按视口 vp 计算，不再写死 960。
## 输入：键盘（桌面）与触屏（拖动移动 / 点按钮）统一到同一套动作分发。

const WorldScript := preload("res://scripts/world.gd")
const LeaderboardDB := preload("res://scripts/shared/leaderboard_db.gd")
const PixelFont := preload("res://scripts/ui/pixel_font.gd")
const AudioSystem := preload("res://scripts/systems/audio.gd")

enum State { TITLE, PLAYING, PAUSED, GAMEOVER, NAME_ENTRY, LEADERBOARD }

const BASE_W := 540.0
const SETTINGS_PATH := "user://settings.json"

const C_BG := Color("0a0e1a")
const C_TEXT := Color("e2e8f0")
const C_DIM := Color(0.55, 0.60, 0.70)
const C_PLAYER := Color("4cc9f0")
const C_ACCENT := Color("ffd166")
const C_DANGER := Color("ef476f")
const C_PANEL := Color(0.04, 0.06, 0.12, 0.92)

const SAFE_TOP := 16.0
const SAFE_BOTTOM := 20.0
const BTN_H := 96.0

var state: int = State.TITLE
var world: Node2D
var audio: Node
var board
var muted := false
var menu_index := 0
var pause_index := 0
var name_text := ""
var last_rank := -1
var last_result := {}
var name_hint := 0.0

# 布局
var vp := Vector2(540, 960)
var cx := 270.0
var mobile := false
var landscape := false
## 战场区域：固定 540:960 竖向比例，居中显示（平板 / 超宽窗口两侧留边）
const FIELD_ASPECT := 540.0 / 960.0
var field_w := 540.0
var field_x := 0.0
var _backdrop: ColorRect

# 触屏/按钮
var _buttons: Array = []
var _pressed_rect := Rect2()
var _pressed_at := -1000
var _last_touch_ms := -1000
var seq: InputSequence
var boost_used := false
var _boost_msg := ""
var _boost_timer := 0.0
var _scroll := 0.0
var _scroll_drag := false

const NAME_POOL := ["ACE", "NOVA", "VIPER", "BLAZE", "GHOST", "RAVEN", "ORION", "ZERO"]


func _ready() -> void:
	audio = AudioSystem.new()
	add_child(audio)

	_load_settings()
	audio.muted = muted

	seq = InputSequence.new()

	board = LeaderboardDB.new("thunder-fighter")
	board.load_saved()

	# 背景层：垫在世界层（z=-10）后面，负责铺满全屏底色
	_backdrop = ColorRect.new()
	_backdrop.color = Color("05060c")
	_backdrop.z_index = -20
	_backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_backdrop)

	world = WorldScript.new()
	world.z_index = -10
	world.audio = audio
	world.game_over.connect(_on_game_over)
	add_child(world)
	world.visible = false


	mobile = DisplayServer.is_touchscreen_available() or OS.get_environment("BJ_MOBILE") == "1"
	_relayout()
	get_viewport().size_changed.connect(_relayout)


func _relayout() -> void:
	vp = get_viewport_rect().size
	# 战场锁定竖向比例并居中：平板上不会把 540 宽的设计拉宽
	field_w = minf(vp.x, vp.y * FIELD_ASPECT)
	field_x = (vp.x - field_w) * 0.5
	cx = field_x + field_w * 0.5
	# 只有战场被压得太窄（手机横屏）才提示转屏；平板横屏仍可玩
	landscape = vp.x > vp.y and field_w < vp.x * 0.40

	if world != null:
		world.position = Vector2(field_x, 0.0)
		world.W = field_w
		world.H = vp.y
		world.EDGE_BOTTOM = vp.y - 120.0
		world.player_pos.x = clampf(world.player_pos.x, 16.0, field_w - 16.0)
		world.player_pos.y = clampf(world.player_pos.y, 24.0, world.EDGE_BOTTOM)
		world.touch_target = world.player_pos
	queue_redraw()


func _process(delta: float) -> void:
	# iOS 独立 PWA 旋转后不一定触发 size_changed，这里每帧兜底
	var size := get_viewport_rect().size
	if size.distance_to(vp) > 0.5:
		_relayout()

	name_hint = maxf(0.0, name_hint - delta)
	if _boost_timer > 0.0:
		_boost_timer = maxf(0.0, _boost_timer - delta)
	var world_states := [State.PLAYING, State.PAUSED, State.GAMEOVER]
	world.visible = state in world_states and not landscape

	# 键盘输入 → world 的输入向量（触屏时由拖动接管）
	if not world.touch_active:
		var dir := Vector2.ZERO
		if Input.is_key_pressed(KEY_LEFT) or Input.is_key_pressed(KEY_A):
			dir.x -= 1.0
		if Input.is_key_pressed(KEY_RIGHT) or Input.is_key_pressed(KEY_D):
			dir.x += 1.0
		if Input.is_key_pressed(KEY_UP) or Input.is_key_pressed(KEY_W):
			dir.y -= 1.0
		if Input.is_key_pressed(KEY_DOWN) or Input.is_key_pressed(KEY_S):
			dir.y += 1.0
		world.input_vector = dir
	world.focus = (not mobile) and Input.is_key_pressed(KEY_SHIFT)
	queue_redraw()


# ============================================================
#  输入
# ============================================================

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		_on_key(event.keycode)
		return

	if event is InputEventScreenTouch:
		if event.pressed:
			_on_press(event.position)
		else:
			_on_release()
		return

	if event is InputEventScreenDrag:
		_on_drag(event.relative)
		return

	# 桌面/网页上的鼠标：行为和单指触屏一致，便于本机验证
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			_on_press(event.position)
		else:
			_on_release()
		return

	if event is InputEventMouseMotion and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		_on_drag(event.relative)
		return


func _on_key(key: int) -> void:
	if landscape:
		return

	# 隐藏输入序列：↑↑↓↓←→←→BA（只在游戏中生效，不拦截其它按键）
	if key in [KEY_UP, KEY_DOWN, KEY_LEFT, KEY_RIGHT, KEY_B, KEY_A]:
		if seq.feed(key) and state == State.PLAYING:
			_apply_boost()
			return

	match state:
		State.TITLE:
			_menu_key(key, 3, menu_index, func(i): menu_index = i, _activate_menu)
		State.PLAYING:
			if key == KEY_ESCAPE:
				_pause()
			elif key == KEY_SPACE:
				world.use_bomb()
			elif key == KEY_F11:
				_toggle_fullscreen()
		State.PAUSED:
			_menu_key(key, 3, pause_index, func(i): pause_index = i, _activate_pause)
		State.GAMEOVER:
			if key == KEY_ENTER or key == KEY_KP_ENTER or key == KEY_SPACE:
				_begin_name_entry()
		State.NAME_ENTRY:
			if key == KEY_ENTER or key == KEY_KP_ENTER:
				_save_name()
			elif key == KEY_R:
				_random_name()
		State.LEADERBOARD:
			if key == KEY_ESCAPE or key == KEY_ENTER or key == KEY_KP_ENTER:
				state = State.TITLE
				menu_index = 0


func _menu_key(key: int, count: int, index: int, setter: Callable, activate: Callable) -> void:
	if key == KEY_UP or key == KEY_W:
		setter.call((index - 1 + count) % count)
	elif key == KEY_DOWN or key == KEY_S:
		setter.call((index + 1) % count)
	elif key == KEY_ENTER or key == KEY_KP_ENTER or key == KEY_SPACE:
		activate.call(index)


func _on_press(pos: Vector2) -> void:
	if landscape:
		# 旋转后视口可能已经变了但没触发事件，点一下先重算
		_relayout()
		if landscape:
			return
	var now := Time.get_ticks_msec()
	if now - _last_touch_ms < 120:      # 触屏 + 模拟鼠标可能各来一次
		return
	_last_touch_ms = now


	for b in _buttons:
		if (b["rect"] as Rect2).has_point(pos):
			_pressed_rect = b["rect"]
			_pressed_at = now
			_do_action(String(b["action"]))
			return

	# 没点到按钮：游戏中则开始拖动
	if state == State.PLAYING and not world.touch_active:
		world.touch_active = true
		world.touch_target = world.player_pos


func _on_drag(rel: Vector2) -> void:
	if state != State.PLAYING:
		return
	if world.touch_active:
		world.touch_target = Vector2(
			clampf(world.touch_target.x + rel.x, 16.0, field_w - 16.0),
			clampf(world.touch_target.y + rel.y, 24.0, world.EDGE_BOTTOM)
		)
	elif state == State.LEADERBOARD:
		_scroll -= rel.y
		_clamp_scroll()


func _on_release() -> void:
	world.touch_active = false


func _do_action(action: String) -> void:
	match action:
		"play":
			start_game()
		"best":
			state = State.LEADERBOARD
			_scroll = 0.0
		"sound":
			muted = not muted
			audio.muted = muted
			if not muted:
				audio.play("pickup")   # 开声音时给个即时反馈
			_save_settings()
		"pause":
			_pause()
		"resume":
			_resume()
		"restart":
			start_game()
		"quit":
			world.stop()
			world.reset()
			state = State.TITLE
		"random":
			_random_name()
		"save":
			_save_name()
		"back":
			state = State.TITLE
			menu_index = 0
		"name":
			_begin_name_entry()


func _activate_menu(index: int) -> void:
	match index:
		0: start_game()
		1:
			state = State.LEADERBOARD
			_scroll = 0.0
		2:
			muted = not muted
			audio.muted = muted
			_save_settings()


func _activate_pause(index: int) -> void:
	match index:
		0: _resume()
		1: start_game()
		2:
			world.stop()
			world.reset()
			state = State.TITLE


# ============================================================
#  状态转换
# ============================================================

## 隐藏输入序列：每局一次，火力拉满 + 99 炸弹 + 5 秒无敌
func _apply_boost() -> void:
	if boost_used:
		_boost_msg = "BOOST ALREADY USED"
		_boost_timer = 1.4
		queue_redraw()
		return
	boost_used = true
	world.apply_boost()
	audio.play("bomb")
	_boost_msg = "SECRET CODE"
	_boost_timer = 2.5
	queue_redraw()


func start_game() -> void:
	seq.reset()
	boost_used = false
	_boost_timer = 0.0
	_boost_msg = ""
	world.start()
	world.touch_active = false
	world.touch_target = world.player_pos
	state = State.PLAYING
	last_rank = -1
	last_result = {}
	name_text = ""
	pause_index = 0


func _pause() -> void:
	world.stop()
	world.touch_active = false
	state = State.PAUSED
	pause_index = 0


func _resume() -> void:
	world.running = true
	state = State.PLAYING


func _on_game_over() -> void:
	last_result = {
		"score": world.score_board.score,
		"wave": world.wave,
		"combo": world.score_board.max_combo,
		"time": world.time,
	}
	state = State.GAMEOVER
	audio.play("game_over")


func _begin_name_entry() -> void:
	name_text = ""
	name_hint = 0.0
	_random_name()
	state = State.NAME_ENTRY


func _random_name() -> void:
	var base: String = NAME_POOL[randi() % NAME_POOL.size()]
	name_text = "%s-%02d" % [base, randi() % 100]


## 保留原接口：测试与既有调用方使用
func _submit(raw_name: String) -> void:
	var stamp := int(Time.get_unix_time_from_system())
	last_rank = board.add(raw_name, world.score_board.score, world.wave, world.score_board.max_combo, stamp)
	board.save()
	state = State.LEADERBOARD
	_scroll = 0.0


func _save_name() -> void:
	if not LeaderboardDB.is_valid_name(name_text):
		_random_name()
	_submit(name_text)


func _toggle_fullscreen() -> void:
	var mode := DisplayServer.window_get_mode()
	if mode == DisplayServer.WINDOW_MODE_FULLSCREEN:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	else:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)


# ============================================================
#  持久化
# ============================================================

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		if board != null:
			board.save()
		_save_settings()


func _load_settings() -> void:
	if not FileAccess.file_exists(SETTINGS_PATH):
		return
	var file := FileAccess.open(SETTINGS_PATH, FileAccess.READ)
	if file == null:
		return
	var data = JSON.parse_string(file.get_as_text())
	file.close()
	if typeof(data) == TYPE_DICTIONARY:
		muted = bool(data.get("muted", false))


func _save_settings() -> void:
	var file := FileAccess.open(SETTINGS_PATH, FileAccess.WRITE)
	if file == null:
		return
	file.store_string(JSON.stringify({"muted": muted}))
	file.close()


# ============================================================
#  绘制
# ============================================================

func _draw() -> void:
	_buttons.clear()

	if landscape:
		_draw_rotate_overlay()
		return

	var world_states := [State.PLAYING, State.PAUSED, State.GAMEOVER]
	if state in world_states:
		_draw_side_margins()
	else:
		draw_rect(Rect2(0, 0, vp.x, vp.y), C_BG)
		_draw_decor()

	if state == State.PLAYING or state == State.PAUSED or state == State.GAMEOVER:
		_draw_hud()

	match state:
		State.TITLE:
			_draw_title()
		State.PLAYING:
			_draw_pause_button()
			_draw_boost_banner()
		State.PAUSED:
			_draw_pause()
		State.GAMEOVER:
			_draw_game_over()
		State.NAME_ENTRY:
			_draw_name_entry()
		State.LEADERBOARD:
			_draw_leaderboard()


func _draw_rotate_overlay() -> void:
	draw_rect(Rect2(0, 0, vp.x, vp.y), Color("050907"))
	var k := minf(vp.x, vp.y) / 540.0
	var icon := Vector2(cx, vp.y * 0.34)
	var w := 96.0 * k
	var h := 158.0 * k
	# 手机轮廓：深色填充 + 金色描边（之前描边颜色写成了透明）
	draw_rect(Rect2(icon.x - w / 2.0, icon.y - h / 2.0, w, h), Color(0.06, 0.09, 0.15, 1.0))
	draw_rect(Rect2(icon.x - w / 2.0, icon.y - h / 2.0, w, h), C_ACCENT, false, maxf(2.0, 3.0 * k))
	draw_rect(Rect2(icon.x - w * 0.14, icon.y + h * 0.34, w * 0.28, h * 0.05), C_DIM)
	# 旋转箭头
	draw_arc(icon + Vector2(w * 1.05, 0), h * 0.30, -PI * 0.55, PI * 0.55, 24,
			Color(C_ACCENT.r, C_ACCENT.g, C_ACCENT.b, 0.45), maxf(2.0, 3.0 * k))

	PixelFont.draw_centered(self, "ROTATE", cx, vp.y * 0.56, 5.0 * k, C_TEXT)
	PixelFont.draw_centered(self, "TO PORTRAIT", cx, vp.y * 0.56 + 46.0 * k, 3.2 * k, C_ACCENT)
	PixelFont.draw_centered(self, "THIS GAME IS PORTRAIT ONLY", cx, vp.y * 0.70, 1.5 * k, C_DIM)

## 战场两侧的留白：暗底 + 细金线，让居中战场看起来是"设计"而非"黑边"
func _draw_side_margins() -> void:
	if field_w >= vp.x - 1.0:
		return
	var edge := Color(0.30, 0.38, 0.52, 0.35)
	draw_line(Vector2(field_x, 0.0), Vector2(field_x, vp.y), edge, 1.0)
	draw_line(Vector2(field_x + field_w, 0.0), Vector2(field_x + field_w, vp.y), edge, 1.0)


func _draw_decor() -> void:
	for i in 40:
		var x := fmod(float(i) * 53.0, vp.x)
		var y := fmod(float(i) * 37.0 + float(Time.get_ticks_msec()) * 0.02, vp.y)
		var size := 3.0 if i % 7 == 0 else 2.0
		draw_rect(Rect2(x, y, size, size), Color(0.5, 0.56, 0.68, 0.55))

	# 装饰飞船只在标题页画，避免透到半透明面板后面
	if state == State.TITLE:
		draw_set_transform(Vector2(cx, vp.y * 0.42), 0.0)
		draw_rect(Rect2(-24.0, -9.0, 15.0, 24.0), C_PLAYER)
		draw_rect(Rect2(9.0, -9.0, 15.0, 24.0), C_PLAYER)
		draw_rect(Rect2(-9.0, -27.0, 18.0, 36.0), C_PLAYER)
		draw_rect(Rect2(-6.0, -21.0, 12.0, 15.0), C_TEXT)
		draw_rect(Rect2(-6.0, 15.0, 12.0, 12.0), C_ACCENT)
		draw_set_transform(Vector2.ZERO, 0.0)


func _draw_title() -> void:
	PixelFont.draw_centered(self, "THUNDER", cx, vp.y * 0.18, 8.0, C_PLAYER)
	PixelFont.draw_centered(self, "FIGHTER", cx, vp.y * 0.18 + 70.0, 8.0, C_TEXT)
	PixelFont.draw_centered(self, "PIXEL SHOOTER", cx, vp.y * 0.18 + 160.0, 2.0, C_DIM)

	var items := ["PLAY", "BEST 10", "SOUND " + ("ON" if not muted else "OFF")]
	var y := vp.y * 0.52
	for i in items.size():
		var rect := Rect2(cx - 170.0, y + float(i) * 132.0, 340.0, BTN_H)
		var primary := i == menu_index
		_draw_pill(rect, items[i], primary)
		_buttons.append({"rect": rect, "action": ["play", "best", "sound"][i]})

	PixelFont.draw_centered(self, "DRAG TO MOVE", cx, vp.y - SAFE_BOTTOM - 56.0, 1.6, C_DIM)


func _draw_pause_button() -> void:
	var rect := Rect2(field_x + field_w - 76.0, SAFE_TOP + 8.0, 60.0, 60.0)
	_draw_icon_button(rect, "pause")
	_buttons.append({"rect": rect, "action": "pause"})


func _draw_boost_banner() -> void:
	if _boost_timer <= 0.0 or _boost_msg == "":
		return
	var k := minf(field_w / 540.0, 1.4)
	var y := vp.y * 0.30
	var col := C_ACCENT if _boost_msg == "SECRET CODE" else C_DANGER
	PixelFont.draw_centered(self, _boost_msg, cx, y, 4.0 * k, col)
	if _boost_msg == "SECRET CODE":
		PixelFont.draw_centered(self, "MAX POWER · 99 BOMBS · 5S SHIELD", cx, y + 46.0 * k, 1.6 * k, C_TEXT)


func _draw_pause() -> void:
	draw_rect(Rect2(0, 0, vp.x, vp.y), Color(0.0, 0.0, 0.0, 0.55))
	PixelFont.draw_centered(self, "PAUSED", cx, vp.y * 0.30, 5.0, C_TEXT)

	var items := ["RESUME", "RESTART", "QUIT"]
	var y := vp.y * 0.42
	for i in items.size():
		var rect := Rect2(cx - 170.0, y + float(i) * 132.0, 340.0, BTN_H)
		_draw_pill(rect, items[i], i == pause_index)
		_buttons.append({"rect": rect, "action": ["resume", "restart", "quit"][i]})


func _draw_game_over() -> void:
	draw_rect(Rect2(0, 0, vp.x, vp.y), Color(0.0, 0.0, 0.0, 0.45))
	var panel := Rect2(40.0, vp.y * 0.22, vp.x - 80.0, 520.0)
	_draw_panel(panel)

	PixelFont.draw_centered(self, "GAME OVER", cx, vp.y * 0.22 + 60.0, 4.0, C_DANGER)
	PixelFont.draw_centered(self, "SCORE " + _pad(int(last_result.get("score", 0)), 6),
			cx, vp.y * 0.22 + 140.0, 2.4, C_TEXT)
	PixelFont.draw_centered(self, "WAVE " + str(last_result.get("wave", 1)),
			cx, vp.y * 0.22 + 190.0, 1.8, C_DIM)
	PixelFont.draw_centered(self, "BEST COMBO " + str(last_result.get("combo", 0)),
			cx, vp.y * 0.22 + 226.0, 1.8, C_DIM)

	var rect := Rect2(cx - 170.0, vp.y * 0.22 + 320.0, 340.0, BTN_H)
	_draw_pill(rect, "ENTER NAME", true)
	_buttons.append({"rect": rect, "action": "name"})


func _draw_name_entry() -> void:
	draw_rect(Rect2(0, 0, vp.x, vp.y), Color(0.0, 0.0, 0.0, 0.45))
	var panel := Rect2(40.0, vp.y * 0.26, vp.x - 80.0, 460.0)
	_draw_panel(panel)

	PixelFont.draw_centered(self, "YOUR NAME", cx, vp.y * 0.26 + 56.0, 3.0, C_TEXT)
	draw_rect(Rect2(cx - 150.0, vp.y * 0.26 + 120.0, 300.0, 74.0), Color(0.08, 0.10, 0.18))
	draw_rect(Rect2(cx - 150.0, vp.y * 0.26 + 120.0, 300.0, 3.0), C_PLAYER)
	PixelFont.draw_centered(self, name_text, cx, vp.y * 0.26 + 150.0, 2.4, C_TEXT)

	var r1 := Rect2(cx - 170.0, vp.y * 0.26 + 240.0, 160.0, BTN_H)
	_draw_pill(r1, "RANDOM", false)
	_buttons.append({"rect": r1, "action": "random"})

	var r2 := Rect2(cx + 10.0, vp.y * 0.26 + 240.0, 160.0, BTN_H)
	_draw_pill(r2, "SAVE", true)
	_buttons.append({"rect": r2, "action": "save"})

	if name_hint > 0.0:
		PixelFont.draw_centered(self, "INVALID NAME", cx, vp.y * 0.26 + 370.0, 1.6, C_DANGER)


func _draw_leaderboard() -> void:
	PixelFont.draw_centered(self, "BEST 10", cx, SAFE_TOP + 60.0, 3.4, C_TEXT)

	var top := SAFE_TOP + 120.0
	var row_h := 64.0
	var view_h := vp.y - top - 200.0
	var entries: Array = board.entries
	var total := float(entries.size()) * row_h
	_scroll = clampf(_scroll, 0.0, maxf(0.0, total - view_h))

	for i in entries.size():
		var y := top + float(i) * row_h - _scroll
		if y < top - row_h or y > top + view_h:
			continue
		var entry: Dictionary = entries[i]
		var color := C_ACCENT if (i + 1) == last_rank else C_TEXT
		PixelFont.draw_text(self, "%2d" % (i + 1), Vector2(50.0, y), 1.6, color)
		PixelFont.draw_text(self, str(entry["name"]), Vector2(110.0, y), 1.6, color)
		PixelFont.draw_text(self, _pad(int(entry["score"]), 6), Vector2(330.0, y), 1.6, color)
		PixelFont.draw_text(self, "W" + str(entry["wave"]), Vector2(450.0, y), 1.2, C_DIM)

	if total > view_h:
		PixelFont.draw_centered(self, "DRAG TO SCROLL", cx, vp.y - 170.0, 1.3, C_DIM)

	var back := Rect2(cx - 170.0, vp.y - SAFE_BOTTOM - BTN_H - 20.0, 340.0, BTN_H)
	_draw_pill(back, "BACK", false)
	_buttons.append({"rect": back, "action": "back"})


func _draw_hud() -> void:
	var stats = world.score_board
	var panel_w := 250.0 if mobile else 210.0
	_draw_panel(Rect2(field_x + 12.0, SAFE_TOP - 8.0, panel_w, 84.0 if mobile else 76.0), 1.0)
	PixelFont.draw_text(self, "SCORE " + _pad(stats.score, 6), Vector2(field_x + 24.0, SAFE_TOP + 6.0), 2.7 if mobile else 2.0, C_TEXT)
	PixelFont.draw_text(self, "WAVE " + _pad(world.wave, 2), Vector2(field_x + 24.0, SAFE_TOP + 42.0), 1.9 if mobile else 1.5, C_PLAYER)

	var right := field_x + field_w - 96.0
	for i in world.lives:
		var x := right - float(i) * 22.0
		draw_rect(Rect2(x, SAFE_TOP + 8.0, 5.0, 12.0), C_PLAYER)
		draw_rect(Rect2(x - 4.0, SAFE_TOP + 10.0, 13.0, 6.0), C_PLAYER)
	# 炸弹：最多画 4 个图标，再多就用数字（序列给到 99 颗时不会铺满整行）
	var shown_bombs := mini(world.bombs, 4)
	for i in shown_bombs:
		var x := right - float(i) * 22.0
		draw_rect(Rect2(x, SAFE_TOP + 34.0, 10.0, 10.0), C_ACCENT)
		draw_rect(Rect2(x + 3.0, SAFE_TOP + 31.0, 5.0, 4.0), C_DANGER)
	if world.bombs > shown_bombs:
		PixelFont.draw_text(self, "x%d" % world.bombs,
				Vector2(right - float(shown_bombs) * 22.0 - 42.0, SAFE_TOP + 34.0), 1.2, C_ACCENT)

	if boost_used:
		PixelFont.draw_text(self, "BOOST", Vector2(field_x + field_w - 118.0, SAFE_TOP + 60.0), 1.2, C_DANGER)

	if stats.combo >= 2:
		PixelFont.draw_centered(self, "COMBO x%d  X%d" % [stats.combo, stats.multiplier],
				cx, SAFE_TOP + 96.0, 1.9 if mobile else 1.5, C_ACCENT)

	if world.boss != null:
		var ratio: float = clampf(world.boss["hp"] / world.boss["max_hp"], 0.0, 1.0)
		var bw := field_w - 160.0
		draw_rect(Rect2(field_x + 80.0, SAFE_TOP + 76.0, bw, 8.0), Color(0.2, 0.1, 0.2))
		draw_rect(Rect2(field_x + 80.0, SAFE_TOP + 76.0, bw * ratio, 8.0), C_DANGER)

	if world.boss_warning > 0.0 and int(Time.get_ticks_msec() / 200) % 2 == 0:
		PixelFont.draw_centered(self, "WARNING", cx, vp.y * 0.32, 4.0, C_DANGER)


# ============================================================
#  小部件
# ============================================================

func _draw_panel(rect: Rect2, alpha: float = 1.0) -> void:
	var col := Color(0.03, 0.05, 0.10, 0.94 * alpha)
	draw_rect(rect, col)
	draw_rect(rect, Color(0.30, 0.38, 0.52, 0.55 * alpha), false, 2.0)


func _draw_pill(rect: Rect2, label: String, primary: bool) -> void:
	var pressed := _pressed_rect == rect and Time.get_ticks_msec() - _pressed_at < 140
	var fill := Color(0.06, 0.09, 0.16, 0.95)
	var border := C_ACCENT if primary else Color(0.35, 0.42, 0.55)
	if pressed:
		fill = fill.lightened(0.18)
		border = border.lightened(0.25)

	var radius := 18.0
	draw_rect(rect, fill)
	_stroke_round(rect, int(radius), border, 2.0)
	if primary and not pressed:
		_stroke_round(rect.grow(-6.0), int(radius - 4.0),
				Color(C_ACCENT.r, C_ACCENT.g, C_ACCENT.b, 0.28), 1.0)
	var label_scale := 2.8 if mobile else 2.2
	PixelFont.draw_centered(self, label, rect.position.x + rect.size.x * 0.5,
			rect.position.y + rect.size.y * 0.5 - 10.0, label_scale, C_TEXT if primary else C_DIM)


func _draw_icon_button(rect: Rect2, icon: String) -> void:
	var pressed := _pressed_rect == rect and Time.get_ticks_msec() - _pressed_at < 140
	var fill := Color(0.06, 0.09, 0.16, 0.85)
	if pressed:
		fill = fill.lightened(0.18)
	draw_rect(rect, fill)
	_stroke_round(rect, 14, Color(0.35, 0.42, 0.55), 2.0)
	var c := rect.position + rect.size * 0.5
	if icon == "pause":
		draw_rect(Rect2(c.x - 11.0, c.y - 14.0, 8.0, 28.0), C_TEXT)
		draw_rect(Rect2(c.x + 3.0, c.y - 14.0, 8.0, 28.0), C_TEXT)


func _stroke_round(rect: Rect2, radius: int, color: Color, width: float) -> void:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0, 0, 0, 0)
	sb.set_corner_radius_all(radius)
	sb.set_border_width_all(int(maxf(width, 1.0)))
	sb.border_color = color
	draw_style_box(sb, rect)


func _clamp_scroll() -> void:
	var row_h := 64.0
	var top := SAFE_TOP + 120.0
	var view_h := vp.y - top - 200.0
	var total := float(board.entries.size()) * row_h
	_scroll = clampf(_scroll, 0.0, maxf(0.0, total - view_h))


func _pad(value: int, digits: int) -> String:
	var text := str(maxi(0, value))
	while text.length() < digits:
		text = "0" + text
	return text
