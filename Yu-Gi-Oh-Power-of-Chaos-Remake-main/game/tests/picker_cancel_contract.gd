extends Node
## Cell: the card-list picker's bottom button must CANCEL, never pick a row.
##
## The player opens the list to choose a card, decides not to, and presses the bottom button. Until this
## cell was written that button was "Auto-select" (اختيار تلقائي) and handed back -1, which normal_duel
## turned into "row 0, Yes": backing out of a list took the first card. It is the button the shipped
## build 1.5.7 draws - the string "Auto-select" is in the APK's card_name_picker.gdc.
##
## This cell presses the picker's own buttons and reads what it hands back. It needs no data pack and no
## duel: the picker is a plain Control screen. One picker per press, because a press frees the picker.
##
##   PASS requires all four:
##     1. a MANDATORY list offers a Cancel button at all   (before the fix: no such button existed)
##     2. every bottom button hands back a NEGATIVE value  (never a row index)
##     3. pressing row 0 still hands back 0                (control: the picker can still pick)
##     4. mode "type" still offers Cancel                  (regression: it always did)
##
##  xvfb-run -a Godot --path game res://tests/picker_cancel_contract.tscn
## Exit 0 = PASS, 1 = FAIL.

const OPTS := ["Alpha", "Beta"]
var _fails := 0

func _all_buttons(n: Node) -> Array:
	var out: Array = []
	for c in n.get_children():
		if c is Button:
			out.append(c)
		out.append_array(_all_buttons(c))
	return out

## Builds one picker, reports every button's text, presses ONE of them (index into the button list,
## rows first in tree order) and returns {"texts": [...], "pressed": text, "val": value or 99}.
func _press(mode: String, cancelable: bool, options: Array, which: String) -> Dictionary:
	var got: Array = []
	var picker: CanvasLayer = preload("res://scenes/duel/card_name_picker.gd").new()
	add_child(picker)
	picker.call("setup", mode, "اختر بطاقة", func(v: int) -> void: got.append(v), options, cancelable)
	await get_tree().process_frame
	await get_tree().process_frame
	var list: Node = picker.get("_list")
	var rows: Array = []
	var bottom: Array = []
	for b: Button in _all_buttons(picker):
		if b.get_parent() == list:
			rows.append(b)
		else:
			bottom.append(b)
	var texts := []
	for b: Button in rows:
		texts.append("row:" + b.text)
	for b: Button in bottom:
		texts.append("bottom:" + b.text)
	var target: Button = null
	if which == "row0":
		target = rows[0] if rows.size() > 0 else null
	elif which.begins_with("bottom:"):
		for b: Button in bottom:
			if b.text == which.substr(7):
				target = b
				break
	var pressed := target.text if target != null else "<none>"
	if target != null:
		target.emit_signal("pressed")
		await get_tree().process_frame
	var val: int = int(got[0]) if got.size() > 0 else 99
	if is_instance_valid(picker):
		picker.queue_free()
	await get_tree().process_frame
	return {"texts": texts, "pressed": pressed, "val": val}

func _check(ok: bool, label: String, detail: String) -> void:
	print("  %s %s %s" % ["OK  " if ok else "FAIL", label, detail])
	if not ok:
		_fails += 1

## A picture of the window the player sees, so the label can be read and not only counted.
func _shot_picker(name: String) -> void:
	var picker: CanvasLayer = preload("res://scenes/duel/card_name_picker.gd").new()
	add_child(picker)
	picker.call("setup", "list", "اختر البطاقة التي ستتخلص منها", func(_v: int) -> void: pass, OPTS, false)
	await get_tree().process_frame
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	DirAccess.make_dir_recursive_absolute("/tmp/picker_shot")
	var p := "/tmp/picker_shot/%s.png" % name
	img.save_png(p)
	print("SHOT ", p, " size=", str(img.get_size()))
	picker.queue_free()
	await get_tree().process_frame

func _ready() -> void:
	Assets.lang = "a"
	await _shot_picker("mandatory")
	# One press per picker: pressing anything frees it, so every measurement builds its own.
	var m_cancel: Dictionary = await _press("list", false, OPTS, "bottom:إلغاء")
	var m_auto: Dictionary = await _press("list", false, OPTS, "bottom:اختيار تلقائي")
	var m_row0: Dictionary = await _press("list", false, OPTS, "row0")
	var o_cancel: Dictionary = await _press("list", true, OPTS, "bottom:إلغاء")
	var t_cancel: Dictionary = await _press("type", false, [], "bottom:إلغاء")
	print("PICKER_CELL mandatory buttons=", str(m_cancel["texts"]))
	print("PICKER_CELL optional  buttons=", str(o_cancel["texts"]))
	print("PICKER_CELL type      buttons=", str(t_cancel["texts"]))
	# 1. A mandatory list must offer a way out that is not a pick.
	_check(m_cancel["pressed"] == "إلغاء", "mandatory_list_offers_cancel",
		"pressed=%s val=%d buttons=%s" % [m_cancel["pressed"], m_cancel["val"], str(m_cancel["texts"])])
	# 2. No bottom button of any list may hand back a row index.
	_check(m_cancel["val"] < 0, "mandatory_cancel_is_not_a_row", "%d" % m_cancel["val"])
	_check(o_cancel["val"] < 0, "optional_cancel_is_not_a_row", "%d" % o_cancel["val"])
	if m_auto["pressed"] != "<none>":
		_check(m_auto["val"] < 0, "auto_select_button_is_not_a_row", "%d" % m_auto["val"])
	else:
		print("  (no auto-select button: the label is gone, nothing to press)")
	# 3. Control: a row still hands back its own index.
	_check(m_row0["pressed"] == "Alpha" and m_row0["val"] == 0, "row_press_still_picks",
		"pressed=%s val=%d" % [m_row0["pressed"], m_row0["val"]])
	# 4. Regression: the type picker keeps its Cancel.
	_check(t_cancel["pressed"] == "إلغاء" and t_cancel["val"] < 0, "type_picker_keeps_cancel",
		"pressed=%s val=%d" % [t_cancel["pressed"], t_cancel["val"]])
	print("PICKER_CELL fails=%d verdict=%s" % [_fails, "PASS" if _fails == 0 else "FAIL"])
	get_tree().quit(0 if _fails == 0 else 1)
