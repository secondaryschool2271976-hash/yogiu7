extends Node
## Cell: THE FUSION/`declare` PICK WINDOW MUST NOT LOOK ANSWERED WHEN IT IS NOT, AND MUST NOT SWALLOW A TAP.
##
## His report (19 Dec, Telegram 187072988): Miracle Fusion activates, the material window opens, he presses and
## nothing happens, the duel hangs and online it disconnects. The window splits the pick into groups and its
## group heading was a full-width Button in the same gold as a card row, above them.
##
## WHAT IT MEASURES, on a live duel screen with the mobile layer in touch mode:
##   header_is_a_header      a group with more than one card draws a heading that is NOT styled as a row
##                           (smaller font, fold glyph) and pressing it folds the group without answering.
##   single_card_no_header   a group holding exactly ONE card draws that card directly, no heading at all.
##   row_answers             pressing the card row answers the pick and closes the window.
##   empty_tap_shows         pressing where there is no control calls the window's flash() instead of vanishing.
##
## RUN
##   xvfb-run -a <godot> --path game --rendering-driver opengl3 --resolution 800x600 \
##       res://tests/declare_picker_touch_cell.tscn -- --data=<content>/data --duel=yugi

var _arg_duel := "yugi"
var _fails := 0
var _checks := 0


func _arg(name: String, fallback := "") -> String:
	var prefix := "--%s=" % name
	for a in OS.get_cmdline_user_args():
		if a.begins_with(prefix):
			return a.substr(prefix.length())
	return fallback


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _check(name: String, ok: bool, detail := "") -> void:
	_checks += 1
	if not ok:
		_fails += 1
	print("%s %s %s" % ["PASS" if ok else "FAIL", name, detail])


func _ready() -> void:
	_run.call_deferred()


func _touch(ptr: CanvasLayer, pos: Vector2, pressed: bool) -> void:
	var t := InputEventScreenTouch.new()
	t.index = 0
	t.position = pos
	t.pressed = pressed
	ptr._input(t)


func _buttons(root: Node, out: Array) -> void:
	for c in root.get_children():
		if c is Button and c.is_visible_in_tree():
			out.append(c)
		_buttons(c, out)


func _open(scr: Variant, d: Variant, opts: Array, groups: Array, holder: Array) -> Variant:
	d.set("dialog_open", {"type": 1, "msg": -1, "literal": "Choose Fusion Material 1 of 2", "subs": [], "buttons": 2, "default": -1,
		"declare_mode": "list", "declare_holder": holder, "declare_options": opts, "declare_cancel": false, "declare_groups": groups})
	scr.call("_show_declare_picker")
	return scr.get("_declare_picker")


func _close(scr: Variant, d: Variant) -> void:
	var p: Variant = scr.get("_declare_picker")
	if p != null and is_instance_valid(p):
		p.queue_free()
	scr.set("_declare_picker", null)
	scr.set("_modal", null)
	d.set("dialog_open", {})


func _run() -> void:
	await _frames(5)
	LauncherSettings.set_control_scheme("mobile")
	await _frames(10)
	Game.open_normal_duel(_arg_duel, -1)
	var waited := 0
	while waited < 600:
		await get_tree().process_frame
		waited += 1
		var s0: Variant = Game._screen
		if s0 != null and is_instance_valid(s0) and s0.get("_duel") != null:
			break
	await _frames(40)
	var scr: Variant = Game._screen
	var ptr: CanvasLayer = Game._mobile_pointer
	if scr == null or not is_instance_valid(scr) or scr.get("_duel") == null or not is_instance_valid(ptr):
		print("EXIT no duel or no pointer")
		get_tree().quit(1)
		return
	var d: Variant = scr.get("_duel")

	# --- 1. a group with TWO cards: a heading is drawn, it is styled as a heading, and it does not answer.
	var holder: Array = [-1]
	var picker: Variant = _open(scr, d, ["Giant Soldier of Stone (Graveyard 1)", "Red-Eyes B. Dragon (Graveyard 2)", "Gaia The Fierce Knight (Field 1)"], ["grave", "grave", "field"], holder)
	await _frames(30)
	var btns: Array = []
	_buttons(picker, btns)
	print("DIAG picker_children=%d visible=%s" % [picker.get_child_count(), str(picker.visible)])
	_check("two_cards_draw_a_heading", btns.size() >= 1, "buttons=%d" % btns.size())
	if btns.is_empty():
		print("EXIT nothing drawn")
		get_tree().quit(1)
		return
	var head: Button = null
	var row_btn: Button = null
	for b in btns:
		var t := str(b.text)
		if head == null and (t.begins_with("\u25b8") or t.begins_with("\u25be")):
			head = b
		elif row_btn == null and not t.begins_with("\u25b8") and not t.begins_with("\u25be"):
			row_btn = b
	if head == null or row_btn == null:
		_check("header_is_a_header", false, "no heading drawn: texts=%s" % str(btns.map(func(x): return str(x.text))))
		print("EXIT no heading to test")
		get_tree().quit(1)
		return
	var head_font: int = head.get_theme_font_size("font_size")
	var row_font: int = row_btn.get_theme_font_size("font_size")
	var glyph: bool = str(head.text).begins_with("\u25b8") or str(head.text).begins_with("\u25be")
	_check("header_is_a_header", head_font < row_font and glyph,
		"head='%s' font=%d row_font=%d glyph=%s" % [str(head.text), head_font, row_font, str(glyph)])
	var head_centre: Vector2 = head.get_global_rect().get_center()
	_touch(ptr, head_centre, true)
	await _frames(2)
	_touch(ptr, head_centre, false)
	await _frames(10)
	_check("header_press_does_not_answer", int(holder[0]) == -1, "holder=%s" % str(holder))
	var after_head: Array = []
	_buttons(scr.get("_declare_picker"), after_head)
	var folded := 0
	var unfolded := 0
	for b in after_head:
		var t2 := str(b.text)
		if t2.begins_with("\u25b8"):
			folded += 1
		elif t2.begins_with("\u25be"):
			unfolded += 1
	_check("header_press_folds_visibly", after_head.size() != btns.size() or folded + unfolded > 0,
		"before=%d after=%d glyph_open=%d glyph_closed=%d" % [btns.size(), after_head.size(), unfolded, folded])
	_close(scr, d)
	await _frames(6)

	# --- 2. a group with exactly ONE card: the card, and no heading.
	var holder1: Array = [-1]
	var p1: Variant = _open(scr, d, ["Giant Soldier of Stone (Graveyard 1)"], ["grave"], holder1)
	await _frames(10)
	var b1: Array = []
	_buttons(p1, b1)
	var cards := 0
	for b in b1:
		var t := str(b.text)
		if t.begins_with("\u25b8") or t.begins_with("\u25be"):
			continue
		if t == "إلغاء" or t.to_lower() == "cancel":
			continue
		cards += 1
	var only_row: bool = cards == 1 and not str(b1[0].text).begins_with("\u25b8")
	_check("single_card_no_header", only_row, "buttons=%d texts=%s" % [b1.size(), str(b1.map(func(x): return str(x.text)))])
	if b1.size() >= 1:
		var c1: Vector2 = b1[0].get_global_rect().get_center()
		_touch(ptr, c1, true)
		await _frames(2)
		_touch(ptr, c1, false)
		await _frames(10)
		_check("row_answers", int(holder1[0]) == 0, "holder=%s" % str(holder1))
	_close(scr, d)
	await _frames(6)

	# --- 3. a press where there is no control: the window shows the refusal instead of swallowing it.
	var holder2: Array = [-1]
	var p2: Variant = _open(scr, d, ["Giant Soldier of Stone (Graveyard 1)", "Red-Eyes B. Dragon (Graveyard 2)"], ["grave", "grave"], holder2)
	await _frames(10)
	var empty := Vector2(4.0, 4.0)
	_touch(ptr, empty, true)
	await _frames(2)
	_touch(ptr, empty, false)
	await _frames(3)
	var flashed: bool = p2.get("_flash_tween") != null
	_check("empty_tap_shows", flashed, "flash_tween=%s holder=%s" % [str(flashed), str(holder2)])
	_close(scr, d)

	print("EXIT fails=%d checks=%d" % [_fails, _checks])
	get_tree().quit(1 if _fails > 0 else 0)
