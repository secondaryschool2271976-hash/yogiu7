extends Node
## Dev tool: fotografia la pantalla nueva de todas las cartas y el menu principal, para mirar los
## pixeles. La rejilla espera a que la textura que pide el producto (_mini -> card_texture con
## allow_defer) no sea el reverso, porque con allow_defer el reverso llega como textura valida.
##   godot --path game res://tests/card_list_all_shot.tscn -- --what=list_all --out=/tmp/x --size=800x600

var _out := "/tmp/allshot"
var _size := Vector2i(800, 600)
var _what := "list_all"

func _arg(name: String, fallback := "") -> String:
	var prefix := "--%s=" % name
	for a in OS.get_cmdline_user_args():
		if a.begins_with(prefix):
			return a.substr(prefix.length())
	return fallback

func _ready() -> void:
	_out = _arg("out", _out)
	_what = _arg("what", _what)
	var size_arg := _arg("size", "")
	if size_arg != "":
		var parts := size_arg.split("x")
		_size = Vector2i(int(parts[0]), int(parts[1]))
	Assets.lang = "a"
	if get_tree().current_scene == self:
		get_tree().current_scene = null
	DisplayServer.window_set_size(_size)
	get_tree().root.size = _size
	if _what == "title":
		Game.open_title("yugi")
		for i in 240:
			await get_tree().process_frame
		await get_tree().create_timer(0.8).timeout
		await _shot("title")
		get_tree().quit()
		return
	Game.open_card_list_all("yugi")
	var list: Node = null
	for i in 120:
		await get_tree().process_frame
		for n in get_tree().root.get_children():
			if n != self and n.has_method("_rebuild") and n.has_method("_set_page"):
				list = n
				break
		if list != null:
			break
	if list == null:
		printerr("!! ALL_SHOT list never appeared")
		get_tree().quit(1)
		return
	await get_tree().create_timer(0.6).timeout
	var ura: Texture2D = Assets.texture("common/mini/card_ura.png")
	for i in 240:
		await get_tree().process_frame
		var pending := 0
		for c2 in list.get("_cards"):
			var t2 := CardDB.card_texture(int(c2.get("internal_id", 0)), true, true)
			if t2 == null or t2 == ura:
				pending += 1
		if pending == 0:
			break
	await get_tree().create_timer(0.4).timeout
	var cards: Array = list.get("_cards")
	var owned := 0
	for c: Dictionary in cards:
		if SaveData.card_count(int(c.get("internal_id", 0))) > 0:
			owned += 1
	var flags := ""
	for i in mini(20, cards.size()):
		flags += ("1" if SaveData.card_count(int(cards[i].get("internal_id", 0))) > 0 else "0")
	print("ALL_SHOT origin=%s pitch=%s mini=%s" % [str(list.get("_origin")), "55x87", "50x72"])
	print("ALL_SHOT owned_flags_first20=%s" % flags)
	print("ALL_SHOT cells=%d owned=%d page=%s pages=%s total=%s owned_total=%s" % [
		cards.size(), owned, str(list.get("_page")), str(list.get("_pages")),
		str(list.get("_total_all")), str(list.get("_owned_count"))])
	await _shot("list_all")
	get_tree().quit()

func _shot(tag: String) -> void:
	await RenderingServer.frame_post_draw
	var img: Image = get_viewport().get_texture().get_image()
	var path := "%s_%dx%d_%s.png" % [_out, _size.x, _size.y, tag]
	img.save_png(path)
	print("ALL_SHOT saved ", path, " ", img.get_size())
