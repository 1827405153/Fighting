extends RefCounted
## 轻量本地排行榜数据库 / Lightweight local leaderboard DB
##
## 设计目标：零依赖、单文件、可跨游戏复用。
## - 文件格式：JSON { version, game, entries }
## - 原子写入：先写 .tmp，再替换正式文件，旧档自动备份为 .bak
## - 损坏回退：主档坏读 .bak，备份也坏则回退空榜
##
## 用法：
##   var db = LeaderboardDB.new("thunder-fighter")
##   db.load_saved()
##   db.add("ACE", 1234, 7, 12, Time.get_unix_time_from_system())
##   db.save()

const VERSION := 1
const NAME_MIN := 2
const NAME_MAX := 20
const DEFAULT_MAX_ENTRIES := 10

var game_id: String = "game"
var path: String = ""
var max_entries: int = DEFAULT_MAX_ENTRIES
var entries: Array = []


func _init(p_game_id: String, p_max_entries := DEFAULT_MAX_ENTRIES, p_path := "") -> void:
	game_id = p_game_id
	max_entries = maxi(1, p_max_entries)
	path = p_path if p_path != "" else default_path(p_game_id)


static func default_path(p_game_id: String) -> String:
	return "user://%s_leaderboard.json" % p_game_id


# ── 名字规则 ──────────────────────────────────────────────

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


# ── 读写 ──────────────────────────────────────────────────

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
	if entries.size() > max_entries:
		entries.resize(max_entries)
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
	return JSON.stringify({
		"version": VERSION,
		"game": game_id,
		"entries": entries,
	})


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
	if entries.size() > max_entries:
		entries.resize(max_entries)
	return true


## 原子保存：tmp → 替换正式档，旧档留作 .bak。
func save() -> bool:
	var tmp_path := path + ".tmp"
	var file := FileAccess.open(tmp_path, FileAccess.WRITE)
	if file == null:
		return false
	file.store_string(to_text())
	file.close()

	var abs_tmp := ProjectSettings.globalize_path(tmp_path)
	var abs_path := ProjectSettings.globalize_path(path)
	var abs_bak := ProjectSettings.globalize_path(path + ".bak")

	if FileAccess.file_exists(path):
		if FileAccess.file_exists(path + ".bak"):
			DirAccess.remove_absolute(abs_bak)
		DirAccess.copy_absolute(abs_path, abs_bak)
		DirAccess.remove_absolute(abs_path)

	return DirAccess.rename_absolute(abs_tmp, abs_path) == OK


## 读取：主档优先，损坏则回退备份，再不行回退空榜。
func load_saved() -> bool:
	if FileAccess.file_exists(path) and _read_file(path):
		return true
	if FileAccess.file_exists(path + ".bak") and _read_file(path + ".bak"):
		return true
	entries = []
	return false


func _read_file(file_path: String) -> bool:
	var file := FileAccess.open(file_path, FileAccess.READ)
	if file == null:
		return false
	var text := file.get_as_text()
	file.close()
	return load_from_text(text)
