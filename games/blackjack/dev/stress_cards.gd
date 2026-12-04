extends Node2D
## 压力测试：极端长手牌 + 分牌，检查牌是否会压到文字/UI。
## 跑法：godot --path . --scene res://dev/stress_cards.tscn [--resolution WxH]

const OUT := "res://samples/"

var table: Node2D


func _ready() -> void:
	table = load("res://main.tscn").instantiate()
	add_child(table)
	await _frames(3)
	table._claim_bankroll()
	await _frames(2)

	# 构造一个"玩家 9 张、庄家 6 张"的极端局面
	var f := GameFlow.new(7, 5000)
	f.begin(50)
	while f.hands[0].card_count() < 9:
		f.hands[0].add({"rank": "5", "suit": "spade"})
	while f.dealer.card_count() < 6:
		f.dealer.add({"rank": "6", "suit": "heart"})
	f.state = "player"
	f.hands[0].stood = true

	table.flow = f
	table._clear_cards()
	table._sync_visuals(false)
	table.phase = "player"
	table.queue_redraw()
	await _sleep(0.5)
	await _save("stress_long_hand.png")

	# 再构造 4 手分牌
	var g := GameFlow.new(9, 5000)
	g.begin(50)
	var base = g.hands[0]
	g.hands = []
	for i in 4:
		var h := Hand.new(100)
		h.from_split = true
		for c in 3:
			h.add({"rank": "8", "suit": "club"})
		g.hands.append(h)
	while g.dealer.card_count() < 4:
		g.dealer.add({"rank": "7", "suit": "diamond"})
	g.state = "player"
	g.active = 0

	table.flow = g
	table._clear_cards()
	table._sync_visuals(false)
	table.phase = "player"
	table.queue_redraw()
	await _sleep(0.5)
	await _save("stress_split.png")

	print("[stress] done vp=", table.vp, " mobile=", table.mobile)
	get_tree().quit()


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _sleep(t: float) -> void:
	await get_tree().create_timer(t).timeout


func _save(name: String) -> void:
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	print("[stress] ", name, " save=", img.save_png(OUT + name) == OK)
