extends SceneTree
## Visual proof for the face overlay: before|after of the same three cards, at the face's own 200x290 and at the
## 1.5x the 800x600 game viewport shows on a 1200x900 window (project.godot window_size_override).
##   xvfb-run -a godot --path . --script res://tests/face_overlay_shot.gd -- --data=... --storage=...

func _init() -> void:
	_run.call_deferred()

func _pair(cid: int, label: String) -> void:
	var db: Node = root.get_node("/root/CardDB")
	var before: Texture2D = db.call("_card_texture_raw", cid, false, false)
	var after: Texture2D = db.card_texture(cid, false, false)
	var a: Image = before.get_image().duplicate()
	var b: Image = after.get_image().duplicate()
	a.convert(Image.FORMAT_RGBA8)
	b.convert(Image.FORMAT_RGBA8)
	var same: bool = a.get_data() == b.get_data()
	print("SHOT ", cid, " ", label, " identical=", same, " size=", a.get_size())
	var w := a.get_width()
	var h := a.get_height()
	var canvas := Image.create(w * 2 + 8, h, false, Image.FORMAT_RGBA8)
	canvas.fill(Color(1, 1, 1, 1))
	canvas.blit_rect(a, Rect2i(0, 0, w, h), Vector2i(0, 0))
	canvas.blit_rect(b, Rect2i(0, 0, w, h), Vector2i(w + 8, 0))
	canvas.save_png("/tmp/duel_%d_1x.png" % cid)
	canvas.resize(int(canvas.get_width() * 1.5), int(canvas.get_height() * 1.5), Image.INTERPOLATE_BILINEAR)
	canvas.save_png("/tmp/duel_%d_15x.png" % cid)

func _run() -> void:
	var db: Node = root.get_node("/root/CardDB")
	var stale_text := FileAccess.get_file_as_string("res://assets/cards/face_text_stale.json")
	if stale_text.strip_edges() == "":
		printerr("SHOT REFUSED: assets/cards/face_text_stale.json is missing or empty")
		quit(1)
		return
	var raw: Variant = JSON.parse_string(stale_text)
	if not raw is Dictionary or not raw.get("ids") is Array or (raw["ids"] as Array).is_empty():
		printerr("SHOT REFUSED: assets/cards/face_text_stale.json does not hold a non-empty ids array")
		quit(1)
		return
	var ids: Array = raw["ids"]
	# shortest text among the stale set, and the longest text that still fits
	var shortest := -1
	var shortest_len := 99999
	var longest := -1
	var longest_len := -1
	for id in ids:
		var card: Dictionary = db.by_id(int(id))
		if card.is_empty():
			continue
		var t: String = db.text(card, "descriptions", "ara")
		if t.strip_edges() == "":
			continue
		if t.length() < shortest_len:
			shortest_len = t.length()
			shortest = int(id)
		var tex: Texture2D = db.call("_card_texture_raw", int(id), false, false)
		if tex == null:
			continue
		var img: Image = tex.get_image()
		if img == null:
			continue
		img = img.duplicate()
		img.convert(Image.FORMAT_RGBA8)
		var res: Dictionary = load("res://core/card_face_overlay.gd").composite(img, t, root.get_node("/root/Assets").ui_font(), TextServer.DIRECTION_RTL)
		if bool(res.get("ok", false)) and t.length() > longest_len:
			longest_len = t.length()
			longest = int(id)
	print("SHOT picks shortest=", shortest, " (", shortest_len, " chars) longest_that_fits=", longest, " (", longest_len, " chars)")
	_pair(3118, "3118 Gryphon's Feather Duster (the reported card)")
	if shortest > 0:
		_pair(shortest, "shortest text in the stale set")
	if longest > 0:
		_pair(longest, "longest text that still fits")
	quit(0)
