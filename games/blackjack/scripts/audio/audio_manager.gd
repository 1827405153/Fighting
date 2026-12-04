extends Node
class_name AudioManager
## 音效管理：启动时合成 8 类音效，播放池、优先级 ducking、60ms 去重、静音持久化。
## 零音频文件（AC-9 / AC-11）。

const DEDUPE_MS := 60
const POOL_SIZE := 8
const CONFIG_PATH := "user://profile.cfg"

## 优先级：数字越大越优先
const PRIORITY := {
	"blackjack": 100, "win": 80, "bust": 60, "lose": 50,
	"chip_payout": 40, "chip_bet": 30, "flip": 20, "deal": 10,
}

var streams: Dictionary = {}
var muted: bool = false
var master_volume: float = 0.8
var sfx_volume: float = 0.9

var _players: Array = []
var _last_played: Dictionary = {}
var _bus_sfx: int = -1


func _ready() -> void:
	_build_streams()
	_setup_bus()
	for i in POOL_SIZE:
		var p := AudioStreamPlayer.new()
		p.bus = "SFX"
		add_child(p)
		_players.append(p)
	_load_settings()


## 一次性合成全部音效（约 200ms）
func _build_streams() -> void:
	var defs := AudioDefs.all_defs()
	for name in defs:
		streams[name] = defs[name].call()


func _setup_bus() -> void:
	_bus_sfx = AudioServer.get_bus_index("SFX")
	if _bus_sfx == -1:
		AudioServer.add_bus()
		_bus_sfx = AudioServer.bus_count - 1
		AudioServer.set_bus_name(_bus_sfx, "SFX")
	_apply_volume()


func _apply_volume() -> void:
	var gain := 0.0 if muted else master_volume * sfx_volume
	if _bus_sfx >= 0:
		AudioServer.set_bus_volume_db(_bus_sfx, linear_to_db(maxf(gain, 0.0001)))
		AudioServer.set_bus_mute(_bus_sfx, muted)


func play(name: String) -> bool:
	if muted or not streams.has(name):
		return false
	var now := Time.get_ticks_msec()
	if _last_played.has(name) and now - int(_last_played[name]) < DEDUPE_MS:
		return false
	_last_played[name] = now

	var player := _free_player()
	if player == null:
		return false
	player.stream = streams[name]
	player.volume_db = linear_to_db(maxf(sfx_volume * 0.9, 0.0001))
	player.play()

	# 低优先级音效遇到高优先级时压低
	if int(PRIORITY.get(name, 0)) < 50:
		for p in _players:
			if p.playing and int(PRIORITY.get(_name_of(p.stream), 0)) >= 50:
				player.volume_db -= 6.0
	return true


func _name_of(stream) -> String:
	for k in streams:
		if streams[k] == stream:
			return k
	return ""


func _free_player() -> AudioStreamPlayer:
	for p in _players:
		if not p.playing:
			return p
	return _players[0] if not _players.is_empty() else null


func set_muted(value: bool) -> void:
	muted = value
	_apply_volume()
	_save_settings()


func toggle_mute() -> void:
	set_muted(not muted)


func set_master_volume(v: float) -> void:
	master_volume = clampf(v, 0.0, 1.0)
	_apply_volume()
	_save_settings()


# ---- 设置持久化 ----

func _load_settings() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(CONFIG_PATH) != OK:
		return
	muted = bool(cfg.get_value("audio", "muted", false))
	master_volume = float(cfg.get_value("audio", "master", 0.8))
	sfx_volume = float(cfg.get_value("audio", "sfx", 0.9))
	_apply_volume()


func _save_settings() -> void:
	var cfg := ConfigFile.new()
	cfg.load(CONFIG_PATH)
	cfg.set_value("audio", "muted", muted)
	cfg.set_value("audio", "master", master_volume)
	cfg.set_value("audio", "sfx", sfx_volume)
	cfg.save(CONFIG_PATH)
