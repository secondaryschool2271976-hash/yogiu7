extends Node
## Dev probe: live geometry of the card list detail panel for a set of internal ids.
##   godot --path game res://tests/card_list_detail_probe.tscn -- --ids=728,3225 --size=800x600 --out=/tmp/x

var _out := "/tmp/detailprobe"
var _size := Vector2i(800, 600)
var _ids: Array = [728]

func _arg(name: String, fallback := "") -> String:
	var prefix := "--%s=" % name
	for a in OS.get_cmdline_user_args():
		if a.begins_with(prefix):
			return a.substr(prefix.length())
	return fallback

func _ready() -> void:
	_out = _arg("out", _out)
	var size_arg := _arg("size", "")
	if size_arg != "":
		var parts := size_arg.split("x")
		_size = Vector2i(int(parts[0]), int(parts[1]))
	var ids_arg := _arg("ids", "")
	if ids_arg != "":
		_ids = []
		for s in ids_arg.split(","):
			_ids.append(int(s))
	Assets.lang = "a"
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
		printerr("!! DETAIL_PROBE list never appeared")
		get_tree().quit(1)
		return
	await get_tree().create_timer(0.6).timeout
	for i in 240:
		await get_tree().process_frame
		if int(list.get("_by_index").size()) > 0:
			break
	print("DETAIL_PROBE cards=%d by_index=%d" % [int(list.get("_cards").size()), int(list.get("_by_index").size())])
	if _arg("census", "") == "1":
		_census(list)
		get_tree().quit()
		return
	for id in _ids:
		list.set("_detail_card", int(id))
		list.call("_update_detail")
		for i in 5:
			await get_tree().process_frame
		print(_geom(list, int(id), "rest"))
		var sc = list.get("_scroll")
		sc.set_value(int(sc.maximum))
		for i in 4:
			await get_tree().process_frame
		print(_geom(list, int(id), "end"))
		await _shot("detail_%d" % int(id))
	get_tree().quit()

func _census(list: Node) -> void:
	var by_index: Dictionary = list.get("_by_index")
	var t: RichTextLabel = list.get("_text")
	var n14 := 0
	var n12 := 0
	var total := 0
	var worst14 := 0
	var worst_id := 0
	var over191 := 0
	var over205 := 0
	var first := true
	for k in by_index.keys():
		var card: Dictionary = by_index[k]
		if str(CardDB.text(card, "descriptions")) == "":
			continue
		list.set("_detail_card", int(k))
		list.call("_update_detail")
		var h14 := int(t.get_content_height())
		if first:
			print("DETAIL_CENSUS calib id=%d h14=%d" % [int(k), h14])
			first = false
		t.add_theme_font_size_override("normal_font_size", 12)
		t.add_theme_font_size_override("bold_font_size", 13)
		var h12 := int(t.get_content_height())
		t.add_theme_font_size_override("normal_font_size", 14)
		t.add_theme_font_size_override("bold_font_size", 15)
		if int(card.get("internal_id", 0)) == 728:
			print("DETAIL_CENSUS check728 h14=%d h12=%d" % [h14, h12])
		var box := 191 if str(card.get("category", "")) == "monster" else 205
		total += 1
		if h14 > box:
			n14 += 1
			if box == 191:
				over191 += 1
			else:
				over205 += 1
		if h12 > box:
			n12 += 1
		if h14 > worst14:
			worst14 = h14
			worst_id = int(card.get("internal_id", 0))
	print("DETAIL_CENSUS total=%d over14=%d over12=%d worst14=%d worst_internal=%d over191=%d over205=%d" % [
		total, n14, n12, worst14, worst_id, over191, over205])


func _geom(list: Node, id: int, tag: String) -> String:
	var t: RichTextLabel = list.get("_text")
	var clip: Control = list.get("_text_clip")
	var st: Label = list.get("_stats")
	var sc = list.get("_scroll")
	var cr: Rect2 = clip.get_global_rect()
	var tr: Rect2 = t.get_global_rect()
	var sr: Rect2 = st.get_global_rect()
	return "DETAIL_LIST id=%d tag=%s clip=%s text=%s content_h=%d stats=%s stats_min=%s scroll=%d/%d clip_bottom=%.1f text_bottom=%.1f stats_top=%.1f" % [
		id, tag, str(cr), str(tr), int(t.get_content_height()), str(sr), str(st.get_combined_minimum_size()),
		int(sc.value), int(sc.maximum), cr.position.y + cr.size.y, tr.position.y + tr.size.y, sr.position.y]

func _shot(tag: String) -> void:
	await RenderingServer.frame_post_draw
	var img: Image = get_viewport().get_texture().get_image()
	var path := "%s_%dx%d_%s.png" % [_out, _size.x, _size.y, tag]
	img.save_png(path)
	print("DETAIL_PROBE saved ", path, " ", img.get_size())
