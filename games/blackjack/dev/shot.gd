extends Node2D
## 截图工具：把关键界面渲染成 PNG，用于验收与回归对比。
## 跑法：godot --path . --scene res://dev/shot.tscn

const OUT := "res://samples/"

var table: Node2D


func _ready() -> void:
	table = load("res://main.tscn").instantiate()
	add_child(table)

	await _frames(3)
	await _save("table_title.png")

	table.phase = "claim"
	table.queue_redraw()
	await _frames(2)
	await _save("table_claim.png")

	table._claim_bankroll()
	await _sleep(0.8)
	await _save("table_betting.png")

	# 科乐美秘技瞬间
	table._grant_cheat()
	await _sleep(0.35)
	await _save("table_konami.png")
	await _sleep(2.4)

	await table._deal(50)
	await _sleep(2.2)
	await _save("table_playing.png")

	if table.phase == "player":
		await table._do("stand")
		await _sleep(2.2)
		await _save("table_settled.png")

	table._end_session()
	await _sleep(0.5)
	await _save("table_leaderboard.png")

	print("[shot] done")
	get_tree().quit()


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _sleep(t: float) -> void:
	await get_tree().create_timer(t).timeout


func _save(name: String) -> void:
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	var err := img.save_png(OUT + name)
	print("[shot] %s save=%s" % [name, err == OK])
