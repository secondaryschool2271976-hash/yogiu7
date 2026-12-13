extends Node
## Render de una carta concreta del editor con la estrella de favoritos puesta, para mirar donde
## cae sobre el arte. Guarda PNG y JPEG.
##   xvfb-run -a godot --path game res://tests/favorites_card_shot.tscn -- \
##       --data=/tmp/pdata --card=1079 --out=/downloads/fav_star --game=yugi --mobile-controls=true

var ed: Node = null
var out_prefix := "/downloads/fav_star"
var game_id := "yugi"
var card_id := 1079


func _arg(name: String, fallback := "") -> String:
	var prefix := "--%s=" % name
	for a in OS.get_cmdline_user_args():
		if a.begins_with(prefix):
			return a.substr(prefix.length())
	return fallback


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _find_editor(node: Node) -> Node:
	if node.has_method("_hit_at") and node.has_method("_card_center") and node.get("_fav_star") != null:
		return node
	for c in node.get_children():
		var found := _find_editor(c)
		if found != null:
			return found
	return null


func _ready() -> void:
	game_id = _arg("game", "yugi")
	out_prefix = _arg("out", out_prefix)
	card_id = int(_arg("card", "1079"))
	Assets.set_language("a")
	Assets.lang = "a"
	DisplayServer.window_set_size(Vector2i(800, 600))
	get_tree().root.size = Vector2i(800, 600)
	_run.call_deferred()


func _run() -> void:
	await _frames(6)
	if get_tree().current_scene == self:
		get_tree().current_scene = null
	SaveData.data[SaveData.FAVORITES_KEY] = {}
	SaveData.save()
	Game.open_deck_editor(game_id)
	for i in 240:
		await get_tree().process_frame
		ed = _find_editor(get_tree().root)
		if ed != null:
			break
	if ed == null:
		printerr("!! FAV_CARD_SHOT deck editor never appeared")
		get_tree().quit(1)
		return
	await get_tree().create_timer(0.8).timeout
	var card: Dictionary = CardDB.by_id(card_id)
	if card.is_empty():
		printerr("!! FAV_CARD_SHOT no card %d" % card_id)
		get_tree().quit(1)
		return
	ed.call("_show_detail", card)
	SaveData.set_favorite(SaveData.FAVORITE_CARD, game_id, card_id, true)
	await _frames(60)
	var motion := InputEventMouseMotion.new()
	motion.position = Vector2(430, 588)
	motion.global_position = motion.position
	get_viewport().push_input(motion, true)
	ed.set("_mouse", Vector2(430, 588))
	await _frames(14)
	print("FAV_CARD_SHOT card=%d name=%s star_rect=%s star_visible=%s on=%s" % [
		card_id, str(CardDB.text(card, "names")), str(ed.call("_fav_star_rect")),
		str(ed.get("_fav_star").visible), str(ed.get("_fav_star").on)])
	await RenderingServer.frame_post_draw
	var img: Image = get_viewport().get_texture().get_image()
	var png := "%s_%d.png" % [out_prefix, card_id]
	img.save_png(png)
	var jpg := "%s_%d.jpg" % [out_prefix, card_id]
	img.save_jpg(jpg, 0.92)
	print("FAV_CARD_SHOT saved %s and %s %s" % [png, jpg, str(img.get_size())])
	SaveData.data[SaveData.FAVORITES_KEY] = {}
	SaveData.save()
	get_tree().quit()
