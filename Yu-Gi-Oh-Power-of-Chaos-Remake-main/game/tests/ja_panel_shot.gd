extends Node
## Real client frame, real panel: opens the actual card list with the real pack, selects the card with the
## longest Japanese description, forces the detail text fully revealed, and screenshots the client viewport.
## This is the panel path (card_list._update_detail -> RichTextLabel with Assets.ui_font), not a probe draw.
##   xvfb-run -a godot --path game res://tests/ja_panel_shot.tscn -- --data=/path/pack --out=/tmp/ja_panel --tag=shipped
var _out := "/tmp/ja_panel"
var _size := Vector2i(800, 600)
var _tag := "frame"

func _arg(name: String, fallback := "") -> String:
	var prefix := "--%s=" % name
	for a in OS.get_cmdline_user_args():
		if a.begins_with(prefix):
			return a.substr(prefix.length())
	return fallback

func _ready() -> void:
	_out = _arg("out", _out)
	_tag = _arg("tag", _tag)
	Assets.lang = "j"
	if get_tree().current_scene == self:
		get_tree().current_scene = null
	DisplayServer.window_set_size(_size)
	get_tree().root.size = _size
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
		printerr("!! JA_PANEL list never appeared")
		get_tree().quit(1)
		return
	await get_tree().create_timer(0.6).timeout
	# the boot/save path restores the saved language, so the locale is set again once the list is up
	Assets.lang = "j"
	print("JA_PANEL lang=", Assets.lang, " text_language=", Assets.text_language())
	var by_index: Dictionary = list.get("_by_index")
	var probe_card: Dictionary = by_index.get(int(by_index.keys()[0]), {})
	var pd: Variant = probe_card.get("descriptions", null)
	print("JA_PANEL probe desc type=", typeof(pd), " is_dict=", pd is Dictionary, " langs=", (pd as Dictionary).keys() if pd is Dictionary else "-")
	var best := 0
	var best_len := 0
	var best_text := ""
	for k in by_index:
		if int(k) == 0:
			continue
		var dv: Dictionary = (by_index[k] as Dictionary).get("descriptions", {})
		var d: String = str(dv.get("jpn", ""))
		var kana := 0
		for ch in d:
			var c2 := ord(ch)
			if c2 >= 0x3040 and c2 <= 0x30FF:
				kana += 1
		if kana == 0:
			continue
		if d.length() > best_len:
			best = int(k)
			best_len = d.length()
			best_text = d
	list.set("_detail_card", best)
	list.set("_shown_card", -1)
	list.call("_update_detail")
	for i in 30:
		await get_tree().process_frame
	var lbl: RichTextLabel = list.get("_text")
	if lbl != null:
		lbl.visible_characters = -1
	for i in 20:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var img: Image = get_viewport().get_texture().get_image()
	var path := "%s_%s.png" % [_out, _tag]
	img.save_png(path)
	# how much of THIS panel's text the wired face can actually draw
	var font: Font = Assets.ui_font()
	var boxes := 0
	var total := 0
	for ch in best_text:
		if ord(ch) <= 0x7F:
			continue
		total += 1
		if not font.has_char(ch.unicode_at(0)):
			boxes += 1
	print("JA_PANEL tag=%s card=%d desc_chars=%d nonascii=%d undrawable=%d saved=%s" % [_tag, best, best_len, total, boxes, path])
	print("JA_PANEL text_head=", best_text.substr(0, 40).replace("\n", " "))
	var chosen: Dictionary = by_index.get(best, {})
	var dv: Dictionary = chosen.get("descriptions", {})
	print("JA_PANEL chosen jpn_raw=", str(dv.get("jpn", "<absent>")).substr(0, 50), " | eng_raw=", str(dv.get("eng", "<absent>")).substr(0, 30))
	print("JA_PANEL CardDB.text explicit jpn=", CardDB.text(chosen, "descriptions", "jpn").substr(0, 50))
	print("JA_PANEL translations=", CardTranslations.text(chosen, "descriptions", "jpn").substr(0, 40))
	get_tree().quit()
