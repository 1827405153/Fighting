extends RefCounted
class_name Synth
## 运行时 PCM 合成基元（44100Hz / 16-bit / 单声道）。
## 零音频文件（AC-9）：所有声音都由这些函数生成后写入 AudioStreamWAV。

const RATE := 44100


static func rng(seed_value: int) -> RandomNumberGenerator:
	var r := RandomNumberGenerator.new()
	r.seed = seed_value
	return r


## 噪声爆发 + 一阶低通。纸牌摩擦、翻牌、闷响的基底。
static func noise_burst(duration: float, cutoff: float, gain: float,
		r: RandomNumberGenerator, attack: float = 0.002) -> PackedFloat32Array:
	var n := int(RATE * duration)
	var out := PackedFloat32Array()
	out.resize(n)
	var a := 1.0 - exp(-TAU * cutoff / float(RATE))
	var y := 0.0
	for i in n:
		var x := r.randf_range(-1.0, 1.0)
		y += a * (x - y)
		var t := float(i) / float(RATE)
		var env := minf(1.0, t / attack) * exp(-t * (4.5 / duration))
		out[i] = y * env * gain
	return out


## 单个衰减正弦：click、陶瓷、音调。
static func tone(freq: float, duration: float, gain: float,
		wave: String = "sine", attack: float = 0.002) -> PackedFloat32Array:
	var n := int(RATE * duration)
	var out := PackedFloat32Array()
	out.resize(n)
	for i in n:
		var t := float(i) / float(RATE)
		var ph := TAU * freq * t
		var s := 0.0
		match wave:
			"sine":
				s = sin(ph)
			"tri":
				s = 2.0 / PI * asin(sin(ph))
			"square":
				s = 1.0 if sin(ph) >= 0.0 else -1.0
			_:
				s = sin(ph)
		var env := minf(1.0, t / attack) * exp(-t * (4.0 / duration))
		out[i] = s * env * gain
	return out


## 极短瞬态（陶瓷、纸牌边缘）
static func click(freq: float, duration: float, gain: float) -> PackedFloat32Array:
	return tone(freq, duration, gain, "sine", 0.0005)


## 频率滑音（输/爆牌的下坠）
static func glide(f0: float, f1: float, duration: float, gain: float,
		wave: String = "sine") -> PackedFloat32Array:
	var n := int(RATE * duration)
	var out := PackedFloat32Array()
	out.resize(n)
	var phase := 0.0
	for i in n:
		var t := float(i) / float(RATE)
		var k := t / duration
		var f := lerpf(f0, f1, k * k)
		phase += TAU * f / float(RATE)
		var s := 0.0
		match wave:
			"tri":
				s = 2.0 / PI * asin(sin(phase))
			"square":
				s = 1.0 if sin(phase) >= 0.0 else -1.0
			_:
				s = sin(phase)
		var env := minf(1.0, t / 0.003) * exp(-t * (3.0 / duration))
		out[i] = s * env * gain
	return out


## 琶音：按顺序叠加若干音，每音间隔 step 秒
static func arpeggio(freqs: Array, step: float, note_duration: float,
		gain: float, wave: String = "tri") -> PackedFloat32Array:
	var total := step * float(freqs.size()) + note_duration
	var n := int(RATE * total)
	var out := PackedFloat32Array()
	out.resize(n)
	for k in freqs.size():
		var start := int(RATE * step * float(k))
		var note := tone(float(freqs[k]), note_duration, gain, wave)
		for i in note.size():
			var idx := start + i
			if idx >= n:
				break
			out[idx] += note[i]
	return out


static func mix(a: PackedFloat32Array, b: PackedFloat32Array) -> PackedFloat32Array:
	var n := maxi(a.size(), b.size())
	var out := PackedFloat32Array()
	out.resize(n)
	for i in n:
		var va := a[i] if i < a.size() else 0.0
		var vb := b[i] if i < b.size() else 0.0
		out[i] = va + vb
	return out


static func delayed(a: PackedFloat32Array, b: PackedFloat32Array,
		delay_sec: float) -> PackedFloat32Array:
	var pad := int(RATE * delay_sec)
	var n := maxi(a.size(), b.size() + pad)
	var out := PackedFloat32Array()
	out.resize(n)
	for i in a.size():
		out[i] += a[i]
	for i in b.size():
		var idx := i + pad
		if idx < n:
			out[idx] += b[i]
	return out


## 软限幅，防止叠加后削波失真
static func soft_clip(samples: PackedFloat32Array, ceiling: float = 0.92) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	out.resize(samples.size())
	for i in samples.size():
		out[i] = tanh(samples[i] / ceiling) * ceiling
	return out


static func to_stream(samples: PackedFloat32Array) -> AudioStreamWAV:
	var data := PackedByteArray()
	data.resize(samples.size() * 2)
	for i in samples.size():
		var v := clampf(samples[i], -1.0, 1.0)
		data.encode_s16(i * 2, int(round(v * 32767.0)))
	var st := AudioStreamWAV.new()
	st.format = AudioStreamWAV.FORMAT_16_BITS
	st.mix_rate = RATE
	st.stereo = false
	st.data = data
	return st
