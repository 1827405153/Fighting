extends Node2D
## 雷霆战机：状态机、UI 绘制与输入处理。
## 玩法模拟在 world.gd，纯逻辑在 scripts/core/。

const WorldScript := preload("res://scripts/world.gd")
const LeaderboardDB := preload("res://scripts/shared/leaderboard_db.gd")
const PixelFont := preload("res://scripts/ui/pixel_font.gd")
const AudioSystem := preload("res://scripts/systems/audio.gd")

enum State { TITLE, PLAYING, PAUSED, GAMEOVER, NAME_ENTRY, LEADERBOARD }

const W := 540.0
const H := 960.0
const SETTINGS_PATH := "user://settings.json"

const C_BG := Color("0a0e1a")
const C_TEXT := Color("e2e8f0")
const C_DIM := Color(0.55, 0.60, 0.70)
const C_PLAYER := Color("4cc9f0")
const C_ACCENT := Color("ffd166")
const C_DANGER := Color("ef476f")
const C_PANEL := Color(0.04, 0.06, 0.12, 0.92)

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


func _ready() -> void:
	audio = AudioSystem.new()
	add_child(audio)

	_load_settings()
	audio.muted = muted

	board = LeaderboardDB.new("thunder-fighter")
	board.load_saved()

	world = WorldScript.new()
	world.z_index = -10
	world.audio = audio
	world.game_over.connect(_on_game_over)
	add_child(world)
	world.visible = false


func _process(delta: float) -> void:
	name_hint = maxf(0.0, name_hint - delta)
	var world_states := [State.PLAYING, State.PAUSED, State.GAMEOVER]
	world.visible = state in world_states
	queue_redraw()


func _unhandled_input(event: InputEvent) -> void:
	if not (event is InputEventKey) or not event.pressed or event.echo:
		return
	var key: int = event.keycode

	match state:
		State.TITLE:
			_title_input(key)
		State.PLAYING:
			if key == KEY_ESCAPE:
				_pause()
			elif key == KEY_SPACE:
				world.use_bomb()
			elif key == KEY_F11:
				_toggle_fullscreen()
		State.PAUSED:
			_pause_input(key)
		State.GAMEOVER:
			if key == KEY_ENTER or key == KEY_KP_ENTER or key == KEY_SPACE:
				_begin_name_entry()
		State.NAME_ENTRY:
			_name_input(event)
		State.LEADERBOARD:
			if key == KEY_ESCAPE or key == KEY_ENTER or key == KEY_KP_ENTER:
				state = State.TITLE
				menu_index = 0


func _title_input(key: int) -> void:
	var items := 3
	if key == KEY_UP or key == KEY_W:
		menu_index = (menu_index - 1 + items) % items
	elif key == KEY_DOWN or key == KEY_S:
		menu_index = (menu_index + 1) % items
	elif key == KEY_ENTER or key == KEY_KP_ENTER or key == KEY_SPACE:
		if menu_index == 0:
			start_game()
		elif menu_index == 1:
			state = State.LEADERBOARD
		else:
			muted = not muted
			audio.muted = muted
			_save_settings()


func _pause_input(key: int) -> void:
	var items := 3
	if key == KEY_ESCAPE:
		_resume()
	elif key == KEY_UP or key == KEY_W:
		pause_index = (pause_index - 1 + items) % items
	elif key == KEY_DOWN or key == KEY_S:
		pause_index = (pause_index + 1) % items
	elif key == KEY_ENTER or key == KEY_KP_ENTER or key == KEY_SPACE:
		if pause_index == 0:
			_resume()
		elif pause_index == 1:
			start_game()
		else:
			world.stop()
			world.reset()
			state = State.TITLE


func _name_input(event: InputEvent) -> void:
	var key: int = event.keycode
	if key == KEY_BACKSPACE:
		if name_text.length() > 0:
			name_text = name_text.substr(0, name_text.length() - 1)
		return
	if key == KEY_ENTER or key == KEY_KP_ENTER:
		if LeaderboardDB.is_valid_name(name_text):
			_submit(name_text)
		else:
			name_hint = 1.0
		return
	if key == KEY_ESCAPE:
		_submit("PLAYER")
		return

	var ch := char(event.unicode)
	if ch.length() != 1:
		return
	var up := ch.to_upper()
	var code := up.unicode_at(0)
	var allowed := up == " " or up == "-" or up == "_" \
		or (code >= 48 and code <= 57) or (code >= 65 and code <= 90)
	if allowed and name_text.length() < LeaderboardDB.NAME_MAX:
		name_text += up


func start_game() -> void:
	world.start()
	state = State.PLAYING
	last_rank = -1
	last_result = {}
	name_text = ""
	pause_index = 0


func _pause() -> void:
	world.stop()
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
	state = State.NAME_ENTRY


func _submit(raw_name: String) -> void:
	var stamp := int(Time.get_unix_time_from_system())
	last_rank = board.add(raw_name, world.score_board.score, world.wave, world.score_board.max_combo, stamp)
	board.save()
	state = State.LEADERBOARD


func _toggle_fullscreen() -> void:
	var mode := DisplayServer.window_get_mode()
	if mode == DisplayServer.WINDOW_MODE_FULLSCREEN:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	else:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)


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


func _draw() -> void:
	var world_states := [State.PLAYING, State.PAUSED, State.GAMEOVER]
	if not (state in world_states):
		draw_rect(Rect2(0, 0, W, H), C_BG)
		_draw_decor()

	if state == State.PLAYING or state == State.PAUSED or state == State.GAMEOVER:
		_draw_hud()

	match state:
		State.TITLE:
			_draw_title()
		State.PAUSED:
			_draw_pause()
		State.GAMEOVER:
			_draw_game_over()
		State.NAME_ENTRY:
			_draw_name_entry()
		State.LEADERBOARD:
			_draw_leaderboard()


func _draw_decor() -> void:
	for i in 40:
		var x := fmod(float(i) * 53.0, W)
		var y := fmod(float(i) * 37.0 + float(Time.get_ticks_msec()) * 0.02, H)
		var size := 3.0 if i % 7 == 0 else 2.0
		draw_rect(Rect2(x, y, size, size), Color(0.5, 0.56, 0.68, 0.55))
	draw_set_transform(Vector2(W * 0.5, 415.0), 0.0)
	draw_rect(Rect2(-24.0, -9.0, 15.0, 24.0), C_PLAYER)
	draw_rect(Rect2(9.0, -9.0, 15.0, 24.0), C_PLAYER)
	draw_rect(Rect2(-9.0, -27.0, 18.0, 36.0), C_PLAYER)
	draw_rect(Rect2(-6.0, -21.0, 12.0, 15.0), C_TEXT)
	draw_rect(Rect2(-6.0, 15.0, 12.0, 12.0), C_ACCENT)
	draw_set_transform(Vector2.ZERO, 0.0)


func _draw_title() -> void:
	PixelFont.draw_centered(self, "THUNDER", W * 0.5, 170.0, 8.0, C_PLAYER)
	PixelFont.draw_centered(self, "FIGHTER", W * 0.5, 240.0, 8.0, C_TEXT)
	PixelFont.draw_centered(self, "PIXEL SHOOTER", W * 0.5, 330.0, 2.0, C_DIM)

	var items := ["PLAY", "BEST 10", "SOUND " + ("ON" if not muted else "OFF")]
	_draw_menu(items, menu_index, 520.0)
	PixelFont.draw_centered(self, "ENTER TO SELECT", W * 0.5, 700.0, 2.0, C_DIM)
	PixelFont.draw_centered(self, "ARROWS OR WASD TO FLY", W * 0.5, 760.0, 1.5, C_DIM)
	PixelFont.draw_centered(self, "SHIFT TO FOCUS  SPACE TO BOMB", W * 0.5, 790.0, 1.5, C_DIM)


func _draw_hud() -> void:
	var stats = world.score_board
	PixelFont.draw_text(self, "SCORE " + _pad(stats.score, 6), Vector2(16.0, 14.0), 2.0, C_TEXT)
	PixelFont.draw_text(self, "WAVE " + _pad(world.wave, 2), Vector2(16.0, 40.0), 1.5, C_PLAYER)

	for i in world.lives:
		var x := W - 26.0 - float(i) * 18.0
		draw_rect(Rect2(x, 16.0, 4.0, 10.0), C_PLAYER)
		draw_rect(Rect2(x - 3.0, 18.0, 10.0, 5.0), C_PLAYER)

	for i in world.bombs:
		var x := W - 26.0 - float(i) * 18.0
		draw_rect(Rect2(x, 38.0, 8.0, 8.0), C_ACCENT)
		draw_rect(Rect2(x + 2.0, 36.0, 4.0, 3.0), C_DANGER)

	if stats.combo >= 2:
		PixelFont.draw_centered(self, "COMBO x%d  X%d" % [stats.combo, stats.multiplier], W * 0.5, 74.0, 1.5, C_ACCENT)

	if world.boss != null:
		var ratio: float = clampf(world.boss["hp"] / world.boss["max_hp"], 0.0, 1.0)
		draw_rect(Rect2(80.0, 60.0, W - 160.0, 8.0), Color(0.2, 0.1, 0.2))
		draw_rect(Rect2(80.0, 60.0, (W - 160.0) * ratio, 8.0), C_DANGER)

	if world.boss_warning > 0.0 and int(Time.get_ticks_msec() / 200) % 2 == 0:
		PixelFont.draw_centered(self, "WARNING", W * 0.5, 300.0, 4.0, C_DANGER)


func _draw_pause() -> void:
	draw_rect(Rect2(0, 0, W, H), Color(0.0, 0.0, 0.0, 0.55))
	PixelFont.draw_centered(self, "PAUSED", W * 0.5, 300.0, 5.0, C_TEXT)
	_draw_menu(["RESUME", "RESTART", "QUIT"], pause_index, 450.0)


func _draw_game_over() -> void:
	draw_rect(Rect2(60.0, 260.0, W - 120.0, 400.0), C_PANEL)
	PixelFont.draw_centered(self, "GAME OVER", W * 0.5, 300.0, 4.0, C_DANGER)
	PixelFont.draw_centered(self, "SCORE " + _pad(int(last_result.get("score", 0)), 6), W * 0.5, 380.0, 2.0, C_TEXT)
	PixelFont.draw_centered(self, "WAVE " + str(last_result.get("wave", 1)), W * 0.5, 416.0, 1.5, C_DIM)
	PixelFont.draw_centered(self, "BEST COMBO " + str(last_result.get("combo", 0)), W * 0.5, 446.0, 1.5, C_DIM)
	PixelFont.draw_centered(self, "PRESS ENTER", W * 0.5, 530.0, 2.0, C_PLAYER)


func _draw_name_entry() -> void:
	draw_rect(Rect2(60.0, 300.0, W - 120.0, 320.0), C_PANEL)
	PixelFont.draw_centered(self, "YOUR NAME", W * 0.5, 330.0, 3.0, C_TEXT)
	draw_rect(Rect2(110.0, 400.0, W - 220.0, 50.0), Color(0.08, 0.10, 0.18))
	draw_rect(Rect2(110.0, 400.0, W - 220.0, 2.0), C_PLAYER)

	var shown := name_text
	if int(Time.get_ticks_msec() / 400) % 2 == 0:
		shown += "_"
	PixelFont.draw_centered(self, shown, W * 0.5, 416.0, 2.0, C_TEXT)

	PixelFont.draw_centered(self, "%d / %d" % [name_text.length(), LeaderboardDB.NAME_MAX], W * 0.5, 462.0, 1.2, C_DIM)
	PixelFont.draw_centered(self, "ENTER TO SAVE", W * 0.5, 520.0, 1.5, C_PLAYER)
	PixelFont.draw_centered(self, "2 TO 20 LETTERS OR NUMBERS", W * 0.5, 548.0, 1.2, C_DIM)
	if name_hint > 0.0:
		PixelFont.draw_centered(self, "NAME IS TOO SHORT", W * 0.5, 578.0, 1.2, C_DANGER)


func _draw_leaderboard() -> void:
	PixelFont.draw_centered(self, "BEST 10", W * 0.5, 120.0, 4.0, C_ACCENT)
	if board.entries.is_empty():
		PixelFont.draw_centered(self, "NO SCORES YET", W * 0.5, 300.0, 2.0, C_DIM)
	else:
		PixelFont.draw_text(self, "RANK  NAME            SCORE", Vector2(70.0, 220.0), 1.5, C_DIM)
		for i in board.entries.size():
			var entry: Dictionary = board.entries[i]
			var y := 260.0 + float(i) * 34.0
			var color := C_ACCENT if i + 1 == last_rank else C_TEXT
			var name := str(entry["name"])
			PixelFont.draw_text(self, "%2d" % (i + 1), Vector2(70.0, y), 1.5, color)
			PixelFont.draw_text(self, name, Vector2(150.0, y), 1.5, color)
			PixelFont.draw_text(self, _pad(int(entry["score"]), 6), Vector2(330.0, y), 1.5, color)
			PixelFont.draw_text(self, "W" + str(entry["wave"]), Vector2(440.0, y), 1.2, C_DIM)
	PixelFont.draw_centered(self, "ESC TO BACK", W * 0.5, 800.0, 1.5, C_DIM)


func _draw_menu(items: Array, index: int, y: float) -> void:
	for i in items.size():
		var color := C_PLAYER if i == index else C_DIM
		var label: String = ("= " if i == index else "  ") + str(items[i])
		PixelFont.draw_centered(self, label, W * 0.5, y + float(i) * 42.0, 2.5, color)


func _pad(value: int, digits: int) -> String:
	var text := str(maxi(0, value))
	while text.length() < digits:
		text = "0" + text
	return text
