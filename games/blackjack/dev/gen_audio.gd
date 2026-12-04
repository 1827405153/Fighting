extends SceneTree
## 生成音效样音（T-16 人工验收点）。
## 跑法：godot --headless --path . --script res://dev/gen_audio.gd
## 产物：res://samples/{deal,flip,chip_bet}.wav
##
## 只生成需要审阅的 3 个；其余 5 个在 T-18 一并接入。

const OUT_DIR := "res://samples"

var _samples := ["deal", "flip", "chip_bet"]


func _initialize() -> void:
	var abs_dir := ProjectSettings.globalize_path(OUT_DIR)
	DirAccess.make_dir_recursive_absolute(abs_dir)

	var defs := AudioDefs.all_defs()
	var ok := 0
	for name in _samples:
		if not defs.has(name):
			print("[audio] missing def: ", name)
			continue
		var stream: AudioStreamWAV = defs[name].call()
		var path := "%s/%s.wav" % [OUT_DIR, name]
		var err := stream.save_to_wav(path)
		var dur := float(stream.data.size() / 2) / float(stream.mix_rate)
		print("[audio] %-10s %6.3fs  %6d bytes  save=%s" %
				[name, dur, stream.data.size(), err == OK])
		if err == OK:
			ok += 1
	print("[audio] saved %d/%d" % [ok, _samples.size()])
	quit(0 if ok == _samples.size() else 1)
