extends RefCounted
## Ranked tab (التصنيف) of the online hub: players ordered by points, the player's own points
## and position in a footer. It only builds widgets into the hub's content box with the hub's own
## look (DialogTheme colours, Assets.ui_font, the same row panels as the players list), so the
## hub only needs a tab button and a call to build().
##
## List source: the same /api/players call the Players tab uses (Online.fetch_players). If the
## relay does not return points yet, or the call fails, the tab shows only the local record
## instead of zeros or an error.

const DialogTheme := preload("res://scenes/launcher/dialog_theme.gd")

var _content: VBoxContainer
var _set_status: Callable       # (text: String, color: Color) -> void, the hub's status line
var _is_current: Callable       # () -> bool, true while the ranked tab is the visible one
var _list: VBoxContainer
var _footer: Label


static func tab_label() -> String:
	match _lang():
		"a": return "التصنيف"
		"s": return "Clasificación"
	return "Ranked"


static func points_label() -> String:
	match _lang():
		"a": return "النقط"
		"s": return "Puntos"
	return "Points"


static func rank_label() -> String:
	match _lang():
		"a": return "مركزك"
		"s": return "Tu posición"
	return "Your rank"


static func _lang() -> String:
	return Assets.lang if is_instance_valid(Assets) else "e"


static func _text(key: String) -> String:
	var a: bool = _lang() == "a"
	var s: bool = _lang() == "s"
	match key:
		"loading": return "جاري التحميل..." if a else ("Cargando..." if s else "Loading...")
		"local_only": return "قائمة اللاعبين غير متاحة دلوقتي، ده ترتيبك المحلي." if a else \
				("La lista de jugadores no está disponible; se muestra tu récord local." if s else
				"Player list unavailable right now; showing your local record.")
		"you": return "أنت" if a else ("Tú" if s else "You")
	return key


func build(content: VBoxContainer, set_status: Callable, is_current: Callable) -> void:
	_content = content
	_set_status = set_status
	_is_current = is_current
	var title := Label.new()
	title.text = "%s  ·  %s" % [tab_label(), points_label()]
	title.add_theme_font_override("font", Assets.ui_font(700))
	title.add_theme_font_size_override("font_size", 18)
	title.add_theme_color_override("font_color", DialogTheme.GOLD)
	_content.add_child(title)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_content.add_child(scroll)
	_list = VBoxContainer.new()
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list.add_theme_constant_override("separation", 6)
	scroll.add_child(_list)
	var foot := PanelContainer.new()
	foot.add_theme_stylebox_override("panel", _box(DialogTheme.SURFACE, DialogTheme.GOLD, 8, 2, 10))
	_footer = Label.new()
	_footer.add_theme_font_override("font", Assets.ui_font(700))
	_footer.add_theme_font_size_override("font_size", 16)
	_footer.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	foot.add_child(_footer)
	_content.add_child(foot)
	_render(_own_only_rows())
	_set_status.call(_text("loading"), Color(1.0, 0.94, 0.72))
	_load()


func _load() -> void:
	var res: Dictionary = await Online.fetch_players("", false)
	if not _is_current.call() or not is_instance_valid(_list):
		return
	var players: Array = []
	var list_val: Variant = res.get("players", [])
	if bool(res.get("ok", false)) and list_val is Array:
		players = list_val
	if not _has_points(players):
		# Older relay or no connection: local record only, no zeros, no error banner.
		_render(_own_only_rows())
		_set_status.call(_text("local_only"), Color(1.0, 0.94, 0.72))
		return
	_set_status.call("", Color(1.0, 0.94, 0.72))
	_render(rows_for(players, Online.player_id, Online.display_name, RankedStore.points()))


## True when at least one player entry carries a points number (the relay serves it).
static func _has_points(players: Array) -> bool:
	for p: Variant in players:
		if p is Dictionary and (p as Dictionary).get("stats") is Dictionary \
				and RankedPoints.is_points(((p as Dictionary)["stats"] as Dictionary).get("points")):
			return true
	return false


## Ordered rows with the local player's own entry forced to the local (authoritative) points,
## added when the list does not contain them. Pure, so it can be tested.
static func rows_for(players: Array, own_id: String, own_name: String, own_points: int) -> Array:
	var merged: Array = []
	var found := false
	for p: Variant in players:
		if p is Dictionary and str((p as Dictionary).get("playerId", "")) == own_id:
			var q: Dictionary = (p as Dictionary).duplicate(true)
			var st: Dictionary = q.get("stats", {}) if q.get("stats") is Dictionary else {}
			st["points"] = own_points
			q["stats"] = st
			merged.append(q)
			found = true
		else:
			merged.append(p)
	if not found:
		merged.append({"playerId": own_id, "displayName": own_name, "stats": {"points": own_points}})
	return RankedPoints.ordered(merged)


func _own_only_rows() -> Array:
	return rows_for([], Online.player_id, Online.display_name, RankedStore.points())


func _render(rows: Array) -> void:
	if not is_instance_valid(_list):
		return
	for c in _list.get_children():
		c.queue_free()
	var own_id: String = Online.player_id
	for r: Dictionary in rows:
		_list.add_child(_row(r, r["id"] == own_id))
	var rank: int = RankedPoints.rank_of(rows, own_id)
	_footer.text = "%s: %d   ·   %s: %s" % [points_label(), RankedStore.points(), rank_label(),
			("#%d" % rank) if rank > 0 else "-"]


func _row(r: Dictionary, own: bool) -> Control:
	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", _box(
			Color(0.20, 0.22, 0.34, 0.98) if own else DialogTheme.SURFACE,
			DialogTheme.GOLD if own else Color(DialogTheme.CYAN, 0.38), 8, 2 if own else 1, 8))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	# Arabic: rank on the right edge, then name, points trailing on the left (the hub's other
	# rows stay LTR; only this list is mirrored).
	row.layout_direction = Control.LAYOUT_DIRECTION_RTL if _lang() == "a" else Control.LAYOUT_DIRECTION_LTR
	card.add_child(row)
	var pos := Label.new()
	pos.text = "#%d" % int(r["rank"])
	pos.custom_minimum_size = Vector2(52, 0)
	pos.add_theme_font_override("font", Assets.ui_font(700))
	pos.add_theme_font_size_override("font_size", 16)
	pos.add_theme_color_override("font_color", DialogTheme.GOLD if int(r["rank"]) <= 3 else Color(0.84, 0.78, 0.66))
	row.add_child(pos)
	var name_lbl := Label.new()
	name_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_lbl.text = "%s   (#%s)%s" % [str(r["name"]), str(r["id"]), ("   ·  " + _text("you")) if own else ""]
	name_lbl.add_theme_font_override("font", Assets.ui_font(700))
	name_lbl.add_theme_font_size_override("font_size", 15)
	row.add_child(name_lbl)
	var pts := Label.new()
	pts.text = "%s: %d" % [points_label(), int(r["points"])]
	pts.add_theme_font_size_override("font_size", 15)
	pts.add_theme_color_override("font_color", Color(1.0, 0.94, 0.72))
	row.add_child(pts)
	return card


static func _box(bg: Color, border: Color, radius := 10, bw := 2, pad := 12) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = bg
	box.border_color = border
	box.set_border_width_all(bw)
	box.set_corner_radius_all(radius)
	box.set_content_margin_all(pad)
	box.anti_aliasing = true
	return box
