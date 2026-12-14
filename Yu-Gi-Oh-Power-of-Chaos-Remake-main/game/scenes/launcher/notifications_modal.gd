extends CanvasLayer
## The bell's panel: the message list, one message, and the admin editor behind the passcode.
##
## Two things this screen deliberately does NOT do: it never transmits a message, and it holds no
## credential that could. Anything inside the APK is readable by any player, so a client that could
## broadcast would mean any player could broadcast as the owner. The admin view therefore composes
## the exact payload a publisher needs and copies it out; publishing is a separate step outside the
## game (autoload/notifications.gd holds the transport seam).
##
## Views: list -> detail. list -> login -> admin -> editor.

signal closed

const DialogTheme := preload("res://scenes/launcher/dialog_theme.gd")
## Short codes for the language strip: seven full names do not fit on a phone-width panel.
const LANG_LABELS := {"a": "AR", "s": "ES", "e": "EN", "g": "DE", "f": "FR", "i": "IT", "j": "JA"}
const PANEL_WIDTH := 540.0
const TEXT_WIDTH := 460.0

var _backdrop := ColorRect.new()
var _panel := PanelContainer.new()

var _list_page := VBoxContainer.new()
var _list_heading: Label = null
var _list_hint := Label.new()
var _list_box := VBoxContainer.new()
var _list_scroll := ScrollContainer.new()
var _admin_btn := Button.new()
var _list_close_btn: Button = null

var _detail_page := VBoxContainer.new()
var _detail_title := Label.new()
var _detail_meta := Label.new()
var _detail_body := Label.new()
var _detail_scroll := ScrollContainer.new()
var _detail_back_btn: Button = null
var _detail_close_btn: Button = null

var _login_page := VBoxContainer.new()
var _login_heading: Label = null
var _login_hint := Label.new()
var _pass_input := LineEdit.new()
var _pass_btn := Button.new()
var _pass_status := Label.new()
var _login_back_btn: Button = null

var _admin_page := VBoxContainer.new()
var _admin_heading: Label = null
var _admin_hint := Label.new()
var _admin_box := VBoxContainer.new()
var _admin_scroll := ScrollContainer.new()
var _admin_new_btn := Button.new()
var _admin_copy_btn := Button.new()
var _admin_status := Label.new()
var _admin_back_btn: Button = null

var _editor_page := VBoxContainer.new()
var _editor_heading := Label.new()
var _editor_langs := HFlowContainer.new()
var _editor_note := Label.new()
var _title_input := LineEdit.new()
var _body_input := TextEdit.new()
var _editor_save := Button.new()
var _editor_delete := Button.new()
var _editor_cancel_btn: Button = null

var _drafts: Array[Dictionary] = []
var _edit_index := -1
var _edit_lang := "e"
var _delete_armed := false
var _busy := false
var _view := ""


func _ready() -> void:
	layer = 93
	_backdrop.color = Color(0.012, 0.015, 0.045, 0.84)
	_backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_backdrop.mouse_filter = Control.MOUSE_FILTER_STOP
	_backdrop.gui_input.connect(_on_backdrop_input)
	_backdrop.hide()
	add_child(_backdrop)
	_panel.add_theme_stylebox_override("panel", _panel_style())
	_panel.hide()
	add_child(_panel)
	_build_list_page()
	_build_detail_page()
	_build_login_page()
	_build_admin_page()
	_build_editor_page()
	_apply_texts()
	if get_viewport() != null and not get_viewport().size_changed.is_connected(_on_viewport_resized):
		get_viewport().size_changed.connect(_on_viewport_resized)


# --- public ------------------------------------------------------------------

func open_modal() -> void:
	_pass_input.text = ""
	_pass_status.text = ""
	_admin_status.text = ""
	_delete_armed = false
	_drafts = Notifications.drafts()
	# The launcher lets the language change under this layer, so every fixed string is re-read here
	# rather than only in _ready().
	_apply_texts()
	# Opening the list is what clears the dot, so it is cleared BEFORE the rows are built: otherwise
	# the rows keep their "unseen" marks until the next open.
	Notifications.mark_all_seen()
	_refresh_list()
	_backdrop.show()
	_panel.show()
	_show("list")


func is_open() -> bool:
	return _panel.visible


func close_all() -> void:
	if not _panel.visible:
		return
	_backdrop.hide()
	_panel.hide()
	_view = ""
	closed.emit()


func _on_viewport_resized() -> void:
	if _panel.visible:
		_center_panel.call_deferred()


func _on_backdrop_input(event: InputEvent) -> void:
	if not (event is InputEventMouseButton) or not event.pressed:
		return
	if event.button_index != MOUSE_BUTTON_LEFT:
		return
	# The editor and the passcode field are the two places where a stray tap outside the panel would
	# throw away typing, so they do not close on it.
	if _view == "editor" or _view == "login":
		return
	close_all()
	get_viewport().set_input_as_handled()


func _unhandled_input(event: InputEvent) -> void:
	if not _panel.visible:
		return
	if not event.is_action_pressed("ui_cancel"):
		return
	match _view:
		"detail":
			_show("list")
		"login", "admin":
			_show("list")
		"editor":
			# Esc leaves the editor exactly like Cancel does, so the two never disagree about whether
			# what was typed survives.
			_on_editor_cancel()
		_:
			close_all()
	get_viewport().set_input_as_handled()


func _show(view: String) -> void:
	_view = view
	# Re-read on every view change, not only on open: the language can change under this layer while
	# it is up (the launcher follows it live), and a panel half in the old language is a bug.
	_apply_texts()
	_list_page.visible = view == "list"
	_detail_page.visible = view == "detail"
	_login_page.visible = view == "login"
	_admin_page.visible = view == "admin"
	_editor_page.visible = view == "editor"
	_center_panel()
	_center_panel.call_deferred()
	if view == "login":
		_pass_input.grab_focus()


func _center_panel() -> void:
	var vp := get_viewport().get_visible_rect().size
	if vp.x <= 0.0 or vp.y <= 0.0:
		return
	_panel.reset_size()
	var sz := _panel.get_combined_minimum_size()
	sz.x = clampf(sz.x, 300.0, vp.x - 24.0)
	sz.y = clampf(sz.y, 180.0, vp.y - 24.0)
	_panel.size = sz
	_panel.position = Vector2(
		maxf(12.0, (vp.x - sz.x) * 0.5),
		maxf(12.0, (vp.y - sz.y) * 0.5)
	).floor()


# --- the message list --------------------------------------------------------

func _build_list_page() -> void:
	_list_page.add_theme_constant_override("separation", 10)
	_list_page.custom_minimum_size = Vector2(PANEL_WIDTH - 40.0, 0)
	_panel.add_child(_list_page)

	_list_heading = _heading("")
	_list_page.add_child(_list_heading)

	_list_hint.custom_minimum_size = Vector2(TEXT_WIDTH, 0)
	_list_hint.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list_hint.add_theme_font_override("font", Assets.ui_font())
	_list_hint.add_theme_font_size_override("font_size", 13)
	_list_hint.add_theme_color_override("font_color", DialogTheme.CYAN_SOFT)
	_list_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_list_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_list_page.add_child(_list_hint)

	_list_scroll.custom_minimum_size = Vector2(TEXT_WIDTH, 200)
	_list_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_list_page.add_child(_list_scroll)
	_list_box.custom_minimum_size = Vector2(TEXT_WIDTH, 0)
	_list_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list_box.add_theme_constant_override("separation", 8)
	_list_scroll.add_child(_list_box)

	var footer := HBoxContainer.new()
	footer.add_theme_constant_override("separation", 10)
	_list_page.add_child(footer)

	_admin_btn.custom_minimum_size = Vector2(0, 42)
	_admin_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_style_btn(_admin_btn, false)
	_admin_btn.pressed.connect(_on_admin_pressed)
	footer.add_child(_admin_btn)

	var close_btn := Button.new()
	close_btn.custom_minimum_size = Vector2(0, 42)
	close_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_style_btn(close_btn, true)
	close_btn.pressed.connect(close_all)
	footer.add_child(close_btn)
	_list_close_btn = close_btn


func _refresh_list() -> void:
	for child in _list_box.get_children():
		_list_box.remove_child(child)
		child.queue_free()
	var list: Array[Dictionary] = Notifications.messages()
	_list_hint.visible = list.is_empty()
	if list.is_empty():
		if Notifications.state == "error":
			_list_hint.text = _t("تعذر قراءة قائمة الرسائل.", "No se pudo leer la lista.", "The message list could not be read.")
		else:
			_list_hint.text = _t("لا توجد رسائل جديدة.", "No hay mensajes nuevos.", "No messages yet.")
	var rtl: bool = is_instance_valid(Assets) and Assets.lang == "a"
	for i in list.size():
		var msg: Dictionary = list[i]
		var row := Button.new()
		row.custom_minimum_size = Vector2(0, 46)
		row.alignment = HORIZONTAL_ALIGNMENT_RIGHT if rtl else HORIZONTAL_ALIGNMENT_LEFT
		row.clip_text = true
		row.text = ("● " if Notifications.is_unseen(msg) else "") + _row_title(msg)
		_style_btn(row, false)
		row.pressed.connect(_on_row_pressed.bind(i))
		_list_box.add_child(row)


func _row_title(msg: Dictionary) -> String:
	var title := Notifications.text(msg, "title")
	if title != "":
		return title
	var body := Notifications.text(msg, "body")
	return body.substr(0, 64) if body != "" else "?"


func _on_row_pressed(index: int) -> void:
	var list: Array[Dictionary] = Notifications.messages()
	if index < 0 or index >= list.size():
		return
	var msg: Dictionary = list[index]
	_detail_title.text = _row_title(msg)
	var parts: Array[String] = []
	var kind := str(msg.get("kind", "")).strip_edges()
	if kind != "":
		parts.append(kind)
	var created := str(msg.get("created", "")).strip_edges()
	if created.length() >= 10:
		parts.append(created.substr(0, 10))
	_detail_meta.text = " · ".join(parts)
	_detail_body.text = Notifications.text(msg, "body")
	var rtl: bool = is_instance_valid(Assets) and Assets.lang == "a"
	_detail_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT if rtl else HORIZONTAL_ALIGNMENT_CENTER
	_detail_body.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT if rtl else HORIZONTAL_ALIGNMENT_LEFT
	_show("detail")


# --- one message -------------------------------------------------------------

func _build_detail_page() -> void:
	_detail_page.add_theme_constant_override("separation", 10)
	_detail_page.custom_minimum_size = Vector2(PANEL_WIDTH - 40.0, 0)
	_panel.add_child(_detail_page)

	_detail_title.custom_minimum_size = Vector2(TEXT_WIDTH, 0)
	_detail_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_detail_title.add_theme_font_override("font", Assets.ui_font(700))
	_detail_title.add_theme_font_size_override("font_size", 20)
	_detail_title.add_theme_color_override("font_color", DialogTheme.GOLD)
	_detail_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_detail_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_detail_page.add_child(_detail_title)

	_detail_meta.custom_minimum_size = Vector2(TEXT_WIDTH, 0)
	_detail_meta.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_detail_meta.add_theme_font_override("font", Assets.ui_font())
	_detail_meta.add_theme_font_size_override("font_size", 12)
	_detail_meta.add_theme_color_override("font_color", Color(DialogTheme.CYAN_SOFT, 0.8))
	_detail_meta.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_detail_page.add_child(_detail_meta)

	_detail_scroll.custom_minimum_size = Vector2(TEXT_WIDTH, 220)
	_detail_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_detail_page.add_child(_detail_scroll)
	_detail_body.custom_minimum_size = Vector2(TEXT_WIDTH, 0)
	_detail_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_detail_body.add_theme_font_override("font", Assets.ui_font())
	_detail_body.add_theme_font_size_override("font_size", 16)
	_detail_body.add_theme_color_override("font_color", DialogTheme.GOLD_LIGHT)
	_detail_body.add_theme_constant_override("line_spacing", 6)
	_detail_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_detail_scroll.add_child(_detail_body)

	var footer := HBoxContainer.new()
	footer.add_theme_constant_override("separation", 10)
	_detail_page.add_child(footer)

	var back_btn := Button.new()
	back_btn.custom_minimum_size = Vector2(0, 42)
	back_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_style_btn(back_btn, false)
	back_btn.pressed.connect(func() -> void: _show("list"))
	footer.add_child(back_btn)
	_detail_back_btn = back_btn

	var close_btn := Button.new()
	close_btn.custom_minimum_size = Vector2(0, 42)
	close_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_style_btn(close_btn, true)
	close_btn.pressed.connect(close_all)
	footer.add_child(close_btn)
	_detail_close_btn = close_btn


# --- the admin gate ----------------------------------------------------------

func _build_login_page() -> void:
	_login_page.add_theme_constant_override("separation", 12)
	_login_page.custom_minimum_size = Vector2(PANEL_WIDTH - 40.0, 0)
	_panel.add_child(_login_page)

	_login_heading = _heading("")
	_login_page.add_child(_login_heading)
	var hint := _login_hint
	hint.custom_minimum_size = Vector2(TEXT_WIDTH, 0)
	hint.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hint.add_theme_font_override("font", Assets.ui_font())
	hint.add_theme_font_size_override("font_size", 13)
	hint.add_theme_color_override("font_color", DialogTheme.GOLD_LIGHT)
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_login_page.add_child(hint)

	_pass_input.secret = true
	_pass_input.max_length = 64
	_pass_input.custom_minimum_size = Vector2(TEXT_WIDTH, 44)
	_pass_input.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_pass_input.text_submitted.connect(func(_t2: String) -> void: _on_login_pressed())
	_style_input(_pass_input)
	_login_page.add_child(_pass_input)

	_pass_status.custom_minimum_size = Vector2(TEXT_WIDTH, 20)
	_pass_status.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_pass_status.add_theme_font_override("font", Assets.ui_font(700))
	_pass_status.add_theme_font_size_override("font_size", 13)
	_pass_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_pass_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_login_page.add_child(_pass_status)

	var footer := HBoxContainer.new()
	footer.add_theme_constant_override("separation", 10)
	_login_page.add_child(footer)

	var back_btn := Button.new()
	back_btn.custom_minimum_size = Vector2(0, 42)
	back_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_style_btn(back_btn, false)
	back_btn.pressed.connect(func() -> void: _show("list"))
	footer.add_child(back_btn)
	_login_back_btn = back_btn

	_pass_btn.custom_minimum_size = Vector2(0, 42)
	_pass_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_style_btn(_pass_btn, true)
	_pass_btn.pressed.connect(_on_login_pressed)
	footer.add_child(_pass_btn)


func _on_admin_pressed() -> void:
	_pass_status.text = ""
	_show("login")


func _on_login_pressed() -> void:
	if _busy:
		return
	var passcode := _pass_input.text.strip_edges()
	if passcode.is_empty():
		_pass_status.add_theme_color_override("font_color", Color(1.0, 0.45, 0.45))
		_pass_status.text = _t("اكتب كلمة المرور أولاً.", "Escribe la contraseña primero.", "Enter the passcode first.")
		return
	_busy = true
	_pass_btn.disabled = true
	_pass_status.add_theme_color_override("font_color", DialogTheme.CYAN_SOFT)
	_pass_status.text = _t("جاري التحقق…", "Verificando…", "Checking…")
	var res: Dictionary = await Notifications.admin_login(passcode)
	_busy = false
	_pass_btn.disabled = false
	if bool(res.get("ok", false)):
		_pass_input.text = ""
		_pass_status.text = ""
		_drafts = Notifications.drafts()
		_refresh_admin()
		_show("admin")
		return
	_pass_status.add_theme_color_override("font_color", Color(1.0, 0.45, 0.45))
	_pass_status.text = _t("كلمة المرور غير صحيحة.", "Contraseña incorrecta.", "Wrong passcode.")


# --- the admin's messages ----------------------------------------------------

func _build_admin_page() -> void:
	_admin_page.add_theme_constant_override("separation", 10)
	_admin_page.custom_minimum_size = Vector2(PANEL_WIDTH - 40.0, 0)
	_panel.add_child(_admin_page)

	_admin_heading = _heading("")
	_admin_page.add_child(_admin_heading)
	_admin_hint.custom_minimum_size = Vector2(TEXT_WIDTH, 0)
	_admin_hint.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_admin_hint.add_theme_font_override("font", Assets.ui_font())
	_admin_hint.add_theme_font_size_override("font_size", 12)
	_admin_hint.add_theme_color_override("font_color", DialogTheme.CYAN_SOFT)
	_admin_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_admin_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_admin_page.add_child(_admin_hint)

	_admin_scroll.custom_minimum_size = Vector2(TEXT_WIDTH, 150)
	_admin_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_admin_page.add_child(_admin_scroll)
	_admin_box.custom_minimum_size = Vector2(TEXT_WIDTH, 0)
	_admin_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_admin_box.add_theme_constant_override("separation", 8)
	_admin_scroll.add_child(_admin_box)

	_admin_status.custom_minimum_size = Vector2(TEXT_WIDTH, 18)
	_admin_status.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_admin_status.add_theme_font_override("font", Assets.ui_font(700))
	_admin_status.add_theme_font_size_override("font_size", 12)
	_admin_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_admin_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_admin_page.add_child(_admin_status)

	var footer := HBoxContainer.new()
	footer.add_theme_constant_override("separation", 10)
	_admin_page.add_child(footer)

	var back_btn := Button.new()
	back_btn.custom_minimum_size = Vector2(0, 42)
	back_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_style_btn(back_btn, false)
	back_btn.pressed.connect(func() -> void: _show("list"))
	footer.add_child(back_btn)
	_admin_back_btn = back_btn

	_admin_new_btn.custom_minimum_size = Vector2(0, 42)
	_admin_new_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_style_btn(_admin_new_btn, true)
	_admin_new_btn.pressed.connect(_on_new_pressed)
	footer.add_child(_admin_new_btn)

	var footer2 := HBoxContainer.new()
	footer2.add_theme_constant_override("separation", 10)
	_admin_page.add_child(footer2)

	_admin_copy_btn.custom_minimum_size = Vector2(0, 42)
	_admin_copy_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_style_btn(_admin_copy_btn, true, true)
	_admin_copy_btn.pressed.connect(_on_copy_pressed)
	footer2.add_child(_admin_copy_btn)


func _refresh_admin() -> void:
	for child in _admin_box.get_children():
		_admin_box.remove_child(child)
		child.queue_free()
	var total := Notifications.language_codes().size()
	if _drafts.is_empty():
		var empty := Label.new()
		empty.custom_minimum_size = Vector2(TEXT_WIDTH, 0)
		empty.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		empty.add_theme_font_override("font", Assets.ui_font())
		empty.add_theme_font_size_override("font_size", 14)
		empty.add_theme_color_override("font_color", Color(DialogTheme.GOLD_LIGHT, 0.8))
		empty.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		empty.text = _t("مفيش رسائل مكتوبة. ابدأ برسالة جديدة.",
				"No hay mensajes escritos. Empieza con uno nuevo.",
				"No messages written yet. Start with a new one.")
		_admin_box.add_child(empty)
		return
	var rtl: bool = is_instance_valid(Assets) and Assets.lang == "a"
	for i in _drafts.size():
		var msg: Dictionary = _drafts[i]
		var row := Button.new()
		row.custom_minimum_size = Vector2(0, 46)
		row.alignment = HORIZONTAL_ALIGNMENT_RIGHT if rtl else HORIZONTAL_ALIGNMENT_LEFT
		row.clip_text = true
		row.text = "%s · %d/%d" % [_draft_title(msg), Notifications.filled_langs(msg), total]
		_style_btn(row, false)
		row.pressed.connect(_on_draft_pressed.bind(i))
		_admin_box.add_child(row)


func _draft_title(msg: Dictionary) -> String:
	var langs: Dictionary = msg.get("langs", {})
	var order: Array[String] = []
	if is_instance_valid(Assets):
		order.append(Assets.lang)
	for code in ["e", "a"]:
		if not order.has(str(code)):
			order.append(str(code))
	for code in order:
		var entry: Variant = langs.get(code, null)
		if entry is Dictionary:
			var title := str((entry as Dictionary).get("title", "")).strip_edges()
			if title != "":
				return title
	var keys := langs.keys()
	keys.sort()
	for code in keys:
		var entry: Variant = langs.get(str(code), null)
		if entry is Dictionary:
			var title := str((entry as Dictionary).get("title", "")).strip_edges()
			if title != "":
				return title
	return _t("رسالة بدون عنوان", "Mensaje sin título", "Untitled message")


func _on_draft_pressed(index: int) -> void:
	if index < 0 or index >= _drafts.size():
		return
	_edit_index = index
	_delete_armed = false
	_edit_lang = Assets.lang if is_instance_valid(Assets) else "e"
	_refresh_editor()
	_show("editor")


func _on_new_pressed() -> void:
	var stamp := Notifications.now_stamp()
	_drafts.append({
		"id": Notifications.new_message_id(),
		"created": stamp,
		"updated": stamp,
		"kind": "",
		"pinned": false,
		"langs": {},
	})
	Notifications.save_drafts()
	_edit_index = _drafts.size() - 1
	_delete_armed = false
	_edit_lang = Assets.lang if is_instance_valid(Assets) else "e"
	_refresh_editor()
	_show("editor")


func _on_copy_pressed() -> void:
	var payload := Notifications.build_payload()
	DisplayServer.clipboard_set(Notifications.payload_json(payload))
	var list: Array = payload.get("messages", [])
	_admin_status.add_theme_color_override("font_color", DialogTheme.CYAN_SOFT)
	_admin_status.text = _t("تم نسخ %d رسالة. الصقها في مكان النشر.",
			"Copiados %d mensaje(s). Pégalo donde se publica.",
			"Copied %d message(s). Paste it where the list is published.") % list.size()


# --- the editor --------------------------------------------------------------

func _build_editor_page() -> void:
	_editor_page.add_theme_constant_override("separation", 8)
	_editor_page.custom_minimum_size = Vector2(PANEL_WIDTH - 40.0, 0)
	_panel.add_child(_editor_page)

	_editor_heading.custom_minimum_size = Vector2(TEXT_WIDTH, 0)
	_editor_heading.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_editor_heading.add_theme_font_override("font", Assets.ui_font(700))
	_editor_heading.add_theme_font_size_override("font_size", 19)
	_editor_heading.add_theme_color_override("font_color", DialogTheme.GOLD)
	_editor_heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_editor_page.add_child(_editor_heading)

	_editor_langs.custom_minimum_size = Vector2(TEXT_WIDTH, 0)
	_editor_langs.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_editor_langs.add_theme_constant_override("h_separation", 6)
	_editor_langs.add_theme_constant_override("v_separation", 6)
	_editor_page.add_child(_editor_langs)

	_editor_note.custom_minimum_size = Vector2(TEXT_WIDTH, 16)
	_editor_note.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_editor_note.add_theme_font_override("font", Assets.ui_font())
	_editor_note.add_theme_font_size_override("font_size", 12)
	_editor_note.add_theme_color_override("font_color", Color(DialogTheme.CYAN_SOFT, 0.9))
	_editor_note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_editor_page.add_child(_editor_note)

	_title_input.custom_minimum_size = Vector2(TEXT_WIDTH, 42)
	_title_input.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_title_input.max_length = 120
	_style_input(_title_input)
	_editor_page.add_child(_title_input)

	_body_input.custom_minimum_size = Vector2(TEXT_WIDTH, 150)
	_body_input.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_body_input.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	_style_body(_body_input)
	_title_input.text_changed.connect(func(_t2: String) -> void: _update_editor_note())
	_body_input.text_changed.connect(_update_editor_note)
	_editor_page.add_child(_body_input)

	var footer := HBoxContainer.new()
	footer.add_theme_constant_override("separation", 10)
	_editor_page.add_child(footer)

	_editor_delete.custom_minimum_size = Vector2(0, 42)
	_editor_delete.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_style_btn(_editor_delete, false)
	_editor_delete.pressed.connect(_on_delete_pressed)
	footer.add_child(_editor_delete)

	var cancel_btn := Button.new()
	cancel_btn.custom_minimum_size = Vector2(0, 42)
	cancel_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_style_btn(cancel_btn, false)
	cancel_btn.pressed.connect(_on_editor_cancel)
	footer.add_child(cancel_btn)
	_editor_cancel_btn = cancel_btn

	_editor_save.custom_minimum_size = Vector2(0, 42)
	_editor_save.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_style_btn(_editor_save, true)
	_editor_save.pressed.connect(_on_editor_save)
	footer.add_child(_editor_save)


func _refresh_editor() -> void:
	if _edit_index < 0 or _edit_index >= _drafts.size():
		return
	var msg: Dictionary = _drafts[_edit_index]
	_editor_heading.text = _t("تعديل الرسالة", "Editar mensaje", "Edit message")
	_editor_delete.text = _t("حذف", "Borrar", "Delete")
	_editor_delete.add_theme_color_override("font_color", DialogTheme.GOLD_LIGHT)
	for child in _editor_langs.get_children():
		_editor_langs.remove_child(child)
		child.queue_free()
	for code in Notifications.language_codes():
		var btn := Button.new()
		btn.text = str(LANG_LABELS.get(code, code.to_upper()))
		btn.custom_minimum_size = Vector2(52, 34)
		btn.focus_mode = Control.FOCUS_NONE
		_style_btn(btn, code == _edit_lang)
		btn.pressed.connect(_on_lang_pressed.bind(code))
		_editor_langs.add_child(btn)
	var langs: Dictionary = msg.get("langs", {})
	var entry: Variant = langs.get(_edit_lang, null)
	if entry is Dictionary:
		_title_input.text = str((entry as Dictionary).get("title", ""))
		_body_input.text = str((entry as Dictionary).get("body", ""))
	else:
		_title_input.text = ""
		_body_input.text = ""
	_update_editor_note()


## The "AR · 1/7" line: how many of the game's languages this message has text for. It counts what
## is in the fields right now for the language being edited, so it moves as he types instead of
## waiting for a save.
func _update_editor_note() -> void:
	if _edit_index < 0 or _edit_index >= _drafts.size():
		return
	var msg: Dictionary = _drafts[_edit_index]
	var langs: Dictionary = msg.get("langs", {})
	var typed_title := _title_input.text.strip_edges()
	var typed_body := _body_input.text.strip_edges()
	var filled := 0
	var total := 0
	for code in Notifications.language_codes():
		total += 1
		var has := false
		if code == _edit_lang:
			has = typed_title != "" or typed_body != ""
		else:
			var entry: Variant = langs.get(code, null)
			if entry is Dictionary:
				has = (str((entry as Dictionary).get("title", "")).strip_edges() != ""
						or str((entry as Dictionary).get("body", "")).strip_edges() != "")
		if has:
			filled += 1
	var lang_name := _edit_lang
	if is_instance_valid(Assets):
		lang_name = Assets.language_name(_edit_lang)
	_editor_note.text = "%s · %d/%d" % [lang_name, filled, total]


func _on_lang_pressed(code: String) -> void:
	if code == _edit_lang:
		return
	_stash_current_lang()
	_edit_lang = code
	_refresh_editor()


## Keeps what is typed in the fields in the draft in memory, so switching language (or cancelling)
## does not silently throw away the text.
func _stash_current_lang() -> void:
	if _edit_index < 0 or _edit_index >= _drafts.size():
		return
	var msg: Dictionary = _drafts[_edit_index]
	var langs: Dictionary = msg.get("langs", {})
	var title := _title_input.text.strip_edges()
	var body := _body_input.text.strip_edges()
	if title == "" and body == "":
		langs.erase(_edit_lang)
	else:
		langs[_edit_lang] = {"title": title, "body": body}
	msg["langs"] = langs
	_drafts[_edit_index] = msg


func _on_editor_save() -> void:
	if _edit_index < 0 or _edit_index >= _drafts.size():
		return
	_stash_current_lang()
	var msg: Dictionary = _drafts[_edit_index]
	msg["updated"] = Notifications.now_stamp()
	_drafts[_edit_index] = msg
	Notifications.save_drafts()
	_refresh_admin()
	_admin_status.add_theme_color_override("font_color", DialogTheme.CYAN_SOFT)
	_admin_status.text = _t("اتحفظت في المسودة على جهازك.", "Guardado en el borrador.", "Saved to the draft on this device.")
	_show("admin")


func _on_editor_cancel() -> void:
	# Cancelling really cancels: the drafts are re-read from disk, so a half-typed message (or a
	# language switch he made and then walked away from) is not left sitting in memory looking saved.
	Notifications.load_drafts()
	_drafts = Notifications.drafts()
	_refresh_admin()
	_show("admin")


func _on_delete_pressed() -> void:
	if _edit_index < 0 or _edit_index >= _drafts.size():
		return
	if not _delete_armed:
		_delete_armed = true
		_editor_delete.text = _t("اضغط مرة تانية للتأكيد", "Pulsa otra vez para confirmar", "Tap again to confirm")
		_editor_delete.add_theme_color_override("font_color", Color(1.0, 0.45, 0.45))
		return
	_drafts.remove_at(_edit_index)
	_edit_index = -1
	_delete_armed = false
	Notifications.save_drafts()
	_refresh_admin()
	_admin_status.add_theme_color_override("font_color", Color(1.0, 0.45, 0.45))
	_admin_status.text = _t("اتحذفت من المسودة.", "Borrado del borrador.", "Deleted from the draft.")
	_show("admin")


# --- look --------------------------------------------------------------------

## Every fixed string in the panel, in one place, re-read on each open: the launcher can change the
## language while this layer exists, and a panel stuck in the old language is a bug nobody reports.
## Message text is not here - it comes from the payload, per language.
func _apply_texts() -> void:
	_list_heading.text = _t("الإشعارات", "Notificaciones", "Notifications")
	_admin_btn.text = _t("المسؤول", "Administrador", "Admin")
	if _list_close_btn != null:
		_list_close_btn.text = _t("إغلاق", "Cerrar", "Close")
	if _detail_back_btn != null:
		_detail_back_btn.text = _t("رجوع", "Volver", "Back")
	if _detail_close_btn != null:
		_detail_close_btn.text = _t("إغلاق", "Cerrar", "Close")
	_login_heading.text = _t("دخول المسؤول", "Acceso del administrador", "Admin access")
	_login_hint.text = _t("اكتب كلمة مرور المسؤول مرة واحدة في كل تشغيل.",
			"Escribe la contraseña del administrador una vez por sesión.",
			"Enter the admin passcode once per session.")
	_pass_btn.text = _t("دخول", "Entrar", "Enter")
	if _login_back_btn != null:
		_login_back_btn.text = _t("رجوع", "Volver", "Back")
	_admin_heading.text = _t("رسائل المسؤول", "Mensajes del administrador", "Admin messages")
	_admin_hint.text = _t("ما تكتبه هنا مسودة على جهازك. زر النسخ يطلع لك الرسائل جاهزة للنشر، والنشر نفسه خطوة تانية برة اللعبة.",
			"Lo que escribes aquí es un borrador en tu dispositivo. Copiar saca los mensajes listos para publicar; publicar es un paso aparte, fuera del juego.",
			"What you write here is a draft on your device. Copy gives you the messages ready to publish; publishing itself is a separate step outside the game.")
	_admin_new_btn.text = _t("رسالة جديدة", "Nuevo mensaje", "New message")
	_admin_copy_btn.text = _t("نسخ الرسائل للنشر", "Copiar para publicar", "Copy for publishing")
	if _admin_back_btn != null:
		_admin_back_btn.text = _t("رجوع", "Volver", "Back")
	_editor_heading.text = _t("تعديل الرسالة", "Editar mensaje", "Edit message")
	_title_input.placeholder_text = _t("العنوان", "Título", "Title")
	_editor_delete.text = _t("حذف", "Borrar", "Delete")
	if _editor_cancel_btn != null:
		_editor_cancel_btn.text = _t("إلغاء", "Cancelar", "Cancel")
	_editor_save.text = _t("حفظ", "Guardar", "Save")


func _heading(text: String) -> Label:
	var label := Label.new()
	label.custom_minimum_size = Vector2(TEXT_WIDTH, 0)
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	label.add_theme_font_override("font", Assets.ui_font(700))
	label.add_theme_font_size_override("font_size", 22)
	label.add_theme_color_override("font_color", DialogTheme.GOLD)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.text = text
	return label


func _panel_style() -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = Color(0.048, 0.058, 0.128, 0.98)
	box.border_color = DialogTheme.CYAN.lerp(DialogTheme.GOLD, 0.55)
	box.set_border_width_all(2)
	box.set_corner_radius_all(14)
	box.shadow_color = Color(0, 0, 0, 0.72)
	box.shadow_size = 24
	box.set_content_margin_all(20)
	return box


func _style_btn(btn: Button, primary := false, accent_gold := false) -> void:
	btn.focus_mode = Control.FOCUS_NONE
	btn.add_theme_font_override("font", Assets.ui_font(700))
	btn.add_theme_font_size_override("font_size", 14)
	btn.add_theme_color_override("font_color", Color.WHITE if primary else DialogTheme.GOLD_LIGHT)
	btn.add_theme_color_override("font_hover_color", Color.WHITE)
	btn.add_theme_color_override("font_disabled_color", Color(0.7, 0.75, 0.85, 0.45))
	for state: String in ["normal", "hover", "pressed", "disabled"]:
		var box := StyleBoxFlat.new()
		if primary:
			if accent_gold:
				box.bg_color = Color(0.32, 0.14, 0.44, 0.98) if state == "normal" else (Color(0.42, 0.20, 0.56, 1.0) if state in ["hover", "pressed"] else Color(0.14, 0.10, 0.22, 0.7))
			else:
				box.bg_color = Color(0.11, 0.38, 0.54, 0.98) if state == "normal" else (Color(0.16, 0.50, 0.70, 1.0) if state in ["hover", "pressed"] else Color(0.10, 0.14, 0.24, 0.7))
			box.border_color = DialogTheme.GOLD if state != "disabled" else Color(DialogTheme.GOLD, 0.25)
		else:
			box.bg_color = DialogTheme.SURFACE_HOVER if state in ["hover", "pressed"] else DialogTheme.SURFACE
			box.border_color = Color(DialogTheme.CYAN, 0.48) if state == "normal" else (DialogTheme.GOLD if state != "disabled" else Color(DialogTheme.CYAN, 0.2))
		box.set_border_width_all(2 if primary else 1)
		box.set_corner_radius_all(8)
		box.content_margin_left = 14
		box.content_margin_right = 14
		box.content_margin_top = 8
		box.content_margin_bottom = 8
		btn.add_theme_stylebox_override(state, box)


func _style_input(le: LineEdit) -> void:
	le.add_theme_font_override("font", Assets.ui_font(700))
	le.add_theme_font_size_override("font_size", 16)
	le.add_theme_color_override("font_color", Color.WHITE)
	le.add_theme_color_override("font_placeholder_color", Color(0.65, 0.75, 0.90, 0.55))
	var box := StyleBoxFlat.new()
	box.bg_color = Color(0.03, 0.036, 0.085, 0.98)
	box.border_color = DialogTheme.CYAN
	box.set_border_width_all(1)
	box.set_corner_radius_all(8)
	box.content_margin_left = 12
	box.content_margin_right = 12
	box.content_margin_top = 8
	box.content_margin_bottom = 8
	le.add_theme_stylebox_override("normal", box)
	le.add_theme_stylebox_override("focus", box)


func _style_body(te: TextEdit) -> void:
	te.add_theme_font_override("font", Assets.ui_font())
	te.add_theme_font_size_override("font_size", 15)
	te.add_theme_color_override("font_color", Color.WHITE)
	te.add_theme_color_override("font_placeholder_color", Color(0.65, 0.75, 0.90, 0.55))
	te.add_theme_color_override("caret_color", DialogTheme.CYAN)
	var box := StyleBoxFlat.new()
	box.bg_color = Color(0.03, 0.036, 0.085, 0.98)
	box.border_color = DialogTheme.CYAN
	box.set_border_width_all(1)
	box.set_corner_radius_all(8)
	box.content_margin_left = 10
	box.content_margin_right = 10
	box.content_margin_top = 8
	box.content_margin_bottom = 8
	te.add_theme_stylebox_override("normal", box)
	te.add_theme_stylebox_override("focus", box)


func _t(ar: String, es: String, en: String) -> String:
	var lang: String = Assets.lang if is_instance_valid(Assets) else "e"
	if lang == "a":
		return ar
	return es if lang == "s" else en
