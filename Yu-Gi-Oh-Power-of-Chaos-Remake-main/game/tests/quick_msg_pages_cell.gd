extends Node
## Cell: how the pack's dialog texts divide into <HR> pages, and how tall each page is in a
## quick-message label. No LAN, no pixels: font metrics only. Decides whether paging on <HR>
## (the house pattern in tutorial_overlay.gd) is enough to keep every page inside the tallest
## bubble, or whether pages need a further line split.

const W := 451.0
const MAX_H := 198.0   # tallest bubble frame measured in the pack

var _lbl: RichTextLabel


func _ready() -> void:
	_lbl = RichTextLabel.new()
	_lbl.bbcode_enabled = true
	_lbl.size.x = W
	_lbl.fit_content = true
	_lbl.scroll_active = false
	var font := Assets.ui_font()
	_lbl.add_theme_font_override("normal_font", font)
	_lbl.add_theme_font_size_override("normal_font_size", 21)
	_lbl.add_theme_constant_override("line_separation", 2)
	add_child(_lbl)
	_run.call_deferred()


func _fmt(raw: String) -> String:
	var t := raw.replace("<BR>", "\n").replace("\r", "")
	t = RegEx.create_from_string("@[0-9]|<[^>]+>").sub(t, "", true).replace("[", "[lb]")
	return t.strip_edges()


func _lines(text: String) -> Array:
	_lbl.text = text
	_lbl.size.y = 0
	_lbl.fit_content = true
	var h := _lbl.get_content_height()
	return [_lbl.get_line_count(), h]


func _run() -> void:
	var dlg: Variant = Assets.dialog_texts()
	var arr: Array = dlg if dlg is Array else []
	print("dialogs=%d label_w=%.0f max_bubble_h=%.0f" % [arr.size(), W, MAX_H])
	var worst := 0.0
	var worst_id := -1
	var over := 0
	var over_ids: Array = []
	var multi := 0
	var line_dist := {}
	for id in arr.size():
		var raw := str(arr[id])
		if raw.strip_edges() == "":
			continue
		var parts := raw.split("<HR>", false)
		if parts.size() > 1:
			multi += 1
		var msg_max := 0.0
		for p in parts:
			var r := _lines(_fmt(p))
			var h: float = r[1]
			var ln: int = r[0]
			if h > msg_max:
				msg_max = h
			line_dist[ln] = int(line_dist.get(ln, 0)) + 1
		if msg_max > MAX_H:
			over += 1
			if over_ids.size() < 12:
				over_ids.append(id)
		if msg_max > worst:
			worst = msg_max
			worst_id = id
	var keys := line_dist.keys()
	keys.sort()
	var dist := ""
	for k in keys:
		dist += "%s:%d " % [str(k), line_dist[k]]
	print("pages_over_max_h=%d of %d multi_page_msgs=%d worst_h=%.0f worst_id=%d" % [over, arr.size(), multi, worst, worst_id])
	print("over_ids=%s" % str(over_ids))
	print("line_count_histogram=%s" % dist)
	# One measured example, page by page.
	for id in [4205, 4236, 4206]:
		var parts: PackedStringArray = str(arr[id]).split("<HR>", false)
		var s := "id=%d parts=%d:" % [id, parts.size()]
		for p in parts:
			var r := _lines(_fmt(p))
			s += " [lines=%d h=%.0f]" % [int(r[0]), float(r[1])]
		print(s)
	get_tree().quit(0)
