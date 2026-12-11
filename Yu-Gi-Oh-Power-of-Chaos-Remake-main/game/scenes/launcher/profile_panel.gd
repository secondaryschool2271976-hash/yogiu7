extends CanvasLayer
## Profile menu opened from the avatar in the main menu's top bar.
##
## Two jobs: pick the avatar (eight built-in icons drawn in code, or a picture from the device),
## and switch accounts. The avatar in the bar belongs to launcher.gd; this layer only edits it and
## asks for a sign-in or sign-out, so the bar stays the one owner of its own control.
##
## Account switching is not cosmetic: see core/account_switcher.gd for why the local save has to be
## swapped per account before the first server sync of the session.

signal avatar_changed
signal login_requested
signal logout_requested
signal account_switched(player_id: String)

const DialogTheme := preload("res://scenes/launcher/dialog_theme.gd")
const ProfileAvatar := preload("res://scenes/launcher/profile_avatar.gd")
const ProfileStore := preload("res://core/profile_store.gd")
const AccountSwitcher := preload("res://core/account_switcher.gd")

const GOLD := DialogTheme.GOLD
const GOLD_LIGHT := DialogTheme.GOLD_LIGHT
const CYAN := DialogTheme.CYAN
const CYAN_SOFT := DialogTheme.CYAN_SOFT

var _panel: PanelContainer = null
var _title: Label = null
var _big_avatar: ProfileAvatar = null
## Same dot the top bar carries, on the avatar this panel shows. The panel is the one place the
## answer can be changed, so the state it changes has to be visible where the change is made.
var _avatar_state_dot: Panel = null
var _name_label: Label = null
var _id_label: Label = null
var _state_label: Label = null
var _icons_title: Label = null
var _icon_row: HFlowContainer = null
var _device_btn: Button = null
var _icon_cells: Array = []
var _account_title: Label = null
var _account_box: VBoxContainer = null
var _login_btn: Button = null
var _logout_btn: Button = null
var _adopt_btn: Button = null
var _status: Label = null
var _close_btn: Button = null
var _file_dialog: FileDialog = null
var _busy := false
var _adopted := false


func _ready() -> void:
	layer = 97
	visible = false
	_build_ui()
	if is_instance_valid(Online) and not Online.session_changed.is_connected(_refresh_state_dot):
		Online.session_changed.connect(_refresh_state_dot)


func _exit_tree() -> void:
	if is_instance_valid(Online) and Online.session_changed.is_connected(_refresh_state_dot):
		Online.session_changed.disconnect(_refresh_state_dot)


func is_open() -> bool:
	return visible


func open_panel() -> void:
	refresh()
	visible = true


func close_panel() -> void:
	visible = false


## One flag, one colour rule: green when other players may send challenges, red when they may not.
## One flag, one colour: this reads Online.play_online_this_session, the same value the row's
## button sets and the top-bar dot shows, so the three cannot disagree.
func _refresh_state_dot() -> void:
	if not is_instance_valid(_avatar_state_dot):
		return
	var available: bool = is_instance_valid(Online) and Online.play_online_this_session
	var dot_style := StyleBoxFlat.new()
	dot_style.bg_color = Color(0.45, 1.0, 0.60) if available else Color(1.0, 0.34, 0.34)
	dot_style.border_color = Color(0.03, 0.04, 0.09)
	dot_style.set_border_width_all(2)
	dot_style.set_corner_radius_all(7)
	_avatar_state_dot.add_theme_stylebox_override("panel", dot_style)


func _refresh_online_row(lbl: Label, btn: Button) -> void:
	var on: bool = is_instance_valid(Online) and Online.play_online_this_session
	btn.text = _t("online_on") if on else _t("online_off")
	var col: Color = Color(0.45, 1.0, 0.60) if on else Color(1.0, 0.34, 0.34)
	btn.add_theme_color_override("font_color", col)
	lbl.add_theme_color_override("font_color", col)


func _t(key: String) -> String:
	var lang: String = Assets.lang if is_instance_valid(Assets) else "e"
	var table := {
		"title": {"a": "الملف الشخصي", "s": "Perfil", "e": "Profile"},
		"avatar": {"a": "الأيقونة", "s": "Icono", "e": "Avatar"},
		"online_row": {"a": "اللعب أونلاين", "s": "Jugar online", "e": "Play online"},
		"online_on": {"a": "مفعول", "s": "Activado", "e": "On"},
		"online_off": {"a": "مقفول", "s": "Desactivado", "e": "Off"},
		"from_device": {"a": "من الجهاز", "s": "Del dispositivo", "e": "From device"},
		"account": {"a": "الحساب", "s": "Cuenta", "e": "Account"},
		"current": {"a": "الحالي", "s": "Actual", "e": "Current"},
		"switch": {"a": "تبديل", "s": "Cambiar", "e": "Switch"},
		"sign_in_other": {"a": "تسجيل الدخول بحساب آخر", "s": "Entrar con otra cuenta", "e": "Sign in with another account"},
		"sign_out": {"a": "تسجيل الخروج", "s": "Cerrar sesión", "e": "Sign out"},
		"sign_in": {"a": "تسجيل الدخول", "s": "Iniciar sesión", "e": "Sign in"},
		"guest": {"a": "زائر", "s": "Invitado", "e": "Guest"},
		"google": {"a": "جوجل", "s": "Google", "e": "Google"},
		"account_name": {"a": "حساب باسم مستخدم", "s": "Cuenta con usuario", "e": "Username account"},
		"signed_out": {"a": "غير مسجل الدخول", "s": "Sin sesión", "e": "Not signed in"},
		"no_accounts": {"a": "لا توجد حسابات محفوظة", "s": "No hay cuentas guardadas", "e": "No saved accounts"},
		"device": {"a": "هذا الجهاز (بدون حساب)", "s": "Este dispositivo (sin cuenta)", "e": "This device (no account)"},
		"image_failed": {"a": "تعذر تحميل الصورة", "s": "No se pudo cargar la imagen", "e": "Could not load that image"},
		"image_saved": {"a": "تم تغيير الأيقونة", "s": "Icono cambiado", "e": "Avatar changed"},
		"image_heic": {"a": "هذه الصورة بصيغة HEIC/AVIF ولا يمكن فتحها هنا. اختر صورة PNG أو JPG", "s": "Esa foto es HEIC/AVIF y aquí no se puede abrir. Elige una PNG o JPG", "e": "That photo is HEIC/AVIF and cannot be opened here. Pick a PNG or JPG"},
		"image_unwritable": {"a": "تعذر حفظ الأيقونة على هذا الجهاز", "s": "No se pudo guardar el icono en este dispositivo", "e": "Could not save the avatar on this device"},
		"switching": {"a": "جاري التبديل…", "s": "Cambiando…", "e": "Switching…"},
		"expired": {"a": "انتهت جلسة هذا الحساب، سجل الدخول من جديد", "s": "Esa sesión caducó, entra de nuevo", "e": "That session expired, sign in again"},
		"switch_failed": {"a": "تعذر التبديل الآن", "s": "No se pudo cambiar ahora", "e": "Could not switch right now"},
		"adopt": {"a": "انقل مجموعة هذا الجهاز إلى هذا الحساب", "s": "Mover las cartas de este dispositivo a esta cuenta", "e": "Move this device's cards into this account"},
		"adopted": {"a": "تم نقل %d بطاقة", "s": "%d cartas movidas", "e": "Moved %d cards"},
		"nothing_to_adopt": {"a": "لا توجد بطاقات على الجهاز", "s": "No hay cartas en el dispositivo", "e": "No cards on this device"},
	}
	var row: Dictionary = table.get(key, {})
	return str(row.get(lang, row.get("e", key)))


func _build_ui() -> void:
	var dim := ColorRect.new()
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.01, 0.015, 0.04, 0.80)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	dim.gui_input.connect(func(ev: InputEvent) -> void:
		if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
			close_panel())
	add_child(dim)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center)

	_panel = PanelContainer.new()
	_panel.custom_minimum_size = Vector2(600, 0)
	_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	var pstyle := StyleBoxFlat.new()
	pstyle.bg_color = DialogTheme.BACKGROUND
	pstyle.border_color = GOLD
	pstyle.set_border_width_all(2)
	pstyle.set_corner_radius_all(14)
	pstyle.set_content_margin_all(16)
	pstyle.shadow_color = Color(0, 0, 0, 0.72)
	pstyle.shadow_size = 20
	_panel.add_theme_stylebox_override("panel", pstyle)
	center.add_child(_panel)

	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 10)
	_panel.add_child(root)

	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 8)
	root.add_child(header)

	_title = Label.new()
	_title.text = _t("title")
	_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_title.add_theme_font_override("font", Assets.ui_font(700))
	_title.add_theme_font_size_override("font_size", 19)
	_title.add_theme_color_override("font_color", GOLD)
	header.add_child(_title)

	_close_btn = Button.new()
	_close_btn.text = "✕"
	_close_btn.custom_minimum_size = Vector2(44, 44)
	_close_btn.focus_mode = Control.FOCUS_NONE
	_style_button(_close_btn, false)
	_close_btn.pressed.connect(close_panel)
	header.add_child(_close_btn)

	# Who is signed in
	var ident := HBoxContainer.new()
	ident.add_theme_constant_override("separation", 12)
	root.add_child(ident)

	_big_avatar = ProfileAvatar.new()
	_big_avatar.custom_minimum_size = Vector2(64, 64)
	_big_avatar.show_ring = true
	ident.add_child(_big_avatar)
	_avatar_state_dot = Panel.new()
	_avatar_state_dot.custom_minimum_size = Vector2(13, 13)
	_avatar_state_dot.size = Vector2(13, 13)
	_avatar_state_dot.position = Vector2(-2, -2)
	_avatar_state_dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_big_avatar.add_child(_avatar_state_dot)
	_refresh_state_dot()

	var ident_text := VBoxContainer.new()
	ident_text.add_theme_constant_override("separation", 2)
	ident_text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ident.add_child(ident_text)

	_name_label = Label.new()
	_name_label.add_theme_font_override("font", Assets.ui_font(700))
	_name_label.add_theme_font_size_override("font_size", 17)
	_name_label.add_theme_color_override("font_color", GOLD_LIGHT)
	ident_text.add_child(_name_label)

	_id_label = Label.new()
	_id_label.add_theme_font_override("font", Assets.ui_font())
	_id_label.add_theme_font_size_override("font_size", 12)
	_id_label.add_theme_color_override("font_color", CYAN_SOFT)
	ident_text.add_child(_id_label)

	_state_label = Label.new()
	_state_label.add_theme_font_override("font", Assets.ui_font())
	_state_label.add_theme_font_size_override("font_size", 11)
	_state_label.add_theme_color_override("font_color", Color(GOLD_LIGHT, 0.72))
	ident_text.add_child(_state_label)

	# The answer to "do you play online", changeable here at any time - not only at first run and
	# not only by restarting. It calls the same setter the top-bar chip calls, so the chip, this row
	# and the dot on the avatar all read one flag and cannot disagree.
	var online_row := HBoxContainer.new()
	online_row.add_theme_constant_override("separation", 8)
	root.add_child(online_row)
	var online_lbl := Label.new()
	online_lbl.text = _t("online_row")
	online_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	online_lbl.add_theme_font_size_override("font_size", 14)
	online_row.add_child(online_lbl)
	var online_btn := Button.new()
	online_btn.custom_minimum_size = Vector2(104, 34)
	online_btn.add_theme_font_override("font", Assets.ui_font(700))
	online_btn.add_theme_font_size_override("font_size", 13)
	# It has to read as a control, not a coloured label: a bordered field the size of a button, the
	# same shape the panel's other buttons have, so being asked to press it is not a guess.
	var btn_style := StyleBoxFlat.new()
	btn_style.bg_color = Color(0.07, 0.09, 0.19, 0.96)
	btn_style.border_color = Color(GOLD_LIGHT, 0.75)
	btn_style.set_border_width_all(1)
	btn_style.set_corner_radius_all(8)
	btn_style.set_content_margin_all(6)
	for state: String in ["normal", "hover", "pressed", "focus", "disabled"]:
		online_btn.add_theme_stylebox_override(state, btn_style)
	online_btn.pressed.connect(func() -> void:
		Online.set_online_available(not Online.play_online_this_session)
		_refresh_online_row(online_lbl, online_btn))
	online_row.add_child(online_btn)
	_refresh_online_row(online_lbl, online_btn)

	# Avatar picker
	_icons_title = Label.new()
	_icons_title.text = _t("avatar")
	_icons_title.add_theme_font_override("font", Assets.ui_font(700))
	_icons_title.add_theme_font_size_override("font_size", 14)
	_icons_title.add_theme_color_override("font_color", GOLD_LIGHT)
	root.add_child(_icons_title)

	_icon_row = HFlowContainer.new()
	_icon_row.add_theme_constant_override("h_separation", 8)
	_icon_row.add_theme_constant_override("v_separation", 8)
	root.add_child(_icon_row)

	_icon_cells.clear()
	for i in ProfileStore.PRESET_COUNT:
		var cell := ProfileAvatar.new()
		cell.custom_minimum_size = Vector2(46, 46)
		cell.preview(i)
		cell.pressed.connect(_on_pick_preset.bind(i))
		_icon_row.add_child(cell)
		_icon_cells.append(cell)

	_device_btn = Button.new()
	_device_btn.text = _t("from_device")
	_device_btn.custom_minimum_size = Vector2(120, 46)
	_device_btn.focus_mode = Control.FOCUS_NONE
	_device_btn.add_theme_font_override("font", Assets.ui_font(700))
	_device_btn.add_theme_font_size_override("font_size", 12)
	_style_button(_device_btn, true)
	_device_btn.pressed.connect(_open_file_dialog)
	_icon_row.add_child(_device_btn)

	# Accounts
	_account_title = Label.new()
	_account_title.text = _t("account")
	_account_title.add_theme_font_override("font", Assets.ui_font(700))
	_account_title.add_theme_font_size_override("font_size", 14)
	_account_title.add_theme_color_override("font_color", GOLD_LIGHT)
	root.add_child(_account_title)

	_account_box = VBoxContainer.new()
	_account_box.add_theme_constant_override("separation", 6)
	root.add_child(_account_box)

	_adopt_btn = Button.new()
	_adopt_btn.text = _t("adopt")
	_adopt_btn.custom_minimum_size = Vector2(0, 44)
	_adopt_btn.focus_mode = Control.FOCUS_NONE
	_adopt_btn.add_theme_font_override("font", Assets.ui_font(700))
	_adopt_btn.add_theme_font_size_override("font_size", 12)
	_style_button(_adopt_btn, true)
	_adopt_btn.pressed.connect(_on_adopt_device_cards)
	root.add_child(_adopt_btn)

	var footer := HBoxContainer.new()
	footer.add_theme_constant_override("separation", 8)
	root.add_child(footer)

	_login_btn = Button.new()
	_login_btn.text = _t("sign_in_other")
	_login_btn.custom_minimum_size = Vector2(0, 44)
	_login_btn.focus_mode = Control.FOCUS_NONE
	_login_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_login_btn.add_theme_font_override("font", Assets.ui_font(700))
	_login_btn.add_theme_font_size_override("font_size", 13)
	_style_button(_login_btn, true)
	_login_btn.pressed.connect(func() -> void:
		close_panel()
		login_requested.emit())
	footer.add_child(_login_btn)

	_logout_btn = Button.new()
	_logout_btn.text = _t("sign_out")
	_logout_btn.custom_minimum_size = Vector2(0, 44)
	_logout_btn.focus_mode = Control.FOCUS_NONE
	_logout_btn.add_theme_font_override("font", Assets.ui_font(700))
	_logout_btn.add_theme_font_size_override("font_size", 13)
	_style_button(_logout_btn, false)
	_logout_btn.pressed.connect(_on_sign_out)
	footer.add_child(_logout_btn)

	_status = Label.new()
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_status.add_theme_font_override("font", Assets.ui_font())
	_status.add_theme_font_size_override("font_size", 12)
	_status.add_theme_color_override("font_color", CYAN_SOFT)
	root.add_child(_status)

	_file_dialog = FileDialog.new()
	_file_dialog.file_mode = FileDialog.FILE_MODE_OPEN_FILE
	_file_dialog.access = FileDialog.ACCESS_FILESYSTEM
	_file_dialog.use_native_dialog = true
	_file_dialog.size = Vector2i(640, 460)
	_file_dialog.filters = PackedStringArray([
		"*.png,*.jpg,*.jpeg,*.webp,*.bmp,*.tga;Images;image/*",
		"*.*;All Files;*/*"
	])
	_file_dialog.file_selected.connect(_on_image_selected)
	add_child(_file_dialog)


func _style_button(btn: Button, accent_gold: bool) -> void:
	for state: String in ["normal", "hover", "pressed", "focus"]:
		var box := StyleBoxFlat.new()
		box.bg_color = Color(0.14, 0.24, 0.42, 0.98) if accent_gold and state == "normal" else (DialogTheme.SURFACE_HOVER if state != "normal" else DialogTheme.SURFACE)
		box.border_color = GOLD if (accent_gold or state != "normal") else Color(CYAN, 0.45)
		box.set_border_width_all(2 if accent_gold else 1)
		box.set_corner_radius_all(9)
		box.content_margin_left = 10
		box.content_margin_right = 10
		box.content_margin_top = 5
		box.content_margin_bottom = 5
		btn.add_theme_stylebox_override(state, box)


## The profile the panel is editing: the account when signed in, the device otherwise.
func _key() -> String:
	return Online.player_id if is_instance_valid(Online) and Online.is_logged_in() else ""


func refresh() -> void:
	if _name_label == null:
		return
	_status.text = ""
	# Arabic reads right to left: the panel's rows follow the same direction as its text.
	_panel.layout_direction = Control.LAYOUT_DIRECTION_RTL if Assets.lang == "a" else Control.LAYOUT_DIRECTION_INHERITED
	var signed_in: bool = is_instance_valid(Online) and Online.is_logged_in()
	var key := _key()
	_big_avatar.load_profile(key)
	_refresh_state_dot()
	if signed_in:
		_name_label.text = Online.display_name if Online.display_name != "" else "Duelist"
		_id_label.text = "#" + Online.player_id
		_state_label.text = _provider_text(Online.auth_provider)
	else:
		_name_label.text = _t("device")
		_id_label.text = ""
		_state_label.text = _t("signed_out")
	for i in _icon_cells.size():
		var cell: ProfileAvatar = _icon_cells[i]
		var chosen: bool = not ProfileStore.has_custom(key) and ProfileStore.preset(key) == i
		cell.chosen = chosen
		cell.modulate = Color(1, 1, 1, 1) if chosen else Color(0.80, 0.84, 0.94, 0.88)
		cell.queue_redraw()
	_device_btn.disabled = false
	_logout_btn.visible = signed_in
	_login_btn.text = _t("sign_in_other") if signed_in else _t("sign_in")
	_adopt_btn.visible = signed_in and not _adopted and AccountSwitcher.device_card_count() > 0
	_rebuild_accounts(signed_in)


func _provider_text(provider: String) -> String:
	match provider:
		"guest":
			return _t("guest")
		"google":
			return _t("google")
		"":
			return ""
		_:
			return _t("account_name")


func _rebuild_accounts(signed_in: bool) -> void:
	for child in _account_box.get_children():
		child.queue_free()
	var current := _key()
	var rows: Array = []
	if AccountSwitcher.has_snapshot(""):
		rows.append({"id": "", "name": _t("device"), "username": "", "provider": ""})
	rows.append_array(AccountSwitcher.records())
	if rows.is_empty():
		var empty := Label.new()
		empty.text = _t("no_accounts")
		empty.add_theme_font_override("font", Assets.ui_font())
		empty.add_theme_font_size_override("font_size", 12)
		empty.add_theme_color_override("font_color", Color(GOLD_LIGHT, 0.7))
		_account_box.add_child(empty)
		return
	for row: Dictionary in rows:
		var id := str(row.get("id", ""))
		var line := HBoxContainer.new()
		line.add_theme_constant_override("separation", 8)
		_account_box.add_child(line)

		var mini := ProfileAvatar.new()
		mini.custom_minimum_size = Vector2(30, 30)
		mini.show_ring = false
		mini.load_profile(id)
		line.add_child(mini)

		var text := VBoxContainer.new()
		text.add_theme_constant_override("separation", 0)
		text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		line.add_child(text)

		var name_label := Label.new()
		var display := str(row.get("name", ""))
		if display == "":
			display = "#" + id
		name_label.text = display
		name_label.add_theme_font_override("font", Assets.ui_font(700))
		name_label.add_theme_font_size_override("font_size", 13)
		name_label.add_theme_color_override("font_color", GOLD_LIGHT if id == current else Color(GOLD_LIGHT, 0.86))
		text.add_child(name_label)

		var sub_label := Label.new()
		var bits: Array = []
		if id != "":
			bits.append("#" + id)
		if str(row.get("username", "")) != "":
			bits.append(str(row.get("username")))
		sub_label.text = "  ".join(PackedStringArray(bits))
		sub_label.add_theme_font_override("font", Assets.ui_font())
		sub_label.add_theme_font_size_override("font_size", 11)
		sub_label.add_theme_color_override("font_color", Color(CYAN_SOFT, 0.8))
		text.add_child(sub_label)

		if id == current:
			var here := Label.new()
			here.text = _t("current")
			here.add_theme_font_override("font", Assets.ui_font(700))
			here.add_theme_font_size_override("font_size", 11)
			here.add_theme_color_override("font_color", CYAN)
			line.add_child(here)
		else:
			var go := Button.new()
			go.text = _t("switch")
			go.focus_mode = Control.FOCUS_NONE
			go.custom_minimum_size = Vector2(92, 44)
			go.add_theme_font_override("font", Assets.ui_font(700))
			go.add_theme_font_size_override("font_size", 12)
			_style_button(go, true)
			go.pressed.connect(_on_switch_pressed.bind(id))
			line.add_child(go)


func _on_pick_preset(index: int) -> void:
	if _busy:
		return
	var key := _key()
	ProfileStore.set_preset(key, index)
	_big_avatar.load_profile(key)
	_status.text = _t("image_saved")
	avatar_changed.emit()
	refresh()


func _open_file_dialog() -> void:
	if _busy:
		return
	_file_dialog.popup_centered()


func _on_image_selected(path: String) -> void:
	var key := _key()
	var err := ProfileStore.save_custom(key, path)
	if err != "":
		# El motivo importa: "no se pudo cargar" se lee como si la foto fuera demasiado grande.
		if err == "heic":
			_status.text = _t("image_heic")
		elif err == "unwritable":
			_status.text = _t("image_unwritable")
		else:
			_status.text = _t("image_failed")
		return
	_big_avatar.load_profile(key)
	_status.text = _t("image_saved")
	avatar_changed.emit()
	refresh()


func _on_switch_pressed(id: String) -> void:
	if _busy:
		return
	if id == "":
		_on_sign_out()
		return
	_busy = true
	_status.text = _t("switching")
	var res: Dictionary = await Online.switch_account(id)
	_busy = false
	if bool(res.get("ok", false)):
		_status.text = ""
		avatar_changed.emit()
		account_switched.emit(id)
		refresh()
		return
	var reason := str(res.get("error", ""))
	if reason == "session_expired":
		_status.text = _t("expired")
		close_panel()
		login_requested.emit()
	else:
		_status.text = _t("switch_failed")
	refresh()


func _on_sign_out() -> void:
	if _busy:
		return
	Online.logout()
	avatar_changed.emit()
	logout_requested.emit()
	refresh()


func _on_adopt_device_cards() -> void:
	if _busy or not is_instance_valid(Online) or not Online.is_logged_in():
		return
	var added := AccountSwitcher.merge_device_into_current()
	if added <= 0:
		_status.text = _t("nothing_to_adopt")
		return
	SaveData.save()
	_adopted = true
	_status.text = _t("adopted") % added
	Online.sync_collection_now()
	refresh()
