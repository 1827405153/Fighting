extends RefCounted
class_name AudioDefs
## 八类事件音效配方（design.md §8.2）。
## 全部运行时合成，零音频文件。

const C5 := 523.25
const E5 := 659.25
const G5 := 783.99
const C6 := 1046.50
const E6 := 1318.51


## 发牌：噪声 → 3.5kHz 低通，短促
static func deal() -> AudioStreamWAV:
	var r := Synth.rng(1001)
	var body := Synth.noise_burst(0.070, 3500.0, 0.34, r)
	var edge := Synth.click(2100.0, 0.010, 0.14)
	return Synth.to_stream(Synth.soft_clip(Synth.mix(body, edge)))


## 翻牌：噪声 + 1.2kHz 瞬态
static func flip() -> AudioStreamWAV:
	var r := Synth.rng(1002)
	var body := Synth.noise_burst(0.090, 5200.0, 0.30, r)
	var snap := Synth.click(1200.0, 0.014, 0.22)
	return Synth.to_stream(Synth.soft_clip(Synth.mix(body, snap)))


## 下注：两次陶瓷碰击，间隔 30ms
static func chip_bet() -> AudioStreamWAV:
	var a := Synth.click(1800.0, 0.045, 0.30)
	var b := Synth.click(2600.0, 0.050, 0.24)
	return Synth.to_stream(Synth.soft_clip(Synth.delayed(a, b, 0.030)))


## 赔付：8~12 次随机间隔的陶瓷声
static func chip_payout() -> AudioStreamWAV:
	var r := Synth.rng(1004)
	var total := Synth.click(2400.0, 0.030, 0.0)  # 空载体，占位
	var acc := total
	var t := 0.0
	var count := r.randi_range(8, 12)
	for i in count:
		var f := r.randf_range(1900.0, 3200.0)
		var c := Synth.click(f, 0.035, r.randf_range(0.16, 0.26))
		acc = Synth.delayed(acc, c, t)
		t += r.randf_range(0.020, 0.045)
	return Synth.to_stream(Synth.soft_clip(acc))


## 赢：C5-E5-G5-C6 上行三和弦
static func win() -> AudioStreamWAV:
	var s := Synth.arpeggio([C5, E5, G5, C6], 0.070, 0.220, 0.26, "tri")
	var air := Synth.noise_burst(0.360, 6000.0, 0.05, Synth.rng(1005))
	return Synth.to_stream(Synth.soft_clip(Synth.mix(s, air)))


## 黑杰克：更快更高的琶音 + shimmer
static func blackjack() -> AudioStreamWAV:
	var s := Synth.arpeggio([C5, E5, G5, C6, E6], 0.055, 0.240, 0.28, "tri")
	var shimmer := Synth.noise_burst(0.520, 9000.0, 0.07, Synth.rng(1006), 0.060)
	return Synth.to_stream(Synth.soft_clip(Synth.mix(s, shimmer)))


## 输：110→70Hz 滑音 + 闷响
static func lose() -> AudioStreamWAV:
	var slide := Synth.glide(110.0, 70.0, 0.350, 0.30)
	var thud := Synth.noise_burst(0.120, 700.0, 0.22, Synth.rng(1007), 0.004)
	return Synth.to_stream(Synth.soft_clip(Synth.mix(slide, thud)))


## 爆牌：小二度失谐下行
static func bust() -> AudioStreamWAV:
	var a := Synth.glide(233.0, 117.0, 0.420, 0.22, "square")
	var b := Synth.glide(220.0, 110.0, 0.420, 0.18, "square")
	return Synth.to_stream(Synth.soft_clip(Synth.mix(a, b)))


## 八类事件名 → 生成函数（AC-11 要求全覆盖）
static func all_defs() -> Dictionary:
	return {
		"deal": deal,
		"flip": flip,
		"chip_bet": chip_bet,
		"chip_payout": chip_payout,
		"win": win,
		"blackjack": blackjack,
		"lose": lose,
		"bust": bust,
	}
