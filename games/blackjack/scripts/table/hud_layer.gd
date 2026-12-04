extends Node2D
## 文字层：HUD 与结算文字画在 CanvasLayer 里，层号高于卡牌节点。
## 这样无论牌怎么摆、多长、在什么分辨率下，文字都不可能被压住。
## 绘制所需的布局与状态全部从 table_view 读取（只读）。

var t: Node2D

const GOLD := Color("d4af37")
const GOLD_LIGHT := Color("f3e3a3")
const IVORY := Color("f7f3e8")


func _process(_delta: float) -> void:
	# 文字很轻（十几次 draw_string），每帧重绘换取"永远不被遮挡"
	queue_redraw()


func _draw() -> void:
	if t == null:
		return
	if t.portrait or t.phase == "title" or t.phase == "claim" or t.phase == "leaderboard":
		return
	_draw_hud()
	_draw_banner()


func _draw_hud() -> void:
	var fv := FontVariation.new()
	fv.base_font = t._font_ui_bold
	fv.spacing_glyph = 3

	draw_string(fv, Vector2(56, 70), "BANKROLL", HORIZONTAL_ALIGNMENT_LEFT, -1, t.f_label,
			Color(GOLD.r, GOLD.g, GOLD.b, 0.7))
	draw_string(t._font_display, Vector2(56, 102), t._thousands(int(round(t.display_chips))),
			HORIZONTAL_ALIGNMENT_LEFT, -1, t.f_hud, IVORY)
	draw_string(fv, Vector2(56, 126), "PEAK  %s" % t._thousands(t.session_peak),
			HORIZONTAL_ALIGNMENT_LEFT, -1, t.f_label - 1,
			Color(GOLD.r, GOLD.g, GOLD.b, 0.55))

	if t.flow.dealer != null and t.flow.dealer.card_count() > 0:
		draw_string(fv, Vector2(0, t.DEALER_Y + t.CARD_H / 2.0 + 20),
				"DEALER  %s" % t._dealer_score_text(),
				HORIZONTAL_ALIGNMENT_CENTER, t.vp.x, t.f_label,
				Color(GOLD_LIGHT.r, GOLD_LIGHT.g, GOLD_LIGHT.b, 0.55))

	if not t.flow.hands.is_empty():
		var h = t.flow.hands[t.flow.active] if t.flow.active < t.flow.hands.size() else t.flow.hands[0]
		var tag := "YOU" if t.flow.hands.size() == 1 else "HAND %d/%d" % [t.flow.active + 1, t.flow.hands.size()]
		draw_string(fv, Vector2(0, t.PLAYER_Y + t.CARD_H / 2.0 + 28),
				"%s  %d" % [tag, h.total()],
				HORIZONTAL_ALIGNMENT_CENTER, t.vp.x, t.f_label,
				Color(GOLD_LIGHT.r, GOLD_LIGHT.g, GOLD_LIGHT.b, 0.6))

	if t.phase == "betting" and not t.cheat_banner:
		draw_string(fv, Vector2(0, t.BET_Y + t.BET_RADIUS + 24), "BET %d" % t.bet,
				HORIZONTAL_ALIGNMENT_CENTER, t.vp.x, t.f_label + 1,
				Color(GOLD_LIGHT.r, GOLD_LIGHT.g, GOLD_LIGHT.b, 0.8))

	if t.sub_message != "" and t.message == "":
		draw_string(t._font_ui, Vector2(0, t.PLAYER_Y + t.CARD_H / 2.0 + 46), t.sub_message,
				HORIZONTAL_ALIGNMENT_CENTER, t.vp.x, t.f_label,
				Color(GOLD_LIGHT.r, GOLD_LIGHT.g, GOLD_LIGHT.b, 0.6))


func _draw_banner() -> void:
	if t.message == "":
		return
	var is_result: bool = t.phase == "settled"
	var size := (50 if is_result else 30) if not t.mobile else (56 if is_result else 34)
	var col := Color(GOLD_LIGHT.r, GOLD_LIGHT.g, GOLD_LIGHT.b, 1.0)
	if t.message == "DEALER WINS":
		col = Color(0.95, 0.55, 0.55, 1.0)

	var by: float = t.vp.y * 0.4
	var s: float = t.banner_scale
	draw_set_transform(Vector2(t.cx, by), 0.0, Vector2(s, s))
	draw_string(t._font_display, Vector2(-80, 0), t.message, HORIZONTAL_ALIGNMENT_CENTER,
			160, size, col)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	if is_result and t.sub_message != "":
		var positive: bool = String(t.sub_message).begins_with("+")
		var pcol := Color(0.55, 0.85, 0.62, 1.0) if positive else Color(0.9, 0.5, 0.5, 1.0)
		if t.sub_message == "0":
			pcol = Color(GOLD_LIGHT.r, GOLD_LIGHT.g, GOLD_LIGHT.b, 0.8)
		draw_string(t._font_display, Vector2(0, by + 56), t.sub_message,
				HORIZONTAL_ALIGNMENT_CENTER, t.vp.x, 26, pcol)
	elif t.sub_message != "":
		draw_string(t._font_ui, Vector2(0, by + 26), t.sub_message,
				HORIZONTAL_ALIGNMENT_CENTER, t.vp.x, t.f_hint + 3,
				Color(GOLD_LIGHT.r, GOLD_LIGHT.g, GOLD_LIGHT.b, 0.55))
