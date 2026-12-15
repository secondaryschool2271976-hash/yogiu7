extends CanvasLayer
## The reports panel: the moderation screen behind the reports passcode.
##
## It is deliberately built in code and self-contained, like the profile panel and the notification
## bell, so it adds no nodes to the launcher's layout and nothing has to know it exists until a button
## opens it. The passcode is typed here and checked by the relay (POST /api/reports/login); what comes
## back is a token scoped to reports and bans, held in memory by Online and never written to disk.
##
## What the screen shows per report, because a ban decided on a guess is how a moderation system gets a
## reputation: the message as the reporter copied it, the reporter and the reported player each with
## name and id, whether the RELAY could verify the message against what it stored (VERIFIED / UNVERIFIED
## with the reason), and how many reports name the same player (repeat). The ban ladder is the same on
## both sides: 1, 2, 3, 5 and 7 days, or permanent.

const DialogTheme := preload("res://scenes/launcher/dialog_theme.gd")

const LADDER := [
	{"id": "1d", "ar": "يوم", "en": "1 day"},
	{"id": "2d", "ar": "يومان", "en": "2 days"},
	{"id": "3d", "ar": "3 أيام", "en": "3 days"},
	{"id": "5d", "ar": "5 أيام", "en": "5 days"},
	{"id": "7d", "ar": "أسبوع", "en": "1 week"},
	{"id": "permanent", "ar": "دائم", "en": "Permanent"},
]

const COLOR_BG := Color(0.05, 0.06, 0.12, 0.98)
const COLOR_BORDER := Color(0.83, 0.65, 0.24, 0.9)
const COLOR_GOOD := Color(0.55, 0.95, 0.62)
const COLOR_WARN := Color(1.0, 0.72, 0.35)
const COLOR_BAD := Color(1.0, 0.52, 0.45)
const COLOR_DIM := Color(0.72, 0.70, 0.64)

var _built := false
var _root: PanelContainer
var _gate: VBoxContainer
var _filters: HBoxContainer
var _list_box: VBoxContainer
var _body_scroll: ScrollContainer
var _pass_input: LineEdit
var _status: Label
var _counts: Label
var _filter := "open"
var _busy := false

var _last_reports: Array = []


func _t(key: String) -> String:
	var ar: bool = is_instance_valid(Assets) and Assets.lang == "a"
	match key:
		"title": return "البلاغات" if ar else "Reports"
		"sub": return "ادخل باسورد المسئول" if ar else "Enter the admin passcode"
		"pass_hint": return "الباسورد" if ar else "Passcode"
		"enter": return "دخول" if ar else "Sign in"
		"close": return "إغلاق" if ar else "Close"
		"refresh": return "تحديث" if ar else "Refresh"
		"filter_open": return "الجديدة" if ar else "Open"
		"filter_handled": return "المعالجة" if ar else "Handled"
		"filter_all": return "الكل" if ar else "All"
		"reported": return "المُبلَّغ عنه" if ar else "Reported"
		"reporter": return "المُبلِّغ" if ar else "Reporter"
		"verified": return "موثّق" if ar else "VERIFIED"
		"unverified": return "غير موثّق" if ar else "UNVERIFIED"
		"repeat": return "مكرر ×%d" if ar else "Repeated ×%d"
		"ban_reported": return "حظر المُبلَّغ عنه" if ar else "Ban the reported player"
		"ban_reporter": return "حظر المُبلِّغ (بلاغ كاذب)" if ar else "Ban the reporter (false report)"
		"dismiss": return "تجاهل" if ar else "Dismiss"
		"lift": return "رفع الحظر" if ar else "Lift the ban"
		"banned_now": return "محظور حتى %s" if ar else "Banned until %s"
		"banned_perm": return "محظور دائمًا" if ar else "Banned permanently"
		"not_banned": return "غير محظور" if ar else "Not banned"
		"empty": return "مفيش بلاغات" if ar else "No reports"
		"loading": return "جاري التحميل..." if ar else "Loading..."
		"bad_pass": return "الباسورد غلط" if ar else "Wrong passcode"
		"not_configured": return "قسم البلاغات مش متظبط على السيرفر" if ar else "Reports are not configured on the server"
		"need_login": return "ادخل الباسورد الأول" if ar else "Sign in first"
		"offline": return "محتاج تكون متصل" if ar else "You need to be online"
		"done": return "تم" if ar else "Done"
		"failed": return "فشل" if ar else "Failed"
		"surface_global": return "الشات العام" if ar else "Global chat"
		"surface_dm": return "رسالة خاصة" if ar else "Direct message"
		"surface_duel": return "شات المبارزة" if ar else "Duel chat"
	return key


func open_panel() -> void:
	if not is_instance_valid(Online) or not Online.is_logged_in():
		return
	if not _built:
		_build()
	visible = true
	if Online.reports_logged_in():
		_gate.hide()
		_load()
	else:
		_gate.show()
		_list_box.hide()
		_body_scroll.hide()
		_status.text = _t("sub")
		if is_instance_valid(_pass_input):
			_pass_input.text = ""
			_pass_input.grab_focus()


func close_panel() -> void:
	visible = false


func is_open() -> bool:
	return visible


func _build() -> void:
	_built = true
	layer = 121
	visible = false

	_root = PanelContainer.new()
	var box := StyleBoxFlat.new()
	box.bg_color = COLOR_BG
	box.border_color = COLOR_BORDER
	box.set_border_width_all(2)
	box.set_corner_radius_all(14)
	box.set_content_margin_all(16)
	box.shadow_color = Color(0, 0, 0, 0.6)
	box.shadow_size = 16
	_root.add_theme_stylebox_override("panel", box)
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.offset_left = 18
	_root.offset_top = 18
	_root.offset_right = -18
	_root.offset_bottom = -18
	add_child(_root)

	# Arabic reads right to left, so the whole panel mirrors: the title and the close button swap sides
	# and each row of the ban ladder starts at the right with the shortest ban, which is the order it is
	# read in. The labels keep their own bidi; this only mirrors where things sit.
	if is_instance_valid(Assets) and Assets.lang == "a":
		_root.layout_direction = Control.LAYOUT_DIRECTION_RTL

	var outer := VBoxContainer.new()
	outer.add_theme_constant_override("separation", 10)
	_root.add_child(outer)

	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 10)
	outer.add_child(head)

	var title := Label.new()
	title.text = _t("title")
	if is_instance_valid(Assets):
		title.add_theme_font_override("font", Assets.ui_font(700))
	title.add_theme_font_size_override("font_size", 20)
	title.add_theme_color_override("font_color", DialogTheme.GOLD_LIGHT)
	head.add_child(title)

	_counts = Label.new()
	_counts.add_theme_font_size_override("font_size", 12)
	_counts.add_theme_color_override("font_color", COLOR_DIM)
	head.add_child(_counts)

	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(spacer)

	var close_btn := Button.new()
	close_btn.text = "✕"
	close_btn.custom_minimum_size = Vector2(36, 30)
	close_btn.pressed.connect(close_panel)
	head.add_child(close_btn)

	_status = Label.new()
	_status.add_theme_font_size_override("font_size", 12)
	_status.add_theme_color_override("font_color", COLOR_DIM)
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	outer.add_child(_status)

	# --- the passcode gate -------------------------------------------------------------------
	_gate = VBoxContainer.new()
	_gate.add_theme_constant_override("separation", 8)
	outer.add_child(_gate)

	_pass_input = LineEdit.new()
	_pass_input.secret = true
	_pass_input.placeholder_text = _t("pass_hint")
	_pass_input.max_length = 128
	_pass_input.custom_minimum_size = Vector2(320, 40)
	_pass_input.text_submitted.connect(func(_t2: String) -> void: _on_login())
	_gate.add_child(_pass_input)

	var login_btn := Button.new()
	login_btn.text = _t("enter")
	login_btn.custom_minimum_size = Vector2(160, 40)
	login_btn.pressed.connect(_on_login)
	_gate.add_child(login_btn)

	# --- the list ----------------------------------------------------------------------------
	var filters := HBoxContainer.new()
	filters.add_theme_constant_override("separation", 8)
	_filters = filters
	outer.add_child(filters)
	for entry in [["open", "filter_open"], ["handled", "filter_handled"], ["all", "filter_all"]]:
		var fbtn := Button.new()
		fbtn.text = _t(String(entry[1]))
		fbtn.pressed.connect(_on_filter.bind(String(entry[0])))
		filters.add_child(fbtn)
	var rbtn := Button.new()
	rbtn.text = _t("refresh")
	rbtn.pressed.connect(func() -> void: _load())
	filters.add_child(rbtn)

	_body_scroll = ScrollContainer.new()
	_body_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_body_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	outer.add_child(_body_scroll)

	_list_box = VBoxContainer.new()
	_list_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list_box.add_theme_constant_override("separation", 10)
	_body_scroll.add_child(_list_box)

	# Built locked: the list is not on screen until the relay has answered the passcode. A panel that
	# could be constructed in the unlocked state would be one bug away from showing reports to anyone.
	_list_box.hide()
	_body_scroll.hide()
	_filters.hide()


func _on_login() -> void:
	if _busy or not is_instance_valid(_pass_input):
		return
	var passcode: String = _pass_input.text.strip_edges()
	if passcode == "":
		return
	_busy = true
	_status.text = _t("loading")
	var res: Dictionary = await Online.reports_login(passcode)
	_busy = false
	if bool(res.get("ok", false)):
		_pass_input.text = ""
		_gate.hide()
		await _load()
		return
	var code: String = str(res.get("error", ""))
	_status.text = _t("not_configured") if code == "not_configured" else _t("bad_pass")
	_status.add_theme_color_override("font_color", COLOR_BAD)


func _on_filter(status: String) -> void:
	_filter = status
	await _load()


func _load() -> void:
	if not is_instance_valid(Online) or not Online.reports_logged_in():
		return
	_body_scroll.show()
	_list_box.show()
	_filters.show()
	_status.text = _t("loading")
	_status.add_theme_color_override("font_color", COLOR_DIM)
	var res: Dictionary = await Online.fetch_reports(_filter)
	if not bool(res.get("ok", false)):
		_status.text = _t("offline") if str(res.get("error", "")) == "network_error" else _t("failed")
		_status.add_theme_color_override("font_color", COLOR_BAD)
		return
	var reports: Array = res.get("reports", []) if res.get("reports", []) is Array else []
	_last_reports = reports
	var counts: Dictionary = res.get("counts", {}) if res.get("counts", {}) is Dictionary else {}
	_counts.text = "· %d / %d" % [int(counts.get("open", 0)), int(counts.get("total", 0))]
	_status.text = _t("empty") if reports.is_empty() else ""
	for child in _list_box.get_children():
		child.queue_free()
	for row in reports:
		if row is Dictionary:
			_list_box.add_child(_make_report_card(row))


func _make_report_card(row: Dictionary) -> Control:
	var card := PanelContainer.new()
	var box := StyleBoxFlat.new()
	box.bg_color = Color(0.08, 0.09, 0.17, 0.96)
	box.border_color = Color(DialogTheme.CYAN, 0.45)
	box.set_border_width_all(1)
	box.set_corner_radius_all(10)
	box.set_content_margin_all(10)
	card.add_theme_stylebox_override("panel", box)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	card.add_child(v)

	var report_id: int = int(row.get("id", 0))
	var surface: String = str(row.get("surface", ""))
	var verified: bool = bool(row.get("verified", false))
	var repeat: int = int(row.get("repeatCount", 1))

	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 8)
	v.add_child(head)

	var idl := Label.new()
	idl.text = "#%d · %s" % [report_id, _t("surface_" + surface)]
	idl.add_theme_font_size_override("font_size", 13)
	idl.add_theme_color_override("font_color", DialogTheme.GOLD_LIGHT)
	head.add_child(idl)

	var badge := Label.new()
	badge.text = _t("verified") if verified else _t("unverified")
	badge.add_theme_font_size_override("font_size", 12)
	badge.add_theme_color_override("font_color", COLOR_GOOD if verified else COLOR_WARN)
	head.add_child(badge)

	if repeat > 1:
		var rep := Label.new()
		rep.text = _t("repeat") % repeat
		rep.add_theme_font_size_override("font_size", 12)
		rep.add_theme_color_override("font_color", COLOR_BAD)
		head.add_child(rep)

	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(spacer)

	var when := Label.new()
	when.text = _format_time(int(row.get("createdAt", 0)))
	when.add_theme_font_size_override("font_size", 11)
	when.add_theme_color_override("font_color", COLOR_DIM)
	head.add_child(when)

	var reason: String = str(row.get("verifyReason", ""))
	if not verified and reason != "":
		var rl := Label.new()
		rl.text = reason
		rl.add_theme_font_size_override("font_size", 11)
		rl.add_theme_color_override("font_color", COLOR_WARN)
		v.add_child(rl)

	# Both sides, each with name and id: who was reported, and who filed it.
	v.add_child(_side_line(_t("reported"), str(row.get("reportedName", "")), str(row.get("reportedId", "")), row.get("reportedBan", {})))
	v.add_child(_side_line(_t("reporter"), str(row.get("reporterName", "")), str(row.get("reporterId", "")), row.get("reporterBan", {})))

	var body_box := PanelContainer.new()
	var body_style := StyleBoxFlat.new()
	body_style.bg_color = Color(0.02, 0.03, 0.07, 0.9)
	body_style.set_corner_radius_all(6)
	body_style.set_content_margin_all(8)
	body_box.add_theme_stylebox_override("panel", body_style)
	var body_lbl := Label.new()
	body_lbl.text = str(row.get("body", ""))
	body_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body_lbl.add_theme_font_size_override("font_size", 13)
	body_lbl.add_theme_color_override("font_color", Color(0.98, 0.96, 0.90))
	body_box.add_child(body_lbl)
	v.add_child(body_box)

	var reported_id: String = str(row.get("reportedId", ""))
	var reporter_id: String = str(row.get("reporterId", ""))

	var ban_row := HBoxContainer.new()
	ban_row.add_theme_constant_override("separation", 6)
	v.add_child(ban_row)
	var ban_lbl := Label.new()
	ban_lbl.text = _t("ban_reported") + ":"
	ban_lbl.add_theme_font_size_override("font_size", 12)
	ban_lbl.add_theme_color_override("font_color", COLOR_DIM)
	ban_row.add_child(ban_lbl)
	for step in LADDER:
		var b := Button.new()
		b.text = String(step["ar"]) if is_instance_valid(Assets) and Assets.lang == "a" else String(step["en"])
		b.add_theme_font_size_override("font_size", 11)
		b.pressed.connect(_on_ban.bind(report_id, "reported", String(step["id"])))
		ban_row.add_child(b)

	var false_row := HBoxContainer.new()
	false_row.add_theme_constant_override("separation", 6)
	v.add_child(false_row)
	var false_lbl := Label.new()
	false_lbl.text = _t("ban_reporter") + ":"
	false_lbl.add_theme_font_size_override("font_size", 12)
	false_lbl.add_theme_color_override("font_color", COLOR_DIM)
	false_row.add_child(false_lbl)
	for step in LADDER:
		var b2 := Button.new()
		b2.text = String(step["ar"]) if is_instance_valid(Assets) and Assets.lang == "a" else String(step["en"])
		b2.add_theme_font_size_override("font_size", 11)
		b2.pressed.connect(_on_ban.bind(report_id, "reporter", String(step["id"])))
		false_row.add_child(b2)

	var tail := HBoxContainer.new()
	tail.add_theme_constant_override("separation", 8)
	v.add_child(tail)

	if str(row.get("status", "open")) == "open":
		var dismiss_btn := Button.new()
		dismiss_btn.text = _t("dismiss")
		dismiss_btn.add_theme_font_size_override("font_size", 11)
		dismiss_btn.pressed.connect(_on_dismiss.bind(report_id))
		tail.add_child(dismiss_btn)

	# Lift is offered only for a player who actually has a ban, and only for that one: a Lift button on
	# a clean player is a control that does nothing, and he would tap it and wonder.
	var reported_ban: Dictionary = row.get("reportedBan", {}) if row.get("reportedBan", {}) is Dictionary else {}
	var reporter_ban: Dictionary = row.get("reporterBan", {}) if row.get("reporterBan", {}) is Dictionary else {}
	if bool(reported_ban.get("banned", false)):
		var lift_reported := Button.new()
		lift_reported.text = _t("lift")
		lift_reported.add_theme_font_size_override("font_size", 11)
		lift_reported.pressed.connect(_on_lift.bind(reported_id))
		tail.add_child(lift_reported)
	if bool(reporter_ban.get("banned", false)):
		var lift_reporter := Button.new()
		lift_reporter.text = _t("lift")
		lift_reporter.add_theme_font_size_override("font_size", 11)
		lift_reporter.pressed.connect(_on_lift.bind(reporter_id))
		tail.add_child(lift_reporter)

	return card


func _side_line(label: String, name_text: String, id_text: String, ban_info: Variant) -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	var l := Label.new()
	l.text = "%s: %s (#%s)" % [label, name_text, id_text]
	l.add_theme_font_size_override("font_size", 13)
	l.add_theme_color_override("font_color", Color(0.92, 0.90, 0.84))
	row.add_child(l)
	var ban: Dictionary = ban_info if ban_info is Dictionary else {}
	if bool(ban.get("banned", false)):
		var bl := Label.new()
		if bool(ban.get("permanent", false)):
			bl.text = _t("banned_perm")
		else:
			bl.text = _t("banned_now") % _format_time(int(ban.get("until", 0)))
		bl.add_theme_font_size_override("font_size", 11)
		bl.add_theme_color_override("font_color", COLOR_BAD)
		row.add_child(bl)
	return row


func _format_time(ms: int) -> String:
	if ms <= 0:
		return "—"
	var secs: int = int(ms / 1000)
	if secs <= 0:
		return "—"
	var d: Dictionary = Time.get_datetime_dict_from_unix_time(secs)
	return "%02d/%02d %02d:%02d" % [int(d.get("day", 0)), int(d.get("month", 0)), int(d.get("hour", 0)), int(d.get("minute", 0))]


func _on_ban(report_id: int, target: String, duration: String) -> void:
	if _busy:
		return
	_busy = true
	_status.text = _t("loading")
	_status.add_theme_color_override("font_color", COLOR_DIM)
	var res: Dictionary = await Online.report_action(report_id, "ban", target, duration)
	_busy = false
	_status.text = _t("done") if bool(res.get("ok", false)) else _t("failed")
	_status.add_theme_color_override("font_color", COLOR_GOOD if bool(res.get("ok", false)) else COLOR_BAD)
	await _load()


func _on_dismiss(report_id: int) -> void:
	if _busy:
		return
	_busy = true
	var res: Dictionary = await Online.report_action(report_id, "dismiss")
	_busy = false
	_status.text = _t("done") if bool(res.get("ok", false)) else _t("failed")
	_status.add_theme_color_override("font_color", COLOR_GOOD if bool(res.get("ok", false)) else COLOR_BAD)
	await _load()


func _on_lift(player_id: String) -> void:
	if _busy or player_id == "":
		return
	_busy = true
	var res: Dictionary = await Online.lift_ban(player_id)
	_busy = false
	_status.text = _t("done") if bool(res.get("ok", false)) else _t("failed")
	_status.add_theme_color_override("font_color", COLOR_GOOD if bool(res.get("ok", false)) else COLOR_BAD)
	await _load()
