extends Node
## Render the REAL card detail panel (scenes/card_list/card_list.gd) in Arabic for 3118 and save the pixels,
## so the Arabic string is read back out of the render instead of out of the JSON.
##
##   xvfb-run -a godot --path . res://tests/render_3118_arabic.tscn -- --out=/tmp/render_3118
##
## Two shots, both through CardDB.text -> CardTranslations, the path every panel uses:
##   A "shown"  : the build as it ships.
##   B "pool"   : the same panel with this card's entry dropped from the Arabic pack in memory, so the panel
##                falls back to the pool row in assets/cards/extra_cards.json. That is the string a build
##                without a pack entry shows, and it is the one the player's complaint matches.

var _out := "/tmp/render_3118"
var _size := Vector2i(1024, 768)


func _arg(name: String, fallback := "") -> String:
	var prefix := "--%s=" % name
	for a in OS.get_cmdline_user_args():
		if a.begins_with(prefix):
			return a.substr(prefix.length())
	return fallback


func _ready() -> void:
	_out = _arg("out", _out)
	Assets.lang = "a"
	if get_tree().current_scene == self:
		get_tree().current_scene = null
	DisplayServer.window_set_size(_size)
	get_tree().root.size = _size
	Game.open_card_list("yugi")
	var list: Node = null
	for i in 120:
		await get_tree().process_frame
		for n in get_tree().root.get_children():
			if n != self and n.has_method("_rebuild") and n.has_method("_set_page") and n.has_method("_update_detail"):
				list = n
				break
		if list != null:
			break
	if list == null:
		printerr("!! RENDER_3118 list never appeared")
		get_tree().quit(1)
		return
	await get_tree().create_timer(0.6).timeout
	var want := 0
	for idx: int in list.get("_by_index").keys():
		if int(list.get("_by_index")[idx].get("internal_id", 0)) == 3118:
			want = idx
	if want == 0:
		printerr("!! RENDER_3118 index of 3118 not found")
		get_tree().quit(1)
		return
	await _panel(list, want, "shown")
	var ct: Node = root_ct()
	var cards: Variant = ct.get("_arabic_cards")
	var by_pwd: Variant = ct.get("_arabic_by_password")
	var by_name: Variant = ct.get("_arabic_by_name")
	if cards is Dictionary and (cards as Dictionary).has("3118"):
		(cards as Dictionary).erase("3118")
		if by_pwd is Dictionary:
			(by_pwd as Dictionary).erase("34370473")
			(by_pwd as Dictionary).erase("34370473".lpad(8, "0"))
		if by_name is Dictionary:
			(by_name as Dictionary).erase("gryphon's feather duster")
		print("RENDER_3118 pack entry dropped for 3118")
	else:
		printerr("!! RENDER_3118 no pack entry to drop; shot B would not be the fallback")
	await _panel(list, want, "pool")
	get_tree().quit()


func root_ct() -> Node:
	return get_tree().root.get_node("/root/CardTranslations")


func _panel(list: Node, idx: int, tag: String) -> void:
	list.set("_detail_card", idx)
	list.set("_shown_card", -1)
	list.call("_update_detail")
	for i in 12:
		await get_tree().process_frame
	await get_tree().create_timer(0.35).timeout
	var label: RichTextLabel = list.get("_text")
	print("RENDER_3118 %s parsed=%s" % [tag, label.get_parsed_text()])
	print("RENDER_3118 %s visible_chars=%d rtl=%s" % [tag, label.visible_characters, str(label.text_direction)])
	await RenderingServer.frame_post_draw
	var img: Image = get_viewport().get_texture().get_image()
	var path := "%s_%s.png" % [_out, tag]
	img.save_png(path)
	print("RENDER_3118 saved ", path, " ", img.get_size())
