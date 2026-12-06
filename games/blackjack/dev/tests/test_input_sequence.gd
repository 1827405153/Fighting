extends RefCounted
## AC-1 序列识别与容错。

const FULL := [KEY_UP, KEY_UP, KEY_DOWN, KEY_DOWN, KEY_LEFT, KEY_RIGHT, KEY_LEFT, KEY_RIGHT, KEY_B, KEY_A]


func _feed_all(k: InputSequence, keys: Array) -> bool:
	var triggered := false
	for code in keys:
		triggered = k.feed(code)
	return triggered


func run(t: TestContext) -> void:
	# 完整序列
	var a := InputSequence.new()
	t.eq(_feed_all(a, FULL), true, "完整序列触发")
	t.eq(a.progress(), 0, "触发后缓冲清空")

	# 半途中断
	var b := InputSequence.new()
	t.eq(_feed_all(b, [KEY_UP, KEY_UP, KEY_DOWN, KEY_B]), false, "半途按 B 不触发")
	t.eq(b.progress(), 0, "失配后缓冲清空")

	# 手滑多按一次 ↑ 仍触发
	var c := InputSequence.new()
	t.eq(_feed_all(c, [KEY_UP, KEY_UP, KEY_UP, KEY_DOWN, KEY_DOWN,
			KEY_LEFT, KEY_RIGHT, KEY_LEFT, KEY_RIGHT, KEY_B, KEY_A]), true,
			"多按一次 ↑ 仍能触发")

	# 半截序列不能触发
	var d := InputSequence.new()
	t.eq(_feed_all(d, [KEY_UP, KEY_UP, KEY_DOWN, KEY_DOWN, KEY_LEFT,
			KEY_RIGHT, KEY_LEFT, KEY_RIGHT, KEY_B]), false, "差最后一个 A 不触发")
	t.eq(d.progress(), 9, "此时进度为 9")

	# 触发后可以再次完整输入（识别器本身无状态记忆，次数由上层控制）
	var e := InputSequence.new()
	_feed_all(e, FULL)
	t.eq(_feed_all(e, FULL), true, "识别器可重复触发（次数限制在上层）")

	# 完全无关的键不会误触
	var f := InputSequence.new()
	t.eq(_feed_all(f, [KEY_A, KEY_A, KEY_A, KEY_A, KEY_A, KEY_A, KEY_A, KEY_A, KEY_A, KEY_A]),
			false, "全按 A 不误触")
