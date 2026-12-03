extends SceneTree
## 打印 Godot 实际使用的各个数据目录，用来确认写入位置在哪个盘。

func _initialize() -> void:
	print("[dirs] user://        -> ", OS.get_user_data_dir())
	print("[dirs] data_dir       -> ", OS.get_data_dir())
	print("[dirs] config_dir     -> ", OS.get_config_dir())
	print("[dirs] cache_dir      -> ", OS.get_cache_dir())
	print("[dirs] executable     -> ", OS.get_executable_path())
	quit()
