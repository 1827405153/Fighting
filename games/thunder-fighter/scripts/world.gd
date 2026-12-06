extends Node2D
## 雷霆战机玩法世界：数据驱动的实体数组 + 程序化像素绘制。
## 纯视觉与模拟层，UI 与状态机由 game.gd 负责。

signal game_over

var W := 540.0
var H := 960.0
const PLAYER_RADIUS := 3.0
const EDGE_X := 16.0
const EDGE_TOP := 24.0
var EDGE_BOTTOM := 840.0
const MAX_PARTICLES := 60
const MAX_PLAYER_BULLETS := 220
const MAX_ENEMY_BULLETS := 320

const Difficulty := preload("res://scripts/core/difficulty.gd")
const Score := preload("res://scripts/core/score.gd")
const Weapon := preload("res://scripts/core/weapon.gd")
const BossPatterns := preload("res://scripts/core/boss_patterns.gd")

const C_BG := Color("0a0e1a")
const C_NEBULA := Color(0.10, 0.12, 0.22, 0.55)
const C_PLAYER := Color("4cc9f0")
const C_PLAYER_DARK := Color("1f6f8b")
const C_COCKPIT := Color("f8f9fa")
const C_FLAME := Color("ffd166")
const C_ENEMY := Color("ef476f")
const C_ENEMY_DARK := Color("7209b7")
const C_ENEMY_ALT := Color("ff70a6")
const C_ENEMY_BULLET := Color("ffd166")
const C_ENEMY_BULLET_DARK := Color("b5179e")
const C_PICKUP_P := Color("ffd166")
const C_PICKUP_B := Color("4cc9f0")
const C_PICKUP_STAR := Color("06d6a0")
const C_WHITE := Color("ffffff")

var audio: Node = null

var score_board = Score.new()
var lives := 3
var bombs := 2
var weapon_level := 1
var invuln := 0.0
var focus := false
## 输入抽象（spec 009）：键盘与触屏都写这两个字段，world 不再直接读键盘
var input_vector := Vector2.ZERO
var touch_active := false
var touch_target := Vector2.ZERO
var time := 0.0
var running := false

var player_pos := Vector2(W * 0.5, H - 160.0)
var player_vel := Vector2.ZERO

var enemies: Array = []
var player_bullets: Array = []
var enemy_bullets: Array = []
var pickups: Array = []
var particles: Array = []
var stars: Array = []

var wave := 1
var wave_timer := 0.0
var spawn_queue: Array = []
var intermission := 0.0
var wave_damaged := false
var boss = null
var boss_warning := 0.0
var shake := 0.0
var flash := 0.0
var fire_timer := 0.0

var _stars_built := false


func _ready() -> void:
	z_index = -10
	_build_stars()
	queue_redraw()


func start() -> void:
	reset()
	running = true
	_start_wave()


func reset() -> void:
	score_board = Score.new()
	lives = 3
	bombs = 2
	weapon_level = 1
	invuln = 0.0
	focus = false
	time = 0.0
	player_pos = Vector2(W * 0.5, H - 160.0)
	player_vel = Vector2.ZERO
	enemies.clear()
	player_bullets.clear()
	enemy_bullets.clear()
	pickups.clear()
	particles.clear()
	wave = 1
	wave_timer = 0.0
	spawn_queue.clear()
	intermission = 0.0
	wave_damaged = false
	boss = null
	boss_warning = 0.0
	shake = 0.0
	flash = 0.0
	fire_timer = 0.0
	running = false
	_build_stars()
	queue_redraw()


func stop() -> void:
	running = false


## 隐藏输入序列（spec 010）：火力拉满 + 炸弹 99 + 至少 5 秒无敌
func apply_boost() -> void:
	weapon_level = Weapon.MAX_LEVEL
	bombs = 99
	invuln = maxf(invuln, 5.0)


func use_bomb() -> void:
	if not running or bombs <= 0:
		return
	bombs -= 1
	enemy_bullets.clear()
	for e in enemies:
		if e["hp"] > 0:
			e["hp"] = -1
			_burst(e["pos"], _enemy_color(e["kind"]), 6)
	if boss != null:
		boss["hp"] -= boss["max_hp"] * 0.08
	invuln = maxf(invuln, 2.0)
	shake = maxf(shake, 10.0)
	flash = 1.0
	if audio:
		audio.play("bomb")
	queue_redraw()


func _process(delta: float) -> void:
	if not running:
		_update_stars(delta)
		position = Vector2.ZERO
		queue_redraw()
		return

	time += delta
	_update_player(delta)
	_update_fire(delta)
	_update_waves(delta)
	_update_enemies(delta)
	_update_bullets(delta)
	_update_pickups(delta)
	_update_particles(delta)
	_update_stars(delta)
	_check_collisions()
	_update_effects(delta)
	queue_redraw()


func _update_player(delta: float) -> void:
	var max_speed := 420.0 * (0.4 if focus else 1.0)

	if touch_active:
		# 触屏：朝手指累积的目标点平滑跟随（1:1 相对拖动）
		var t := 1.0 - exp(-delta / 0.06)
		player_pos = player_pos.lerp(touch_target, t)
		player_vel = Vector2.ZERO
	else:
		var dir := input_vector
		if dir.length() > 1.0:
			dir = dir.normalized()
		if dir != Vector2.ZERO:
			player_vel += dir * 1800.0 * delta
			player_vel = player_vel.limit_length(max_speed)
		else:
			player_vel = player_vel.move_toward(Vector2.ZERO, 2400.0 * delta)
		player_pos += player_vel * delta

	player_pos.x = clampf(player_pos.x, EDGE_X, W - EDGE_X)
	player_pos.y = clampf(player_pos.y, EDGE_TOP, EDGE_BOTTOM)

	if invuln > 0.0:
		invuln = maxf(0.0, invuln - delta)


func _update_fire(delta: float) -> void:
	fire_timer -= delta
	if fire_timer > 0.0:
		return
	var config := Weapon.config(weapon_level)
	fire_timer = 1.0 / float(config["rate"])
	var center: int = config["center"]
	var damage: float = config["damage"]

	for i in center:
		if player_bullets.size() >= MAX_PLAYER_BULLETS:
			break
		var offset := (float(i) - float(center - 1) * 0.5) * 8.0
		player_bullets.append({
			"pos": player_pos + Vector2(offset, -16.0),
			"vel": Vector2(0.0, -Weapon.BULLET_SPEED),
			"r": 3.0,
			"dmg": damage,
		})

	if config["wing"]:
		for side in [-1.0, 1.0]:
			var direction := Vector2(sin(Weapon.WING_ANGLE * side), -cos(Weapon.WING_ANGLE * side))
			player_bullets.append({
				"pos": player_pos + Vector2(10.0 * side, 0.0),
				"vel": direction * Weapon.BULLET_SPEED,
				"r": 3.0,
				"dmg": Weapon.WING_DAMAGE,
			})

	if audio:
		audio.play("shoot")


func _update_waves(delta: float) -> void:
	if boss != null:
		_update_boss(delta)
		return

	if intermission > 0.0:
		intermission -= delta
		if intermission <= 0.0:
			_start_wave()
		return

	wave_timer += delta
	while not spawn_queue.is_empty() and float(spawn_queue[0]["t"]) <= wave_timer:
		var entry: Dictionary = spawn_queue.pop_front()
		_spawn_enemy(entry["kind"], float(entry["x"]))

	if spawn_queue.is_empty() and enemies.is_empty():
		_complete_wave()


func _start_wave() -> void:
	wave_timer = 0.0
	wave_damaged = false
	if Difficulty.is_boss_wave(wave):
		_spawn_boss()
		boss_warning = 2.0
		if audio:
			audio.play("boss_warning")
	else:
		_build_wave()


func _build_wave() -> void:
	var count := Difficulty.enemy_count(wave)
	var duration := clampf(6.0 + float(wave) * 0.5, 6.0, 18.0)
	var kinds := ["diver"]
	if wave >= 2:
		kinds.append("strafer")
	if wave >= 3:
		kinds.append("zigzag")
	if wave >= 5:
		kinds.append("turret")
	if wave >= 7:
		kinds.append("tank")

	spawn_queue.clear()
	for i in count:
		var t := duration * float(i) / float(count)
		var kind: String = kinds[randi() % kinds.size()]
		spawn_queue.append({"t": t, "kind": kind, "x": randf_range(60.0, W - 60.0)})


func _complete_wave() -> void:
	score_board.add_wave_bonus(wave, not wave_damaged)
	wave += 1
	intermission = 1.5


func _spawn_enemy(kind: String, x: float) -> void:
	var hp := 1.0
	var speed := 180.0
	var radius := 8.0
	var interval := 0.0
	var score_kind := kind

	match kind:
		"diver":
			hp = 1.0
			speed = 180.0
			radius = 8.0
		"strafer":
			hp = 2.0
			speed = 150.0
			radius = 10.0
		"zigzag":
			hp = 3.0
			speed = 120.0
			radius = 10.0
		"turret":
			hp = 4.0
			speed = 60.0
			radius = 12.0
			interval = 1.2
		"tank":
			hp = 8.0
			speed = 80.0
			radius = 16.0
			interval = 2.0

	var stats := {
		"hp": hp * Difficulty.hp_mult(wave),
		"speed": speed * Difficulty.speed_mult(wave),
		"radius": radius,
		"kind": kind,
		"score_kind": score_kind,
		"pos": Vector2(x, -30.0),
		"base_x": x,
		"t": randf() * TAU,
		"fire_timer": 1.0 + randf(),
		"fire_interval": interval,
		"side": -1.0 if x > W * 0.5 else 1.0,
	}

	match kind:
		"strafer":
			stats["vel"] = Vector2(stats["speed"] * stats["side"], stats["speed"] * 0.3)
		"turret":
			stats["vel"] = Vector2(0.0, stats["speed"])
		"tank":
			stats["vel"] = Vector2(0.0, stats["speed"] * 0.6)
		"zigzag":
			stats["vel"] = Vector2(0.0, stats["speed"])
		_:
			stats["vel"] = Vector2(0.0, stats["speed"])

	enemies.append(stats)


func _update_enemies(delta: float) -> void:
	var survivors: Array = []
	for e in enemies:
		if e["hp"] <= 0:
			continue

		var pos: Vector2 = e["pos"]
		var kind: String = e["kind"]
		var speed: float = e["speed"]

		match kind:
			"zigzag":
				e["t"] += delta * 3.0
				pos.y += speed * delta
				pos.x = e["base_x"] + sin(e["t"]) * 70.0
			"turret":
				if pos.y < 170.0:
					pos += e["vel"] * delta
				else:
					_enemy_fire(e, delta)
			"tank":
				pos += e["vel"] * delta
				_enemy_fire(e, delta)
			_:
				pos += e["vel"] * delta

		e["pos"] = pos

		if pos.y > H + 50.0 or pos.x < -70.0 or pos.x > W + 70.0:
			continue

		survivors.append(e)

	enemies = survivors


func _enemy_fire(e: Dictionary, delta: float) -> void:
	e["fire_timer"] -= delta
	if e["fire_timer"] > 0.0:
		return
	e["fire_timer"] = e["fire_interval"]

	var bullet_speed := 170.0 * Difficulty.bullet_mult(wave)
	var aim: Vector2 = (player_pos - e["pos"]).normalized()
	if e["kind"] == "tank":
		for offset in [-0.25, 0.0, 0.25]:
			_spawn_enemy_bullet(e["pos"], aim.rotated(offset) * bullet_speed)
	else:
		_spawn_enemy_bullet(e["pos"], aim * bullet_speed)


func _spawn_enemy_bullet(pos: Vector2, vel: Vector2) -> void:
	if enemy_bullets.size() >= MAX_ENEMY_BULLETS:
		return
	enemy_bullets.append({"pos": pos, "vel": vel, "r": 4.0})


func _update_bullets(delta: float) -> void:
	var kept: Array = []
	for b in player_bullets:
		b["pos"] += b["vel"] * delta
		if b["pos"].y > -20.0 and b["pos"].y < H + 20.0:
			kept.append(b)
	player_bullets = kept

	kept = []
	for b in enemy_bullets:
		b["pos"] += b["vel"] * delta
		if b["pos"].y > -30.0 and b["pos"].y < H + 30.0 and b["pos"].x > -30.0 and b["pos"].x < W + 30.0:
			kept.append(b)
	enemy_bullets = kept


func _update_pickups(delta: float) -> void:
	var i := pickups.size() - 1
	while i >= 0:
		var p: Dictionary = pickups[i]
		p["pos"].y += 110.0 * delta
		if p["pos"].distance_to(player_pos) < 26.0:
			_collect(p)
			pickups.remove_at(i)
		elif p["pos"].y > H + 30.0:
			pickups.remove_at(i)
		i -= 1


func _collect(p: Dictionary) -> void:
	match p["kind"]:
		"P":
			if weapon_level < Weapon.MAX_LEVEL:
				weapon_level += 1
			else:
				score_board.add_flat(200)
		"B":
			bombs = mini(3, bombs + 1)
		"star":
			score_board.add_flat(200)

	if audio:
		audio.play("pickup")
	_burst(p["pos"], C_PICKUP_P, 4)


func _update_particles(delta: float) -> void:
	var kept: Array = []
	for p in particles:
		p["pos"] += p["vel"] * delta
		p["vel"] *= 0.96
		p["life"] -= delta
		if p["life"] > 0.0:
			kept.append(p)
	particles = kept


func _update_stars(delta: float) -> void:
	for layer in stars:
		for star in layer:
			star["y"] += star["speed"] * delta
			if star["y"] > H:
				star["y"] = -4.0
				star["x"] = randf_range(0.0, W)


func _update_effects(delta: float) -> void:
	shake = maxf(0.0, shake - delta * 30.0)
	flash = maxf(0.0, flash - delta * 2.5)
	boss_warning = maxf(0.0, boss_warning - delta)
	var offset := Vector2(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0)) * shake
	position = offset


func _check_collisions() -> void:
	var i := player_bullets.size() - 1
	while i >= 0:
		var bullet: Dictionary = player_bullets[i]
		var consumed := false

		for e in enemies:
			if e["hp"] <= 0:
				continue
			if bullet["pos"].distance_to(e["pos"]) < bullet["r"] + e["radius"]:
				e["hp"] -= bullet["dmg"]
				_burst(bullet["pos"], _enemy_color(e["kind"]), 2, 90.0)
				if e["hp"] <= 0.0:
					_kill_enemy(e)
				consumed = true
				break

		if not consumed and boss != null and boss["hp"] > 0.0:
			var boss_offset: Vector2 = bullet["pos"] - boss["pos"]
			if BossPatterns.hits(boss_offset, bullet["r"]):
				boss["hp"] -= bullet["dmg"]
				_burst(bullet["pos"], C_WHITE, 2, 90.0)
				consumed = true

		if consumed:
			player_bullets.remove_at(i)
		i -= 1

	if invuln > 0.0:
		return

	var j := enemy_bullets.size() - 1
	while j >= 0:
		if enemy_bullets[j]["pos"].distance_to(player_pos) < enemy_bullets[j]["r"] + PLAYER_RADIUS:
			enemy_bullets.remove_at(j)
			_hit_player()
			return
		j -= 1

	for e in enemies:
		if e["hp"] > 0.0 and e["pos"].distance_to(player_pos) < e["radius"] + PLAYER_RADIUS + 2.0:
			_hit_player()
			return


func _kill_enemy(e: Dictionary) -> void:
	e["hp"] = -1.0
	score_board.register_kill(e["score_kind"], time)
	_burst(e["pos"], _enemy_color(e["kind"]), 10)
	if audio:
		audio.play("explosion")
	_maybe_drop(e["pos"], e["kind"])


func _maybe_drop(pos: Vector2, kind: String) -> void:
	var roll := randf()
	var bonus := 1.0 if kind == "tank" else (0.6 if kind == "turret" else 0.0)
	if roll < 0.08 + bonus * 0.06:
		pickups.append({"kind": "P", "pos": pos})
	elif roll < 0.11 + bonus * 0.06:
		pickups.append({"kind": "B", "pos": pos})
	elif roll < 0.16 + bonus * 0.06:
		pickups.append({"kind": "star", "pos": pos})


func _hit_player() -> void:
	if invuln > 0.0 or not running:
		return
	lives -= 1
	invuln = 1.5
	wave_damaged = true
	score_board.register_hit()
	shake = 6.0
	flash = 0.7
	if audio:
		audio.play("player_hit")
	_burst(player_pos, C_PLAYER, 8)
	if lives <= 0:
		lives = 0
		running = false
		game_over.emit()


func _spawn_boss() -> void:
	var max_hp := Difficulty.boss_hp(wave)
	boss = {
		"pos": Vector2(W * 0.5, -70.0),
		"hp": max_hp,
		"max_hp": max_hp,
		"phase": 1,
		"timer": 1.2,
		"entering": true,
		"angle": 0.0,
	}


func _update_boss(delta: float) -> void:
	if boss == null:
		return

	var pos: Vector2 = boss["pos"]
	if boss["entering"]:
		pos.y += 120.0 * delta
		if pos.y >= 150.0:
			pos.y = 150.0
			boss["entering"] = false
		boss["pos"] = pos
		return

	var ratio: float = float(boss["hp"]) / float(boss["max_hp"])
	boss["phase"] = clampi(3 - int(ceil(ratio * 3.0)) + 1, 1, 3)

	pos.x = W * 0.5 + sin(time * 0.7) * 120.0
	boss["pos"] = pos

	boss["timer"] -= delta
	if boss["timer"] > 0.0:
		return

	var phase: int = boss["phase"]
	var bullet_speed := 190.0 * Difficulty.bullet_mult(wave)
	boss["angle"] += 0.35

	if phase == 1:
		for angle in BossPatterns.downward_fan(5, 0.28):
			_spawn_enemy_bullet(pos, Vector2(cos(angle), sin(angle)) * bullet_speed)
		boss["timer"] = 1.0
	elif phase == 2:
		for angle in BossPatterns.rotating_angles(float(boss["angle"]), 8):
			_spawn_enemy_bullet(pos, Vector2(cos(angle), sin(angle)) * bullet_speed)
		boss["timer"] = 0.8
	else:
		var aim: Vector2 = (player_pos - pos).normalized()
		for offset in [-0.2, 0.0, 0.2]:
			_spawn_enemy_bullet(pos, aim.rotated(offset) * bullet_speed)
		for angle in BossPatterns.downward_fan(5, 0.3):
			_spawn_enemy_bullet(pos, Vector2(cos(angle), sin(angle)) * bullet_speed * 0.8)
		boss["timer"] = 0.7

	if boss["hp"] <= 0.0:
		_defeat_boss()


func _defeat_boss() -> void:
	score_board.register_kill("boss", time)
	_burst(boss["pos"], C_ENEMY, 24, 260.0)
	shake = 12.0
	flash = 1.0
	if audio:
		audio.play("explosion")
	for i in 2:
		pickups.append({"kind": "P", "pos": boss["pos"] + Vector2(-20.0 + 40.0 * i, 0.0)})
	pickups.append({"kind": "B", "pos": boss["pos"] + Vector2(0.0, 20.0)})
	boss = null
	_complete_wave()


func _burst(pos: Vector2, color: Color, count: int, speed := 180.0) -> void:
	for i in count:
		if particles.size() >= MAX_PARTICLES:
			return
		var direction := Vector2(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0)).normalized()
		particles.append({
			"pos": pos,
			"vel": direction * randf_range(speed * 0.3, speed),
			"life": randf_range(0.2, 0.5),
			"max_life": 0.5,
			"color": color,
			"size": 2.0 if randf() > 0.4 else 3.0,
		})


func _build_stars() -> void:
	stars = [[], [], []]
	var counts := [70, 42, 24]
	var speeds := [24.0, 48.0, 90.0]
	var colors := [Color(0.45, 0.5, 0.62), Color(0.72, 0.78, 0.88), C_WHITE]
	for layer in 3:
		for i in counts[layer]:
			stars[layer].append({
				"x": randf_range(0.0, W),
				"y": randf_range(0.0, H),
				"speed": speeds[layer] * randf_range(0.8, 1.2),
				"size": 1.0 if layer < 2 else 2.0,
				"color": colors[layer],
			})
	_stars_built = true


func _enemy_color(kind: String) -> Color:
	match kind:
		"tank":
			return C_ENEMY_DARK
		"turret":
			return C_ENEMY_ALT
		_:
			return C_ENEMY


func _draw() -> void:
	draw_rect(Rect2(0, 0, W, H), C_BG)
	for i in 24:
		var alpha := 0.015 + 0.02 * (0.5 + 0.5 * sin(float(i) * 0.7))
		draw_rect(Rect2(0.0, float(i) * (H / 24.0), W, H / 24.0 + 1.0), Color(0.10, 0.12, 0.24, alpha))

	for layer in stars:
		for star in layer:
			draw_rect(Rect2(star["x"], star["y"], star["size"], star["size"]), star["color"])

	for p in pickups:
		_draw_pickup(p)

	for e in enemies:
		if e["hp"] > 0.0:
			_draw_enemy(e)

	if boss != null:
		_draw_boss()

	for b in player_bullets:
		draw_rect(Rect2(b["pos"].x - 1.5, b["pos"].y - 6.0, 3.0, 12.0), C_PLAYER)
		draw_rect(Rect2(b["pos"].x - 0.5, b["pos"].y - 6.0, 1.0, 5.0), C_WHITE)

	for b in enemy_bullets:
		draw_rect(Rect2(b["pos"].x - 3.0, b["pos"].y - 3.0, 6.0, 6.0), C_ENEMY_BULLET_DARK)
		draw_rect(Rect2(b["pos"].x - 2.0, b["pos"].y - 2.0, 4.0, 4.0), C_ENEMY_BULLET)

	if invuln <= 0.0 or int(Time.get_ticks_msec() / 80) % 2 == 0:
		_draw_player()

	for p in particles:
		var alpha: float = clampf(p["life"] / p["max_life"], 0.0, 1.0)
		var color: Color = p["color"]
		color.a = alpha
		draw_rect(Rect2(p["pos"].x, p["pos"].y, p["size"], p["size"]), color)

	if focus:
		draw_rect(Rect2(player_pos.x - 1.0, player_pos.y - 1.0, 2.0, 2.0), C_WHITE)


func _draw_player() -> void:
	var tilt := clampf(player_vel.x * 0.0006, -0.18, 0.18)
	draw_set_transform(player_pos, tilt)
	draw_rect(Rect2(-8.0, -3.0, 5.0, 8.0), C_PLAYER_DARK)
	draw_rect(Rect2(3.0, -3.0, 5.0, 8.0), C_PLAYER_DARK)
	draw_rect(Rect2(-3.0, -9.0, 6.0, 12.0), C_PLAYER)
	draw_rect(Rect2(-2.0, -7.0, 4.0, 5.0), C_COCKPIT)
	draw_rect(Rect2(-2.0, 5.0, 4.0, 4.0), C_FLAME)
	draw_set_transform(Vector2.ZERO, 0.0)


func _draw_enemy(e: Dictionary) -> void:
	var pos: Vector2 = e["pos"].floor()
	var color := _enemy_color(e["kind"])
	var dark := C_ENEMY_DARK

	match e["kind"]:
		"diver":
			draw_rect(Rect2(pos.x - 2.0, pos.y - 9.0, 4.0, 18.0), dark)
			draw_rect(Rect2(pos.x - 5.0, pos.y - 4.0, 10.0, 8.0), dark)
			draw_rect(Rect2(pos.x - 1.0, pos.y - 7.0, 2.0, 14.0), color)
			draw_rect(Rect2(pos.x - 4.0, pos.y - 3.0, 8.0, 6.0), color)
			draw_rect(Rect2(pos.x - 2.0, pos.y - 6.0, 4.0, 3.0), C_WHITE)
		"strafer":
			draw_rect(Rect2(pos.x - 7.0, pos.y - 3.0, 14.0, 6.0), dark)
			draw_rect(Rect2(pos.x - 6.0, pos.y - 2.0, 12.0, 4.0), color)
			draw_rect(Rect2(pos.x - 2.0, pos.y - 6.0, 4.0, 12.0), color)
			draw_rect(Rect2(pos.x + 4.0, pos.y - 1.0, 2.0, 2.0), C_WHITE)
		"zigzag":
			draw_rect(Rect2(pos.x - 2.0, pos.y - 6.0, 4.0, 12.0), color)
			draw_rect(Rect2(pos.x - 6.0, pos.y - 2.0, 12.0, 4.0), color)
			draw_rect(Rect2(pos.x - 1.0, pos.y - 1.0, 2.0, 2.0), C_WHITE)
		"turret":
			draw_rect(Rect2(pos.x - 6.0, pos.y - 4.0, 12.0, 8.0), color)
			draw_rect(Rect2(pos.x - 2.0, pos.y - 8.0, 4.0, 6.0), dark)
			draw_rect(Rect2(pos.x - 1.0, pos.y - 2.0, 2.0, 2.0), C_WHITE)
		"tank":
			draw_rect(Rect2(pos.x - 10.0, pos.y - 6.0, 20.0, 12.0), color)
			draw_rect(Rect2(pos.x - 8.0, pos.y - 9.0, 4.0, 4.0), dark)
			draw_rect(Rect2(pos.x + 4.0, pos.y - 9.0, 4.0, 4.0), dark)
			draw_rect(Rect2(pos.x - 3.0, pos.y - 3.0, 6.0, 6.0), C_WHITE)
		_:
			draw_rect(Rect2(pos.x - 4.0, pos.y - 4.0, 8.0, 8.0), color)


func _draw_boss() -> void:
	var pos: Vector2 = boss["pos"].floor()
	var phase: int = boss["phase"]
	var core := C_ENEMY_BULLET if phase == 1 else (C_ENEMY_ALT if phase == 2 else C_WHITE)

	draw_rect(Rect2(pos.x - 40.0, pos.y - 14.0, 80.0, 26.0), C_ENEMY_DARK)
	draw_rect(Rect2(pos.x - 30.0, pos.y - 20.0, 60.0, 10.0), C_ENEMY)
	draw_rect(Rect2(pos.x - 46.0, pos.y - 8.0, 10.0, 14.0), C_ENEMY)
	draw_rect(Rect2(pos.x + 36.0, pos.y - 8.0, 10.0, 14.0), C_ENEMY)
	draw_rect(Rect2(pos.x - 12.0, pos.y - 10.0, 24.0, 18.0), C_ENEMY)
	draw_rect(Rect2(pos.x - 8.0, pos.y - 6.0, 16.0, 12.0), core)
	draw_rect(Rect2(pos.x - 2.0, pos.y - 2.0, 4.0, 4.0), C_WHITE)
	draw_rect(Rect2(pos.x - 24.0, pos.y + 10.0, 48.0, 4.0), C_ENEMY_DARK)


func _draw_pickup(p: Dictionary) -> void:
	var pos: Vector2 = p["pos"].floor()
	var color := C_PICKUP_P
	if p["kind"] == "B":
		color = C_PICKUP_B
	elif p["kind"] == "star":
		color = C_PICKUP_STAR
	draw_rect(Rect2(pos.x - 5.0, pos.y - 5.0, 10.0, 10.0), color)
	draw_rect(Rect2(pos.x - 3.0, pos.y - 3.0, 6.0, 6.0), C_BG)
	draw_rect(Rect2(pos.x - 1.0, pos.y - 1.0, 2.0, 2.0), color)
