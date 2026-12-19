extends Node
## Dev tool: the collection's two new answers, photographed on the real screen.
##   1. the search reads effect text - "blue" shows cards whose NAME has no "blue" in it;
##   2. the related pill - press a card, press «مرتبطة», the grid becomes the cards that name it.
## Run:
##   xvfb-run -a godot --path game res://tests/card_list_related_shot.tscn -- \
##     --data=/tmp/packdata/data --out=/tmp/shots --size=800x600 --lang=a
## Every shot prints the ids and names it is showing, so the picture has a number behind it.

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
	# The cards the shots are about have to be OWNED, or the grid paints their backs and the photo
	# proves nothing. Seeded by English name so the ids are read from the pool and never typed here.
	for nm in ["Blue-Eyes White Dragon", "Blue-Eyes Ultimate Dragon", "Neo Blue-Eyes Ultimate Dragon",
			"Paladin of White Dragon", "Dark Magician", "Dark Magician Girl", "Red-Eyes Black Dragon",
			"Polymerization", "Mystical Elf", "Kamionwizard"]:
		var card: Dictionary = _by_name(nm)
		if card.is_empty():
			print("SHOT missing card: %s" % nm)
			continue
		SaveData.add_card(int(card.get("internal_id", 0)), 1)
	if get_tree().current_scene == self:
		get_tree().current_scene = null
	DisplayServer.window_set_size(_size)
	get_tree().root.size = _size
	Game.open_card_list(_game)
	var list: Node = null
	for i in 240:
		await get_tree().process_frame
		for n in get_tree().root.get_children():
			if n != self and n.has_method("_rebuild") and n.has_method("_set_page"):
				list = n
				break
		if list != null:
			break
	if list == null:
		printerr("!! SHOT card list never appeared")
		get_tree().quit(1)
		return
	await get_tree().create_timer(0.8).timeout

	# --- control: the ordinary list -------------------------------------------------------------
	await _settle(list)
	print("SHOT plain cells=%d pill=[%s] related_pill=[%s]" % [list.get("_cards").size(),
		list.get("_search_btn").text, list.get("_related_btn").text])
	await _shot("1_plain")

	# --- the search reads effect text -----------------------------------------------------------
	list.set("_search_query", CardDB.normalize_search_text("blue"))
	list.call("_rebuild")
	list.call("_set_page", 0, false)
	await _settle(list)
	var hits: Array = list.get("_cards")
	var no_blue: Array[String] = []
	var with_blue: Array[String] = []
	for card: Dictionary in hits:
		var nm := str((card.get("names", {}) as Dictionary).get("eng", ""))
		if nm.to_lower().contains("blue"):
			with_blue.append(nm)
		else:
			no_blue.append(nm)
	print("SHOT search blue: cells=%d named=%s text_only=%s" % [hits.size(), str(with_blue.slice(0, 6)), str(no_blue.slice(0, 8))])
	await _shot("2_search_blue")

	list.set("_search_query", CardDB.normalize_search_text("1000"))
	list.call("_rebuild")
	list.call("_set_page", 0, false)
	await _settle(list)
	print("SHOT search 1000: cells=%d first=%s" % [list.get("_cards").size(), _names_of(list.get("_cards"), 6)])
	await _shot("3_search_1000")

	# --- the related pill -----------------------------------------------------------------------
	list.set("_search_query", "")
	var blue: Dictionary = _by_name("Blue-Eyes White Dragon")
	list.set("_detail_card", int(blue.get("index", 0)))
	list.call("_update_detail")
	await _settle(list)
	print("SHOT anchor shown=%s related_pill=[%s] visible=%s" % [
		CardDB.text(blue, "names"), list.get("_related_btn").text, str(list.get("_related_btn").visible)])
	await _shot("4_anchor")

	print("SHOT before toggle detail_card=%s anchor=%s shown=%s" % [str(list.get("_detail_card")), str(list.get("_related_anchor")), str(list.get("_shown_card"))])
	list.call("_toggle_related_view")
	print("SHOT after toggle anchor=%s ids=%d detail_card=%s cards=%d" % [str(list.get("_related_anchor")), (list.get("_related_ids") as Dictionary).size(), str(list.get("_detail_card")), list.get("_cards").size()])
	await _settle(list)
	print("SHOT related cells=%d names=%s pill=[%s] search_pill=[%s]" % [list.get("_cards").size(),
		_names_of(list.get("_cards"), 8), list.get("_related_btn").text, list.get("_search_btn").text])
	await _shot("5_related")

	# Pressing it again has to put the whole list back, not an empty one.
	list.call("_toggle_related_view")
	await _settle(list)
	print("SHOT after toggle-off cells=%d pill=[%s]" % [list.get("_cards").size(), list.get("_related_btn").text])
	await _shot("6_off")
	get_tree().quit()


func _by_name(nm: String) -> Dictionary:
	for card: Dictionary in CardDB.cards:
		if str((card.get("names", {}) as Dictionary).get("eng", "")) == nm:
			return card
	return {}


func _names_of(cards: Array, n: int) -> Array[String]:
	var out: Array[String] = []
	for i in mini(n, cards.size()):
		out.append(str((cards[i].get("names", {}) as Dictionary).get("eng", "")))
	return out


## Wait until every card face on the page is decoded: a photo taken before that shows card backs,
## which is "not loaded yet" and would be read as a broken grid.
func _settle(list: Node) -> void:
	var ura: Texture2D = Assets.texture("common/mini/card_ura.png")
	for i in 300:
		await get_tree().process_frame
		var pending := 0
		for card: Dictionary in list.get("_cards"):
			var t := CardDB.card_texture(int(card.get("internal_id", 0)), true, true)
			if t == null or t == ura:
				pending += 1
		if pending == 0:
			break
	await get_tree().create_timer(0.4).timeout


## The patch bootstrap puts its own modal over the screen (this rig runs a desktop build against a
## feed that asks for an Android base). It is not what these shots are about, so it goes away.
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
