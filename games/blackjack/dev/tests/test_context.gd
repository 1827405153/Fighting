extends RefCounted
class_name TestContext
## 极简断言收集器。测试失败不中断，最后统一汇报。

var suite: String = ""
var passed: int = 0
var failed: int = 0
var failures: Array = []


func _init(p_suite: String = "") -> void:
	suite = p_suite


func eq(actual, expected, label: String) -> void:
	if _same(actual, expected):
		passed += 1
	else:
		_fail(label, expected, actual)


func ok(cond: bool, label: String) -> void:
	if cond:
		passed += 1
	else:
		_fail(label, "true", "false")


func between(value: float, lo: float, hi: float, label: String) -> void:
	if value >= lo and value <= hi:
		passed += 1
	else:
		_fail(label, "[%s, %s]" % [lo, hi], value)


func _fail(label: String, expected, actual) -> void:
	failed += 1
	failures.append("%s | %s | 期望 %s，实际 %s" % [suite, label, str(expected), str(actual)])


func _same(a, b) -> bool:
	if a is bool or b is bool:
		return a == b
	if (a is int or a is float) and (b is int or b is float):
		return is_equal_approx(float(a), float(b))
	return a == b
