extends Node2D
## 主控：生成掉落物、判定吃/撞、计分、扣命、结束与重开。

const ITEM_SCRIPT := preload("res://scripts/item.gd")

const START_LIVES := 3
const STAR_SCORE := 10
const CATCH_RADIUS := 36.0
const BASE_INTERVAL := 0.85
const MIN_INTERVAL := 0.32
const BASE_FALL := 170.0
const MAX_FALL := 520.0

const BG_COLOR := Color(0.043137, 0.054902, 0.109804)

@onready var player: Node2D = $Player
@onready var score_label: Label = $HUD/ScoreLabel
@onready var center_label: Label = $HUD/CenterLabel
@onready var hint_label: Label = $HUD/HintLabel
@onready var background: ColorRect = $Background

var score: int = 0
var lives: int = START_LIVES
var running: bool = true
var elapsed: float = 0.0
var spawn_timer: float = 0.0
var spawn_interval: float = BASE_INTERVAL
var fall_speed: float = BASE_FALL
var flash: float = 0.0


func _ready() -> void:
	randomize()
	_update_hud()


func _process(delta: float) -> void:
	if not running:
		if Input.is_action_just_pressed("ui_accept") or Input.is_key_pressed(KEY_R):
			get_tree().reload_current_scene()
		return

	elapsed += delta
	spawn_interval = maxf(MIN_INTERVAL, BASE_INTERVAL - elapsed * 0.006)
	fall_speed = minf(MAX_FALL, BASE_FALL + elapsed * 5.0)

	spawn_timer -= delta
	if spawn_timer <= 0.0:
		spawn_timer = spawn_interval
		_spawn_item()

	_check_catches()
	_update_flash(delta)


func _spawn_item() -> void:
	var item = ITEM_SCRIPT.new()
	var bomb_chance: float = 0.28 + minf(0.22, elapsed * 0.002)
	var kind := "bomb" if randf() < bomb_chance else "star"

	var margin := 48.0
	var width: float = get_viewport_rect().size.x
	item.position = Vector2(randf_range(margin, maxf(margin, width - margin)), -40.0)
	add_child(item)
	item.setup(kind, fall_speed)


func _check_catches() -> void:
	var p: Vector2 = player.position
	for child in get_children():
		if not child.has_method("is_catchable"):
			continue
		if not child.is_catchable():
			continue
		var d: float = p.distance_to(child.position)
		if d > CATCH_RADIUS:
			continue

		var kind: String = child.collect()
		if kind == "star":
			score += STAR_SCORE
		else:
			lives -= 1
			flash = 1.0
		_update_hud()

		if lives <= 0:
			_game_over()
			return


func _update_flash(delta: float) -> void:
	if flash <= 0.0:
		return
	flash = maxf(0.0, flash - delta * 2.5)
	background.color = BG_COLOR.lerp(Color(0.85, 0.15, 0.25), flash * 0.55)


func _update_hud() -> void:
	score_label.text = "SCORE %d   LIVES %d" % [score, maxi(lives, 0)]


func _game_over() -> void:
	running = false
	center_label.text = "GAME OVER\nSCORE %d\n\nSPACE or R to restart" % score
	hint_label.text = ""
