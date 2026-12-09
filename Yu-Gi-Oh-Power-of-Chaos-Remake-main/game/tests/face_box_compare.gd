extends SceneTree
func _init() -> void:
	_run.call_deferred()
func _run() -> void:
	var db: Node = root.get_node("/root/CardDB")
	var ov = load("res://core/card_face_overlay.gd")
	for id in [2538, 2701, 2800, 2866, 2500, 3118]:
		var tex: Texture2D = db.call("_card_texture_raw", int(id), false, false)
		var img: Image = tex.get_image().duplicate()
		img.convert(Image.FORMAT_RGBA8)
		print("BOXCOMPARE ", id, " runs=", ov._box_rect_runs(img), " edges=", ov._box_rect_edges(img), " box=", ov.box_rect(img))
	quit(0)
