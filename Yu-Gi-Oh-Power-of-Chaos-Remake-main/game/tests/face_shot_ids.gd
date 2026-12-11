extends SceneTree
## before|after for specific ids: xvfb-run godot --path . --script res://tests/face_shot_ids.gd -- --ids=2538,2800
func _init() -> void:
	_run.call_deferred()

func _run() -> void:
	var db: Node = root.get_node("/root/CardDB")
	var ids: Array = []
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--ids="):
			for s in a.substr(6).split(","):
				ids.append(int(s))
	var imgs: Array = []
	var h := 0
	for id in ids:
		var before: Texture2D = db.call("_card_texture_raw", int(id), false, false)
		var a: Image = before.get_image().duplicate()
		var b: Image = a.duplicate()
		a.convert(Image.FORMAT_RGBA8)
		b.convert(Image.FORMAT_RGBA8)
		var t: String = db.text(db.by_id(int(id)), "descriptions", "ara")
		var res: Dictionary = load("res://core/card_face_overlay.gd").composite(b, t, root.get_node("/root/Assets").ui_font(), TextServer.DIRECTION_RTL)
		print("IDS ", id, " composite=", res.get("ok"), " ", res.get("reason"), " box=", res.get("box"), " size=", res.get("size"), " lines=", res.get("lines"))
		a.convert(Image.FORMAT_RGBA8)
		b.convert(Image.FORMAT_RGBA8)
		imgs.append(a)
		imgs.append(b)
		h = maxi(h, a.get_height())
	var total := 0
	for im in imgs:
		total += im.get_width() + 4
	var canvas := Image.create(total, h, false, Image.FORMAT_RGBA8)
	canvas.fill(Color(1, 1, 1, 1))
	var x := 0
	for im in imgs:
		canvas.blit_rect(im, Rect2i(0, 0, im.get_width(), im.get_height()), Vector2i(x, 0))
		x += im.get_width() + 4
	canvas.resize(int(canvas.get_width() * 1.5), int(canvas.get_height() * 1.5), Image.INTERPOLATE_BILINEAR)
	canvas.save_png("/tmp/face_ids.png")
	print("IDS saved /tmp/face_ids.png ", canvas.get_size(), " ids=", ids)
	quit(0)
