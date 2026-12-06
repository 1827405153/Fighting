extends RefCounted
class_name InputSequence
## 隐藏按键序列匹配器：↑ ↑ ↓ ↓ ← → ← → B A。
## 纯逻辑，不依赖引擎节点，便于单测（AC-1）。
##
## 容错策略：
## - 缓冲区按「序列前缀」比对，任何一步失配就清空
## - 若失配的那个键正好是首键（↑），则以它作为新的第一步
##   → 手滑多按一次 ↑ 仍然能触发

const SEQUENCE := [
	KEY_UP, KEY_UP, KEY_DOWN, KEY_DOWN,
	KEY_LEFT, KEY_RIGHT, KEY_LEFT, KEY_RIGHT,
	KEY_B, KEY_A,
]

var _buffer: Array = []


func reset() -> void:
	_buffer.clear()


## 当前已匹配到第几步（0 表示没有进行中的序列）
func progress() -> int:
	return _buffer.size()


## 喂一个键；返回 true 表示序列刚刚完成
func feed(code: int) -> bool:
	_buffer.append(code)
	while _buffer.size() > SEQUENCE.size():
		_buffer.pop_front()

	# 取「最长且仍是序列前缀」的后缀：多按一次 ↑ 之类的手滑不会打断
	var n := mini(_buffer.size(), SEQUENCE.size())
	while n > 0:
		var offset := _buffer.size() - n
		var ok := true
		for i in n:
			if _buffer[offset + i] != SEQUENCE[i]:
				ok = false
				break
		if ok:
			if n == SEQUENCE.size():
				_buffer.clear()
				return true
			_buffer = _buffer.slice(offset)
			return false
		n -= 1

	_buffer.clear()
	return false
