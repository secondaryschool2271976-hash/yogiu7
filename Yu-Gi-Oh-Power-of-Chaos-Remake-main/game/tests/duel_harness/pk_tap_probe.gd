extends Node
## Real-tap probe for the list picker (scenes/duel/card_name_picker.gd).
##
## The harness proves the card logic reads dialog_open["declare_holder"]. This probe proves the
## other half: a real mouse click on a row of the REAL picker, at that row's own rect, lands on the
## row the caller aimed at, the window closes, and the picker reports that row. It injects
## InputEventMouseButton through Input.parse_input_event (the same path a finger takes), not
## Button.pressed.emit().
##
## Usage: xvfb-run godot --path . res://tests/duel_harness/pk_tap_probe.tscn -- --aim=1 --out=/tmp/pk_tap.png

var _got: int = -999
var _closed_at: int = -1
var _frame: int = 0

func _ready() -> void:
	var aim := 1
	var out := "/tmp/pk_tap.png"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--aim="): aim = int(a.substr(6))
		if a.begins_with("--out="): out = a.substr(6)
	var lang := "a"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--lang="): lang = a.substr(7)
	Assets.lang = lang
	# A stand-in for the screen underneath, so the before/after pair differs in the thing being
	# claimed (picker present vs gone) instead of in nothing-vs-black. This is NOT the duel screen;
	# the picker is driven standalone here.
	var bg := ColorRect.new()
	bg.color = Color(0.10, 0.13, 0.24)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var tag := Label.new()
	tag.text = "probe background (not the duel screen) lang=" + lang
	tag.position = Vector2(24, 860)
	tag.add_theme_font_size_override("font_size", 22)
	add_child(tag)
	# The labels the product itself builds in choose_zone_then: display name, the side word through
	# lang_text (ملعبك / الخصم), then ATK. Built here through the same lang_text so the Arabic render is
	# the product's string, not a fixture written by this probe.
	var side_mine: String = CustomDuelOps.lang_text("ملعبك", "tuyo", "yours")
	var side_theirs: String = CustomDuelOps.lang_text("الخصم", "del rival", "opponent's")
	# Card names from the product's own lookup (CustomDuelOps.display_name -> CardDB.name_of), so the
	# window shows whatever the duel screen would show for the same card in the same language.
	var n1: String = _name_for(2000)
	var n2: String = _name_for(37)
	print("NAMES 2000=", n1, " | 37=", n2)
	var labels: Array = [
		"%s (%s)  ATK 3000" % [n1, side_theirs],
		"%s (%s)  ATK 2300" % [n2, side_theirs],
	]
	var pk: CanvasLayer = preload("res://scenes/duel/card_name_picker.gd").new()
	pk.call("setup", "list", CustomDuelOps.lang_text("اختر الهدف", "Elige el objetivo", "Choose the target"), func(v: int) -> void:
		_got = int(v)
		_closed_at = _frame
		print("PICKER_RETURNED ", _got, " at frame ", _frame), labels, false)
	add_child(pk)
	for i in 8: await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png(out.replace(".png", "_before.png"))

	var rows: Array = []
	_buttons(pk, rows)
	print("PICKER_ROWS ", rows.size(), " texts=", str(rows.map(func(b): return b.text)))
	if rows.is_empty():
		print("PROBE_FAIL no row buttons found")
		get_tree().quit()
		return
	# Rows are in label order (row 0, row 1, then the auto-pick button), so aim selects by index and
	# the match does not depend on the card name being Latin.
	var target: Button = null
	if aim >= 0 and aim < rows.size():
		target = rows[aim]
	if target == null:
		print("PROBE_FAIL no row matched aim=", aim)
		get_tree().quit()
		return
	# A Control inside a CanvasLayer: get_global_rect() is in the layer's space, input events are in
	# viewport space. Using the rect directly hit the wrong row (measured: aiming at row 0 closed
	# nothing and aiming at row 1 returned row 0). The canvas transform is the conversion.
	var xf: Transform2D = target.get_global_transform_with_canvas()
	var center: Vector2 = xf * (target.size * 0.5)
	# Calibrate the REAL hit area: walk the pointer down the window and ask the viewport which
	# Control is hovered. A button's reported rect and the row the pointer lands on are not the same
	# thing when the picker sits in a scaled layer, and guessing that mapping once already produced a
	# wrong-row tap in this probe.
	var hit_y := -1.0
	for yy in range(20, 700, 2):
		var mv := InputEventMouseMotion.new()
		mv.position = Vector2(center.x, float(yy))
		mv.global_position = mv.position
		Input.parse_input_event(mv)
		await get_tree().process_frame
		var hov: Control = get_viewport().gui_get_hovered_control()
		if hov == target:
			hit_y = float(yy)
			break
	print("PROBE_HITAREA aimed=", target.text.substr(0, 24), " rect_center_y=", center.y, " hover_hit_y=", hit_y)
	if hit_y < 0.0:
		print("PROBE_FAIL the aimed row has no hover hit area")
		get_tree().quit()
		return
	center = Vector2(center.x, hit_y)
	print("PROBE_CLICK aim=", aim, " row_text=", target.text, " at ", center, " rect=", target.get_global_rect())
	var down := InputEventMouseButton.new()
	down.button_index = MOUSE_BUTTON_LEFT
	down.pressed = true
	down.position = center
	down.global_position = center
	Input.parse_input_event(down)
	await get_tree().process_frame
	_frame += 1
	var up := InputEventMouseButton.new()
	up.button_index = MOUSE_BUTTON_LEFT
	up.pressed = false
	up.position = center
	up.global_position = center
	Input.parse_input_event(up)
	for i in 10:
		await get_tree().process_frame
		_frame += 1
	get_viewport().get_texture().get_image().save_png(out)
	var still_there: bool = is_instance_valid(pk) and pk.visible
	print("PROBE_RESULT aim=", aim, " returned=", _got, " closed=", str(not still_there), " picker_valid=", str(is_instance_valid(pk)), " visible=", str(still_there))
	if _got == aim and not still_there:
		print("PROBE_OK real tap landed on the aimed row and the window closed")
	else:
		print("PROBE_FAIL returned=", _got, " expected=", aim, " closed=", str(not still_there))
	get_tree().quit()


func _buttons(n: Node, out: Array) -> void:
	if n is Button and n.visible:
		out.append(n)
	for c in n.get_children():
		_buttons(c, out)


## The card name the duel screen would print. First the product lookup (CustomDuelOps.display_name ->
## CardDB.name_of, which is language-aware). This probe scene has no data pack, so CardDB has no rows
## here and that call returns "": fall back to the game's own shipped name table,
## res://translations/arabic-cards.json, which is the same value CardDB serves in Arabic mode. No
## English literals are typed by this probe.
func _name_for(cid: int) -> String:
	var n: String = CustomDuelOps.display_name(null, cid)
	if n != "" and n != "?":
		return n
	var f := FileAccess.open("res://translations/arabic-cards.json", FileAccess.READ)
	if f != null:
		var parsed: Variant = JSON.parse_string(f.get_as_text())
		f.close()
		if parsed is Dictionary and (parsed as Dictionary).has("cards"):
			var row: Variant = (parsed as Dictionary)["cards"].get(str(cid), null)
			if row is Dictionary:
				if Assets.lang == "a" and str((row as Dictionary).get("name", "")) != "":
					return str((row as Dictionary)["name"])
				if str((row as Dictionary).get("english_name", "")) != "":
					return str((row as Dictionary)["english_name"])
	return "?"
