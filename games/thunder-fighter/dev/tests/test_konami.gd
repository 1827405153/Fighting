extends RefCounted
## konami.gd 单元测试：序列匹配与容错（spec 010 AC-1）。

const Assert := preload("res://dev/tests/assert.gd")
const KonamiLib := preload("res://scripts/core/konami.gd")

const SEQ := [
	KEY_UP, KEY_UP, KEY_DOWN, KEY_DOWN,
	KEY_LEFT, KEY_RIGHT, KEY_LEFT, KEY_RIGHT,
	KEY_B, KEY_A,
]


func setup(_tree: SceneTree) -> void:
	pass


func test_full_sequence() -> void:
	var k = KonamiLib.new()
	var fired := false
	for code in SEQ:
		fired = k.feed(code)
	Assert.truthy(fired, "完整序列触发")
	Assert.eq(k.progress(), 0, "触发后缓冲清空")


func test_extra_leading_key() -> void:
	var k = KonamiLib.new()
	var fired := false
	for code in [KEY_UP] + SEQ:      # 多按一次 ↑
		fired = k.feed(code)
	Assert.truthy(fired, "多按一次 ↑ 仍可触发")


func test_wrong_key_breaks() -> void:
	var k = KonamiLib.new()
	var fired := false
	# 前 4 步后插入一个错误键
	for code in [KEY_UP, KEY_UP, KEY_DOWN, KEY_DOWN, KEY_X]:
		fired = k.feed(code)
	Assert.falsy(fired, "错误键不触发")
	# 重新完整输入仍可触发
	for code in SEQ:
		fired = k.feed(code)
	Assert.truthy(fired, "出错后重新输入可触发")


func test_partial_sequence() -> void:
	var k = KonamiLib.new()
	var fired := false
	for code in SEQ.slice(0, 5):
		fired = k.feed(code)
	Assert.falsy(fired, "半截序列不触发")
	Assert.eq(k.progress(), 5, "进度停在 5")


func test_prefix_survives_extra_step() -> void:
	var k = KonamiLib.new()
	for code in [KEY_UP, KEY_UP, KEY_UP]:
		k.feed(code)
	# ↑↑↑ 应保留最后两步作为前缀（进度 2），而不是清零
	Assert.eq(k.progress(), 2, "多余 ↑ 后保留 ↑↑ 前缀")
