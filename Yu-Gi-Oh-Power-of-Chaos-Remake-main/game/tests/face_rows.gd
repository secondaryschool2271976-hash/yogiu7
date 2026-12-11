extends SceneTree
## Row profile of a face, for working on the box detector:
##   xvfb-run -a godot --path . --script res://tests/face_rows.gd -- --id=2500
## Prints, per row of the lower half, how much of the row is light, the longest light run and where it starts, so the
## box's real edges are visible even when the run is broken by text.
func _init() -> void:
	_run.call_deferred()

func _run() -> void:
	var db: Node = root.get_node("/root/CardDB")
	var id := 2500
	var from := 0.45
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--id="):
			id = int(a.substr(5))
		elif a.begins_with("--from="):
			from = float(a.substr(7))
	var tex: Texture2D = db.call("_card_texture_raw", id, false, false)
	var img: Image = tex.get_image().duplicate()
	img.convert(Image.FORMAT_RGBA8)
	var w := img.get_width()
	print("ROWS id=", id, " size=", img.get_size())
	for y in range(int(img.get_height() * from), img.get_height()):
		var run_start := -1
		var best := 0
		var best_s := -1
		var lit := 0
		for x in w:
			var c: Color = img.get_pixel(x, y)
			var l: bool = (c.r + c.g + c.b) / 3.0 > 0.72
			if l:
				lit += 1
				if run_start < 0:
					run_start = x
			elif run_start >= 0:
				if x - run_start > best:
					best = x - run_start
					best_s = run_start
				run_start = -1
		if run_start >= 0 and w - run_start > best:
			best = w - run_start
			best_s = run_start
		print("ROW ", y, " lit=", lit, " run=", best, " at=", best_s)
	quit(0)
