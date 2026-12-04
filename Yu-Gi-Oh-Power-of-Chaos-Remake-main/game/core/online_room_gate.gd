class_name OnlineRoomGate
extends RefCounted
## Password gate on Joey online rooms: opening a room, joining by room code, joining by IP (online hub and
## online overlay), accepting an invite and challenging a player all ask first. Random matchmaking and the
## LAN screen are not gated here. Yugi / Kaiba online and every offline mode never reach this file.
## The password lives in JOEY_ROOM_PASSWORD only; change it here.

const JOEY_ROOM_PASSWORD := "abdo2271"
const GATED_GAME := "joey"
const PROMPT_NAME := "JoeyRoomPasswordPrompt"
const NOTICE_NAME := "JoeyRoomGateNotice"

## How many password prompts have been shown this run. The duel start never adds one.
static var ask_count := 0


static func is_gated(game_id: String) -> bool:
	return game_id == GATED_GAME


## Exact match. An empty entry never matches.
static func accepts(entered: String) -> bool:
	return entered != "" and entered == JOEY_ROOM_PASSWORD


static func _lang() -> String:
	return Assets.lang if is_instance_valid(Assets) else "e"


static func text_for(key: String) -> String:
	var lang: String = _lang()
	match key:
		"title":
			if lang == "a": return "إنشاء غرفة جوي أونلاين"
			if lang == "s": return "Abrir sala online de Joey"
			return "Open a Joey online room"
		"title_join":
			if lang == "a": return "دخول غرفة جوي أونلاين"
			if lang == "s": return "Entrar a una sala online de Joey"
			return "Enter a Joey online room"
		"refused_join":
			if lang == "a": return "الباسورد غلط. ما دخلتش الغرفة."
			if lang == "s": return "Contraseña incorrecta. No entraste a la sala."
			return "Wrong password. You did not join the room."
		"cancelled_join":
			if lang == "a": return "ما دخلتش الغرفة."
			if lang == "s": return "No entraste a la sala."
			return "You did not join the room."
		"hint":
			if lang == "a": return "الباسورد"
			if lang == "s": return "Contraseña"
			return "Password"
		"ok":
			if lang == "a": return "فتح"
			if lang == "s": return "Abrir"
			return "Open"
		"cancel":
			if lang == "a": return "إلغاء"
			if lang == "s": return "Cancelar"
			return "Cancel"
		"refused":
			if lang == "a": return "الباسورد غلط. الغرفة ما اتفتحتش."
			if lang == "s": return "Contraseña incorrecta. No se abrió la sala."
			return "Wrong password. The room was not opened."
		"cancelled":
			if lang == "a": return "الغرفة ما اتفتحتش."
			if lang == "s": return "No se abrió la sala."
			return "The room was not opened."
	return key


## Calls on_done(ok: bool, message: String) exactly once. Games that are not gated call it at once
## with ok = true and no prompt. Gated: shows the prompt over `host`, which is the caller's node.
## On a wrong or empty password the prompt closes and on_done(false, refusal) runs, so the caller
## only has to skip the room creation and show the message.
## joining = true is the guest side (entering a room); the strings say "join" instead of "open".
static func ask(host: Node, game_id: String, on_done: Callable, joining := false) -> void:
	if not is_gated(game_id):
		on_done.call(true, "")
		return
	ask_count += 1
	var old: Node = host.get_node_or_null(PROMPT_NAME)
	if old != null:
		old.queue_free()
	var layer := CanvasLayer.new()
	layer.name = PROMPT_NAME
	layer.layer = 200
	host.add_child(layer)
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.6)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	layer.add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.add_child(center)
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(380, 0)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.06, 0.09, 0.16, 1.0)
	sb.border_color = Color(0.95, 0.75, 0.2, 1.0)
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(10)
	sb.set_content_margin_all(16)
	panel.add_theme_stylebox_override("panel", sb)
	center.add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	panel.add_child(box)
	var title := Label.new()
	title.text = text_for("title_join" if joining else "title")
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(title)
	var field := LineEdit.new()
	field.name = "PasswordField"
	field.secret = true
	field.placeholder_text = text_for("hint")
	box.add_child(field)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	box.add_child(row)
	var ok_btn := Button.new()
	ok_btn.name = "OkButton"
	ok_btn.text = text_for("ok")
	ok_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(ok_btn)
	var cancel_btn := Button.new()
	cancel_btn.name = "CancelButton"
	cancel_btn.text = text_for("cancel")
	cancel_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(cancel_btn)
	var state := {"done": false}
	var finish := func(ok: bool, message: String) -> void:
		if state["done"]:
			return
		state["done"] = true
		if is_instance_valid(layer):
			layer.queue_free()
		on_done.call(ok, message)
	var submit := func() -> void:
		var entered: String = field.text
		field.text = ""
		if accepts(entered):
			finish.call(true, "")
		else:
			finish.call(false, text_for("refused_join" if joining else "refused"))
	ok_btn.pressed.connect(submit)
	field.text_submitted.connect(func(_t: String) -> void: submit.call())
	cancel_btn.pressed.connect(func() -> void: finish.call(false, text_for("cancelled_join" if joining else "cancelled")))
	field.grab_focus.call_deferred()


## Short on-screen message for callers that have no status line (the global invite popup).
static func show_notice(host: Node, message: String) -> void:
	var old: Node = host.get_node_or_null(NOTICE_NAME)
	if old != null:
		old.queue_free()
	var layer := CanvasLayer.new()
	layer.name = NOTICE_NAME
	layer.layer = 200
	host.add_child(layer)
	var label := Label.new()
	label.text = message
	label.add_theme_color_override("font_color", Color(1.0, 0.52, 0.45))
	label.set_anchors_preset(Control.PRESET_CENTER_TOP)
	label.position = Vector2(20, 24)
	layer.add_child(label)
	host.get_tree().create_timer(4.0).timeout.connect(func() -> void:
		if is_instance_valid(layer):
			layer.queue_free())
