extends Node
## Dev tool: the deck editor's two new answers, photographed on the real screen.
##   1. the search reads effect text, not only the name;
##   2. the related toggle - press a card in the bag, press «مرتبطة», the bag becomes the cards that
##      name it.
## Run:
##   xvfb-run -a godot --path game res://tests/deck_editor_related_shot.tscn -- \
##     --data=/tmp/packdata/data --out=/tmp/shots --size=800x600 --lang=a

var _out := "/tmp/shots"
var _size := Vector2i(800, 600)
var _game := "yugi"


func _arg(name: String, fallback := "") -> String:
	var prefix := "--%s=" % name
	for a in OS.get_cmdline_user_args():
		if a.begins_with(prefix):
			return a.substr(prefix.length())
	return fallback


func _ready() -> void:
	_out = _arg("out", _out)
	_game = _arg("game", _game)
	var size_arg := _arg("size", "")
	if size_arg != "":
		var parts := size_arg.split("x")
		_size = Vector2i(int(parts[0]), int(parts[1]))
	Assets.lang = _arg("lang", "a")
	for nm in ["Blue-Eyes White Dragon", "Blue-Eyes Ultimate Dragon", "Neo Blue-Eyes Ultimate Dragon",
			"Paladin of White Dragon", "Dark Magician", "Dark Magician Girl", "Polymerization"]:
		var card: Dictionary = _by_name(nm)
		if card.is_empty():
			print("SHOT missing card: %s" % nm)
			continue
		SaveData.add_card(int(card.get("internal_id", 0)), 1)
	if get_tree().current_scene == self:
		get_tree().current_scene = null
	DisplayServer.window_set_size(_size)
	get_tree().root.size = _size
	Game.open_deck_editor(_game)
	var ed: Node = null
	for i in 300:
		await get_tree().process_frame
		for n in get_tree().root.get_children():
			if n != self and n.has_method("_apply_view") and n.has_method("_show_detail"):
				ed = n
				break
		if ed != null:
			break
	if ed == null:
		printerr("!! SHOT deck editor never appeared")
		get_tree().quit(1)
		return
	await get_tree().create_timer(1.0).timeout
	var trunk_ids := {}
	for card: Dictionary in ed.get("_trunk"):
		trunk_ids[int(card.get("internal_id", 0))] = true
	print("SHOT trunk=%d has_blue=%s has_379=%s has_2620=%s has_2966=%s" % [trunk_ids.size(), str(trunk_ids.has(0)), str(trunk_ids.has(379)), str(trunk_ids.has(2620)), str(trunk_ids.has(2966))])
	print("SHOT plain view=%d pill=[%s] related=[%s] disabled=%s" % [ed.get("_view").size(),
		ed.get("_search_btn").text, ed.get("_related_btn").text, str(ed.get("_related_btn").disabled)])
	await _shot("7_deck_plain")

	# Search by effect text: every hit must carry "blue" somewhere the search reads.
	ed.set("_search_query", CardDB.normalize_search_text("blue"))
	ed.call("_refresh_filtered_view")
	await _settle(ed)
	var hits: Array = ed.get("_view")
	var no_blue: Array[String] = []
	for card: Dictionary in hits:
		var nm := str((card.get("names", {}) as Dictionary).get("eng", ""))
		if not nm.to_lower().contains("blue"):
			no_blue.append(nm)
	print("SHOT deck search blue: cells=%d text_only=%s" % [hits.size(), str(no_blue.slice(0, 8))])
	await _shot("8_deck_search_blue")

	# Related view on Blue-Eyes White Dragon.
	# _refresh_filtered_view puts the FIRST card of the bag in the panel, so the anchor is chosen
	# after it, the way a player chooses it: the panel shows the card, then the toggle is pressed.
	ed.set("_search_query", "")
	ed.call("_refresh_filtered_view")
	ed.call("_show_detail", _by_name("Blue-Eyes White Dragon"))
	await _settle(ed)
	print("SHOT deck anchor shown=%s related=[%s] disabled=%s" % [
		CardDB.text(ed.get("_detail_card"), "names"), ed.get("_related_btn").text,
		str(ed.get("_related_btn").disabled)])
	await _shot("9_deck_anchor")

	ed.call("_toggle_related_view")
	await _settle(ed)
	var names: Array[String] = []
	for card: Dictionary in ed.get("_view"):
		names.append(str((card.get("names", {}) as Dictionary).get("eng", "")))
	print("SHOT deck related cells=%d names=%s button=[%s] search_pill=[%s]" % [ed.get("_view").size(),
		str(names.slice(0, 8)), ed.get("_related_btn").text, ed.get("_search_btn").text])
	await _shot("10_deck_related")

	ed.call("_toggle_related_view")
	await _settle(ed)
	print("SHOT deck after toggle-off cells=%d button=[%s]" % [ed.get("_view").size(), ed.get("_related_btn").text])
	await _shot("11_deck_off")
	get_tree().quit()


func _by_name(nm: String) -> Dictionary:
	for card: Dictionary in CardDB.cards:
		if str((card.get("names", {}) as Dictionary).get("eng", "")) == nm:
			return card
	return {}


func _settle(ed: Node) -> void:
	var ura: Texture2D = Assets.texture("common/mini/card_ura.png")
	for i in 300:
		await get_tree().process_frame
		var pending := 0
		for card: Dictionary in ed.get("_view"):
			var t := CardDB.card_texture(int(card.get("internal_id", 0)), true, true)
			if t == null or t == ura:
				pending += 1
		if pending == 0:
			break
	await get_tree().create_timer(0.4).timeout


func _hide_update_dialog() -> void:
	for node in get_tree().root.find_children("*", "Control", true, false):
		var script: Script = node.get_script()
		if script != null and str(script.resource_path).ends_with("update_dialog.gd"):
			(node as Control).visible = false


func _shot(tag: String) -> void:
	_hide_update_dialog()
	await RenderingServer.frame_post_draw
	var img: Image = get_viewport().get_texture().get_image()
	var path := "%s_%dx%d_%s.png" % [_out, _size.x, _size.y, tag]
	img.save_png(path)
	print("SHOT saved %s %s" % [path, str(img.get_size())])
