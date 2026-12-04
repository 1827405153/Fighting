extends RefCounted
class_name Leaderboard
## 21 点的排行榜：对外保持 {peak, final, ts} 的语义，
## 内部复用仓库共享的 LeaderboardDB（原子写 + .bak + 损坏回退）。
##
## 字段映射（因为共享模块的字段是为弹幕游戏设计的）：
##   score -> peak   （排序键，峰值）
##   combo -> final  （结束时筹码）
##   wave  -> 固定 1
##   date  -> ts
##
## 这样既满足 AGENTS.md「带排行榜的游戏必须复用 shared/leaderboard_db.gd」，
## 又不用改共享模块（改了会影响 thunder-fighter）。

const LeaderboardDB := preload("res://scripts/shared/leaderboard_db.gd")

const DEFAULT_PATH := "user://blackjack_leaderboard.json"
const MAX_ENTRIES := 16
const SHOW_ENTRIES := 8
const PLAYER_NAME := "YOU"

var entries: Array = []
var path: String = DEFAULT_PATH
var last_error: String = ""
var _db


func _init(p_path: String = DEFAULT_PATH) -> void:
	path = p_path
	_db = LeaderboardDB.new("blackjack", MAX_ENTRIES, path)


# ============================================================
#  读写（委托给共享模块）
# ============================================================

func load_entries() -> void:
	entries = []
	if not _db.load_saved():
		return
	for e in _db.entries:
		entries.append({
			"peak": int(e.get("score", 0)),
			"final": int(e.get("combo", 0)),
			"ts": int(e.get("date", 0)),
		})
	_sort()


func save() -> bool:
	_db.entries = []
	for e in entries:
		_db.entries.append({
			"name": PLAYER_NAME,
			"score": int(e["peak"]),
			"wave": 1,
			"combo": int(e["final"]),
			"date": int(e["ts"]),
		})
	var ok: bool = _db.save()
	if not ok:
		last_error = "save_failed"
	return ok


func clear() -> void:
	entries = []
	_db.clear()
	for suffix in ["", ".bak", ".tmp"]:
		var abs_path := ProjectSettings.globalize_path(path + suffix)
		if FileAccess.file_exists(path + suffix):
			DirAccess.remove_absolute(abs_path)


# ============================================================
#  记录
# ============================================================

func add(peak: int, final: int) -> Dictionary:
	var entry := {
		"peak": maxi(peak, final),
		"final": final,
		"ts": int(Time.get_unix_time_from_system()),
	}
	entries.append(entry)
	_sort()
	if entries.size() > MAX_ENTRIES:
		entries = entries.slice(0, MAX_ENTRIES)
	save()
	return entry


func index_of(entry: Dictionary) -> int:
	var shown := top(SHOW_ENTRIES)
	for i in shown.size():
		if shown[i]["ts"] == entry["ts"] and shown[i]["peak"] == entry["peak"] \
				and shown[i]["final"] == entry["final"]:
			return i
	return -1


func top(n: int = SHOW_ENTRIES) -> Array:
	_sort()
	return entries.slice(0, mini(n, entries.size()))


func _sort() -> void:
	entries.sort_custom(func(a, b):
		if int(a["peak"]) != int(b["peak"]):
			return int(a["peak"]) > int(b["peak"])
		return int(a["ts"]) > int(b["ts"])
	)


## 会话内峰值：把当前筹码与已知峰值比较
static func next_peak(current_peak: int, chips: int) -> int:
	return maxi(current_peak, chips)
