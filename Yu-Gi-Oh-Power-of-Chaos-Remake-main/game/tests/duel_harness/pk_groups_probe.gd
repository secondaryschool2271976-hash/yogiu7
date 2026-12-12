extends Node
## Real-tap probe for the location sections of the list picker (scenes/duel/card_name_picker.gd).
##
## The user's own shape (Telegram 109959167): the list is split by location, a location that holds nothing
## is not shown at all, and a section shows its cards only after its header is tapped. This probe proves it
## with real mouse events through Input.parse_input_event (the path a finger takes), never pressed.emit():
##   A mixed list (2 hand, 1 Graveyard, 1 field) draws THREE headers and no Deck header, draws no card
##     row until a header is tapped, opens only the tapped section, and a tap on a row returns that row's
##     own option index - not the first one.
##   B a list from a single location opens itself (nothing to choose between) and still returns the row.
##   C a list with no locations given draws the flat list it has always drawn - the older callers' shape.
##
## Usage:
##   xvfb-run -a godot --path game res://tests/duel_harness/pk_groups_probe.tscn -- --out=/tmp/pk_groups
## Writes <out>_a_closed.png, <out>_a_open.png, <out>_b_single.png, <out>_c_flat.png.

var _fails: int = 0
var _out := "/tmp/pk_groups"


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="): _out = a.substr(6)
	Assets.lang = "a"
	var bg := ColorRect.new()
	bg.color = Color(0.10, 0.13, 0.24)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	await get_tree().process_frame
	await _case_a()
	await _case_b()
	await _case_c()
	print("PK_GROUPS verdict=%s fails=%d" % ["PASS" if _fails == 0 else "FAIL", _fails])
	get_tree().quit(0 if _fails == 0 else 1)


func _ok(what: String, cond: bool, detail := "") -> void:
	if cond:
		print("PK_GROUPS ok   %s%s" % [what, ("" if detail == "" else "  (" + detail + ")")])
		return
	_fails += 1
	print("PK_GROUPS FAIL %s%s" % [what, ("" if detail == "" else "  (" + detail + ")")])


func _shot(tag: String) -> void:
	var path := "%s_%s.png" % [_out, tag]
	get_viewport().get_texture().get_image().save_png(path)
	print("PK_GROUPS shot ", path)


## Headers are the buttons this picker builds for a location; card rows are the rest.
func _heads(pk: Node) -> Array:
	var out: Array = []
	for b: Button in _buttons(pk):
		if b.text.begins_with("+ ") or b.text.begins_with("- "):
			out.append(b)
	return out


## The card rows: buttons whose text is one of the options this list was built from. The picker also draws
## action buttons (Auto-select / Cancel) at the bottom of the page, and those are not rows of any location.
func _rows(pk: Node, labels: Array) -> Array:
	var out: Array = []
	for b: Button in _buttons(pk):
		if labels.has(str(b.text)):
			out.append(b)
	return out


func _buttons(n: Node) -> Array:
	var out: Array = []
	if n is Button and n.visible:
		out.append(n)
	for c in n.get_children():
		out.append_array(_buttons(c))
	return out


## A real press+release at the centre of `target`, on the y the viewport actually reports as hovering it.
## The picker lives in a CanvasLayer, so its rect and the pointer's space are not the same one; walking the
## pointer down the window and asking the viewport which Control is hovered is the only honest mapping.
func _tap(target: Button) -> bool:
	var xf: Transform2D = target.get_global_transform_with_canvas()
	var center: Vector2 = xf * (target.size * 0.5)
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
	if hit_y < 0.0:
		print("PK_GROUPS FAIL no hover hit area for ", target.text)
		_fails += 1
		return false
	center = Vector2(center.x, hit_y)
	var down := InputEventMouseButton.new()
	down.button_index = MOUSE_BUTTON_LEFT
	down.pressed = true
	down.position = center
	down.global_position = center
	Input.parse_input_event(down)
	await get_tree().process_frame
	var up := InputEventMouseButton.new()
	up.button_index = MOUSE_BUTTON_LEFT
	up.pressed = false
	up.position = center
	up.global_position = center
	Input.parse_input_event(up)
	for i in 6:
		await get_tree().process_frame
	return true


func _head_with(pk: Node, word: String) -> Button:
	for b: Button in _heads(pk):
		if b.text.find(word) >= 0:
			return b
	return null


func _row_with(pk: Node, word: String) -> Button:
	for b: Button in _buttons(pk):
		if b.text.begins_with("+ ") or b.text.begins_with("- "):
			continue
		if b.text.find(word) >= 0 and b.text != "اختيار تلقائي" and b.text != "إلغاء":
			return b
	return null


## A: four options across three locations. Tap the Graveyard header, then its one card.
func _case_a() -> void:
	var got: Array = [-999]
	var labels: Array = ["Alpha", "Beta", "Gamma", "Delta"]
	var groups: Array = ["hand", "hand", "grave", "field"]
	var pk: CanvasLayer = preload("res://scenes/duel/card_name_picker.gd").new()
	pk.call("setup", "list", "اختر مادة الدمج 1 من 2", func(v: int) -> void: got[0] = int(v), labels, false, groups)
	add_child(pk)
	for i in 8: await get_tree().process_frame
	var hs: Array = _heads(pk)
	var rs: Array = _rows(pk, labels)
	print("PK_GROUPS A headers=", str(hs.map(func(b): return b.text)), " rows=", str(rs.map(func(b): return b.text)))
	_ok("A draws one header per location that has cards", hs.size() == 3, str(hs.map(func(b): return b.text)))
	_ok("A shows the hand section", _head_with(pk, "اليد") != null)
	_ok("A shows the graveyard section", _head_with(pk, "المقبرة") != null)
	_ok("A shows the field section", _head_with(pk, "الملعب") != null)
	_ok("A does not show a location that holds nothing", _head_with(pk, "المجموعة") == null)
	_ok("A draws no card row while every section is closed", rs.size() == 0, str(rs.map(func(b): return b.text)))
	_shot("a_closed")

	var grave_head := _head_with(pk, "المقبرة")
	if grave_head == null:
		return
	await _tap(grave_head)
	var after_rows: Array = _rows(pk, labels)
	print("PK_GROUPS A after tap rows=", str(after_rows.map(func(b): return b.text)))
	_ok("A opens the tapped section only", after_rows.size() == 1, str(after_rows.map(func(b): return b.text)))
	_ok("A the opened row is the Graveyard card", after_rows.size() == 1 and str(after_rows[0].text).find("Gamma") >= 0)
	_ok("A still does not draw the other sections", _row_with(pk, "Alpha") == null and _row_with(pk, "Delta") == null)
	_shot("a_open")

	var row := _row_with(pk, "Gamma")
	if row == null:
		return
	await _tap(row)
	print("PK_GROUPS A returned=", got[0], " expected=2 (the option's own index, not the section's first row)")
	_ok("A the tap returns that card's own option index", int(got[0]) == 2, str(got[0]))
	_ok("A the window closes on the pick", not is_instance_valid(pk) or not pk.visible)


## B: one location only. Nothing to choose between, so the section opens itself and the row still answers.
func _case_b() -> void:
	var got: Array = [-999]
	var pk: CanvasLayer = preload("res://scenes/duel/card_name_picker.gd").new()
	pk.call("setup", "list", "اختر بطاقة", func(v: int) -> void: got[0] = int(v), ["Alpha", "Beta"], false, ["hand", "hand"])
	add_child(pk)
	for i in 8: await get_tree().process_frame
	var hs: Array = _heads(pk)
	var rs: Array = _rows(pk, ["Alpha", "Beta"])
	print("PK_GROUPS B headers=", str(hs.map(func(b): return b.text)), " rows=", str(rs.map(func(b): return b.text)))
	_ok("B a single location draws its one header", hs.size() == 1 and _head_with(pk, "اليد") != null)
	_ok("B a single location is open already (no tap to see its cards)", rs.size() == 2, str(rs.map(func(b): return b.text)))
	_shot("b_single")
	var row := _row_with(pk, "Beta")
	if row == null:
		return
	await _tap(row)
	_ok("B the row returns its own index", int(got[0]) == 1, str(got[0]))


## C: no locations given. The flat list every existing caller (and pk_tap_probe) relies on.
func _case_c() -> void:
	var got: Array = [-999]
	var pk: CanvasLayer = preload("res://scenes/duel/card_name_picker.gd").new()
	pk.call("setup", "list", "اختر بطاقة", func(v: int) -> void: got[0] = int(v), ["Alpha", "Beta", "Gamma"], false)
	add_child(pk)
	for i in 8: await get_tree().process_frame
	var hs: Array = _heads(pk)
	var rs: Array = _rows(pk, ["Alpha", "Beta", "Gamma"])
	print("PK_GROUPS C headers=", str(hs.map(func(b): return b.text)), " rows=", str(rs.map(func(b): return b.text)))
	_ok("C no locations keeps the flat list", hs.size() == 0 and rs.size() == 3, str(rs.map(func(b): return b.text)))
	_shot("c_flat")
	var row := _row_with(pk, "Gamma")
	if row == null:
		return
	await _tap(row)
	_ok("C the flat row returns its own index", int(got[0]) == 2, str(got[0]))
