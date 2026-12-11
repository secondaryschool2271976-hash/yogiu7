extends SceneTree
## Cells for the face-overlay fit ladder (core/card_face_overlay.gd, composite()).
##
##   1. A size that spills the box descends instead of giving up: 3073's row spills at 9px and draws at 8px.
##   2. An attempt that is abandoned leaves the face byte-identical: a card that fits at no size comes back
##      ok=false with the same pixels it arrived with.
##   3. A face whose box cannot be found stops the ladder and says "no box found".
##   4. The reason the caller gets is the reason that happened, not a blanket "does not fit".
##
##   xvfb-run -a godot --path . --script res://tests/face_overlay_fit_cells.gd -- --storage=<writable dir>

var _pass := 0
var _fail := 0


func _init() -> void:
	_run.call_deferred()


func _cell(cell_name: String, ok: bool, detail := "") -> void:
	if ok:
		_pass += 1
		print("CELL PASS ", cell_name, " | ", detail)
	else:
		_fail += 1
		print("CELL FAIL ", cell_name, " | ", detail)


func _face(db: Node, cid: int) -> Image:
	var tex: Texture2D = db.call("_card_texture_raw", cid)
	var img: Image = tex.get_image().duplicate() if tex != null else null
	if img != null:
		img.convert(Image.FORMAT_RGBA8)
	return img


func _run() -> void:
	var db: Node = root.get_node("/root/CardDB")
	var assets: Node = root.get_node("/root/Assets")
	var ov = load("res://core/card_face_overlay.gd")
	var font: Font = assets.ui_font()

	# 1. A spill descends: 3073 measured "spilled out of the box" at 9px and draws at 8px.
	var spill_text: String = db.text(db.by_id(3073), "descriptions", "ara")
	var spill_face: Image = _face(db, 3073)
	var spill: Dictionary = ov.composite(spill_face, spill_text, font, TextServer.DIRECTION_RTL)
	_cell("spill descends instead of aborting",
		bool(spill.get("ok", false)) and int(spill.get("size", 0)) < 9,
		"3073 ok=%s size=%s reason=%s" % [str(spill.get("ok")), str(spill.get("size")), str(spill.get("reason"))])

	# 2. An abandoned attempt leaves the face untouched: 2500's row fits at no size in 9..MIN_SIZE.
	var long_text: String = db.text(db.by_id(2500), "descriptions", "ara")
	var long_face: Image = _face(db, 2500)
	var before := long_face.get_data()
	var declined: Dictionary = ov.composite(long_face, long_text, font, TextServer.DIRECTION_RTL)
	var unchanged := before == long_face.get_data()
	_cell("a declined card leaves its face byte-identical",
		not bool(declined.get("ok", true)) and unchanged,
		"2500 ok=%s reason=%s bytes_equal=%s" % [str(declined.get("ok")), str(declined.get("reason")), str(unchanged)])

	# 3. No box found stops the ladder: a flat dark face has no light text box to write into.
	var flat := Image.create(200, 290, false, Image.FORMAT_RGBA8)
	flat.fill(Color(0.05, 0.05, 0.05, 1.0))
	var flat_before := flat.get_data()
	var no_box: Dictionary = ov.composite(flat, long_text, font, TextServer.DIRECTION_RTL)
	_cell("a face with no box stops the ladder and says so",
		not bool(no_box.get("ok", true)) and str(no_box.get("reason", "")) == "no box found"
			and flat_before == flat.get_data(),
		"reason=%s bytes_equal=%s" % [str(no_box.get("reason")), str(flat_before == flat.get_data())])

	# 4. The reason is the reason: a card that fits at no size reports the size it stopped at.
	_cell("the reason names the size the ladder stopped at",
		str(declined.get("reason", "")).begins_with("does not fit at "),
		"2500 reason=%s" % str(declined.get("reason")))

	# 5. The comparison above is not vacuous: an accepted composite does change the face.
	var drawn_face: Image = _face(db, 3073)
	var drawn_before := drawn_face.get_data()
	var drawn: Dictionary = ov.composite(drawn_face, spill_text, font, TextServer.DIRECTION_RTL)
	_cell("an accepted composite does change the face",
		bool(drawn.get("ok", false)) and drawn_before != drawn_face.get_data(),
		"3073 ok=%s bytes_changed=%s" % [str(drawn.get("ok")), str(drawn_before != drawn_face.get_data())])

	print("CELLS pass=", _pass, " fail=", _fail)
	quit(0 if _fail == 0 else 1)
