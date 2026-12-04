extends Node
## 程序化音效：启动时合成 PCM 16-bit / 22050Hz，播放走固定播放器池。
## 零音频素材；同时发声 ≤ 8，同音 50ms 合并，可静音。

var RATE := 44100   # 启动时取设备混音率，避免重采样（22050 在 iOS Web 上无声）
const VOICES := 8
const SAME_SFX_WINDOW_MS := 50

const SFX_VOLUME := {
	"shoot": -14.0,
	"hit": -13.0,
	"explosion": -10.0,
	"player_hit": -8.0,
	"pickup": -11.0,
	"bomb": -6.0,
	"boss_warning": -12.0,
	"game_over": -10.0,
}

var muted := false
var sfx_bus := -1

var _streams: Dictionary = {}
var _players: Array[AudioStreamPlayer] = []
var _last_play: Dictionary = {}


func _ready() -> void:
	# 按设备实际混音率合成，避免 44.1k/48k 重采样带来的异常
	var mix := int(AudioServer.get_mix_rate())
	if mix >= 22050:
		RATE = mix
	_setup_bus()
	_build_streams()
	for i in VOICES:
		var player := AudioStreamPlayer.new()
		player.bus = "SFX"
		add_child(player)
		_players.append(player)


## 与 21 点相同：自建 SFX 总线并显式设置音量/取消静音，
## 这会触发 Web 端音频服务器的初始化。
func _setup_bus() -> void:
	sfx_bus = AudioServer.get_bus_index("SFX")
	if sfx_bus == -1:
		AudioServer.add_bus()
		sfx_bus = AudioServer.bus_count - 1
		AudioServer.set_bus_name(sfx_bus, "SFX")
	AudioServer.set_bus_volume_db(sfx_bus, linear_to_db(0.85))
	AudioServer.set_bus_mute(sfx_bus, false)


func play(sfx: String) -> void:
	if muted or not _streams.has(sfx):
		return
	var now := Time.get_ticks_msec()
	if _last_play.has(sfx) and now - int(_last_play[sfx]) < SAME_SFX_WINDOW_MS:
		return
	_last_play[sfx] = now

	var player := _free_player()
	if player == null:
		return
	player.stream = _streams[sfx]
	player.volume_db = float(SFX_VOLUME.get(sfx, -12.0))
	player.play()


func _free_player() -> AudioStreamPlayer:
	for player in _players:
		if not player.playing:
			return player
	return null


func _build_streams() -> void:
	_streams["shoot"] = _to_wav(_square(880.0, 660.0, 0.04, 0.30))
	_streams["hit"] = _to_wav(_noise(0.03, 0.35, 2.0))
	_streams["explosion"] = _to_wav(_noise(0.25, 0.55, 1.4))
	_streams["player_hit"] = _to_wav(_saw(440.0, 110.0, 0.30, 0.40))
	_streams["pickup"] = _to_wav(_arp([660.0, 880.0, 1320.0], 0.06, 0.28))
	_streams["bomb"] = _to_wav(_noise(0.60, 0.50, 0.8))
	_streams["boss_warning"] = _to_wav(_pulse(110.0, 0.30, 3, 0.35))
	_streams["game_over"] = _to_wav(_square(330.0, 110.0, 0.80, 0.32))


func _square(f0: float, f1: float, duration: float, amp: float) -> PackedFloat32Array:
	var count := int(RATE * duration)
	var out := PackedFloat32Array()
	out.resize(count)
	var phase := 0.0
	for i in count:
		var t := float(i) / float(count)
		var freq: float = lerpf(f0, f1, t)
		phase += freq / float(RATE)
		var sample := 1.0 if fmod(phase, 1.0) < 0.5 else -1.0
		out[i] = sample * amp * (1.0 - t)
	return out


func _saw(f0: float, f1: float, duration: float, amp: float) -> PackedFloat32Array:
	var count := int(RATE * duration)
	var out := PackedFloat32Array()
	out.resize(count)
	var phase := 0.0
	for i in count:
		var t := float(i) / float(count)
		phase += lerpf(f0, f1, t) / float(RATE)
		out[i] = (2.0 * fmod(phase, 1.0) - 1.0) * amp * (1.0 - t)
	return out


func _noise(duration: float, amp: float, decay: float) -> PackedFloat32Array:
	var count := int(RATE * duration)
	var out := PackedFloat32Array()
	out.resize(count)
	for i in count:
		var t := float(i) / float(count)
		out[i] = randf_range(-1.0, 1.0) * amp * pow(1.0 - t, decay)
	return out


func _arp(notes: Array, note_time: float, amp: float) -> PackedFloat32Array:
	var per := int(RATE * note_time)
	var out := PackedFloat32Array()
	out.resize(per * notes.size())
	for n in notes.size():
		var freq: float = notes[n]
		var phase := 0.0
		for i in per:
			var t := float(i) / float(per)
			phase += freq / float(RATE)
			var sample := 1.0 if fmod(phase, 1.0) < 0.5 else -1.0
			out[n * per + i] = sample * amp * (1.0 - t * 0.5)
	return out


func _pulse(freq: float, duration: float, count: int, amp: float) -> PackedFloat32Array:
	var per := int(RATE * duration)
	var out := PackedFloat32Array()
	out.resize(per * count)
	for n in count:
		var phase := 0.0
		for i in per:
			phase += freq / float(RATE)
			var on := fmod(phase, 1.0) < 0.5
			out[n * per + i] = (amp if on else 0.0) * (1.0 - float(i) / float(per))
	return out


func _to_wav(samples: PackedFloat32Array) -> AudioStreamWAV:
	var data := PackedByteArray()
	data.resize(samples.size() * 2)
	for i in samples.size():
		var value := int(clampf(samples[i], -1.0, 1.0) * 32767.0)
		data[i * 2] = value & 0xFF
		data[i * 2 + 1] = (value >> 8) & 0xFF

	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = RATE
	wav.stereo = false
	wav.data = data
	return wav
