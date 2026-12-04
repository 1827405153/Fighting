extends RefCounted
class_name Leaderboard
## 本地排行榜：记录每次会话的峰值与最终金额。
## 存储 user://leaderboard.cfg（ConfigFile + 原子写），最多保留 16 条，展示前 8。

const DEFAULT_PATH := "user://leaderboard.cfg"
const MAX_ENTRIES := 16
const SHOW_ENTRIES := 8

var entries: Array = []
var path: String = DEFAULT_PATH
var last_error: String = ""


func _init(p_path: String = DEFAULT_PATH) -> void:
	path = p_path


# ============================================================
#  读写
# ============================================================

func load_entries() -> void:
	entries = []
	var cfg := ConfigFile.new()
	var err := cfg.load(path)
	if err != OK:
		return  # 没有存档 = 空榜，不是错误
	var raw = cfg.get_value("entries", "list", [])
	if typeof(raw) != TYPE_ARRAY:
		last_error = "corrupt"
		return
	for item in raw:
		if typeof(item) != TYPE_DICTIONARY:
			continue
		entries.append({
			"peak": int(item.get("peak", 0)),
			"final": int(item.get("final", 0)),
			"ts": int(item.get("ts", 0)),
		})
	_sort()


func save() -> bool:
	var cfg := ConfigFile.new()
	cfg.set_value("entries", "list", entries)
	var tmp_path := path + ".tmp"
	var err := cfg.save(tmp_path)
	if err != OK:
		last_error = "save_tmp_%d" % err
		return false
	var abs_tmp := ProjectSettings.globalize_path(tmp_path)
	var abs_dst := ProjectSettings.globalize_path(path)
	if DirAccess.rename_absolute(abs_tmp, abs_dst) != OK:
		last_error = "rename"
		return false
	return true


func clear() -> void:
	entries = []
	# 删除存档（测试用）
	var abs := ProjectSettings.globalize_path(path)
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(abs)


# ============================================================
#  记录
# ============================================================

## 写入一条会话记录；返回新条目（含 peak/final/ts）
func add(peak: int, final: int) -> Dictionary:
	var entry := {"peak": maxi(peak, final), "final": final, "ts": int(Time.get_unix_time_from_system())}
	entries.append(entry)
	_sort()
	if entries.size() > MAX_ENTRIES:
		entries = entries.slice(0, MAX_ENTRIES)
	save()
	return entry


## 该条记录在展示列表中的索引（找不到返回 -1）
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


# ============================================================
#  会话峰值跟踪
# ============================================================

## 会话内峰值：把当前筹码与已知峰值比较
static func next_peak(current_peak: int, chips: int) -> int:
	return maxi(current_peak, chips)
