extends RefCounted
## 本地排行榜：Top-10、名字 2–20 字符、JSON 存档、损坏回退。纯逻辑，可单测。

const MAX_ENTRIES := 10
const NAME_MIN := 2
const NAME_MAX := 20
const SAVE_PATH := "user://leaderboard.json"

var entries: Array = []


static func _clean(raw: String) -> String:
	var text := raw.strip_edges().to_upper()
	var out := ""
	for i in text.length():
		var ch := text[i]
		if _is_allowed(ch):
			out += ch
	return out


static func sanitize_name(raw: String) -> String:
	var out := _clean(raw)
	if out.length() > NAME_MAX:
		out = out.substr(0, NAME_MAX)
	return out


static func _is_allowed(ch: String) -> bool:
	if ch == " " or ch == "-" or ch == "_":
		return true
	var code := ch.unicode_at(0)
	return (code >= 65 and code <= 90) or (code >= 48 and code <= 57)


static func is_valid_name(raw: String) -> bool:
	var out := _clean(raw)
	return out.length() >= NAME_MIN and out.length() <= NAME_MAX


func clear() -> void:
	entries = []


func add(name: String, points: int, wave: int, max_combo: int, stamp: int) -> int:
	var entry := {
		"name": sanitize_name(name),
		"score": maxi(0, points),
		"wave": maxi(1, wave),
		"combo": maxi(0, max_combo),
		"date": stamp,
	}
	entries.append(entry)
	_sort()
	if entries.size() > MAX_ENTRIES:
		entries.resize(MAX_ENTRIES)
	for i in entries.size():
		if is_same(entries[i], entry):
			return i + 1
	return -1


func _sort() -> void:
	entries.sort_custom(func(a, b):
		if a["score"] == b["score"]:
			return a["date"] < b["date"]
		return a["score"] > b["score"])


func to_text() -> String:
	return JSON.stringify({"version": 1, "entries": entries})


func load_from_text(text: String) -> bool:
	entries = []
	var parsed = JSON.parse_string(text)
	if typeof(parsed) != TYPE_DICTIONARY:
		return false

	var raw_list = parsed.get("entries", [])
	if typeof(raw_list) != TYPE_ARRAY:
		return false

	for item in raw_list:
		if typeof(item) != TYPE_DICTIONARY:
			continue
		var name := sanitize_name(str(item.get("name", "")))
		if name.length() < NAME_MIN:
			continue
		entries.append({
			"name": name,
			"score": int(item.get("score", 0)),
			"wave": int(item.get("wave", 1)),
			"combo": int(item.get("combo", 0)),
			"date": int(item.get("date", 0)),
		})

	_sort()
	if entries.size() > MAX_ENTRIES:
		entries.resize(MAX_ENTRIES)
	return true


func save() -> bool:
	var file := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if file == null:
		return false
	file.store_string(to_text())
	file.close()
	return true


func load_saved() -> bool:
	if not FileAccess.file_exists(SAVE_PATH):
		entries = []
		return true
	var file := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if file == null:
		entries = []
		return false
	var text := file.get_as_text()
	file.close()
	return load_from_text(text)
