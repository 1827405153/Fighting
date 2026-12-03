extends RefCounted
## 极简断言工具：把失败信息收集到静态数组，由 runner 在每条用例结束后读取并清空。
## 用法：在测试里直接调用 Assert.eq(...)，不需要 try/catch，也不依赖任何插件。

static var errors: Array[String] = []


static func fail(msg: String) -> void:
	errors.append(msg)


static func eq(actual, expected, msg := "") -> void:
	if actual != expected:
		errors.append("%s：期望 %s，实际 %s" % [msg, str(expected), str(actual)])


static func ne(actual, unexpected, msg := "") -> void:
	if actual == unexpected:
		errors.append("%s：不应等于 %s" % [msg, str(unexpected)])


static func truthy(value, msg := "") -> void:
	if not value:
		errors.append("%s：期望为真，实际为假" % msg)


static func falsy(value, msg := "") -> void:
	if value:
		errors.append("%s：期望为假，实际为真" % msg)


static func near(actual: float, expected: float, tolerance: float, msg := "") -> void:
	if absf(actual - expected) > tolerance:
		errors.append("%s：期望 %f ± %f，实际 %f" % [msg, expected, tolerance, actual])


static func between(actual: float, low: float, high: float, msg := "") -> void:
	if actual < low or actual > high:
		errors.append("%s：期望在 [%f, %f]，实际 %f" % [msg, low, high, actual])
