extends SceneTree

func _init() -> void:
	_run.call_deferred()

func _detect(img: Image) -> Rect2i:
	var w: int = img.get_width()
	var h: int = img.get_height()
	var y0 := int(h * 0.35)
	var best := Rect2i()
	# scan rows for the longest run of "light" pixels (the text box is the only large light area)
	var rows := []
	for y in range(y0, h):
		var run_start := -1
		var best_run := 0
		var best_s := -1
		for x in w:
			var c: Color = img.get_pixel(x, y)
			var light: bool = (c.r + c.g + c.b) / 3.0 > 0.72
			if light:
				if run_start < 0:
					run_start = x
			else:
				if run_start >= 0:
					var L: int = x - run_start
					if L > best_run:
						best_run = L
						best_s = run_start
					run_start = -1
		if run_start >= 0:
			var L2: int = w - run_start
			if L2 > best_run:
				best_run = L2
				best_s = run_start
		rows.append([y, best_s, best_run])
	var top := -1
	var bot := -1
	var left := w
	var right := 0
	for r in rows:
		var y: int = r[0]
		var s: int = r[1]
		var L: int = r[2]
		if L > int(w * 0.6):
			if top < 0:
				top = y
			bot = y
			left = mini(left, s)
			right = maxi(right, s + L)
	if top < 0:
		return Rect2i()
	return Rect2i(left, top, right - left + 1, bot - top + 1)

func _run() -> void:
	var db: Node = root.get_node("/root/CardDB")
	for cid in [3118, 427, 2521]:
		var tex: Texture2D = db.card_texture(cid)
		var img: Image = tex.get_image()
		var r := _detect(img)
		print("PROBE ", cid, " size=", img.get_size(), " box=", r)
		var crop := img.get_region(r)
		crop.save_png("/tmp/box_%d.png" % cid)
	quit(0)
