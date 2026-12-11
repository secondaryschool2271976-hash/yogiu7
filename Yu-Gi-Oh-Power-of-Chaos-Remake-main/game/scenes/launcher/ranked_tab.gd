extends RefCounted
## Ranked tab (التصنيف) of the online hub: the rank card (tier, points, progress to the next tier
## and the player's own record) above the leaderboard, and the player's own points and position in
## a footer. It only builds widgets into the hub's content box with the hub's own look
## (DialogTheme colours, Assets.ui_font, the same row panels as the players list), so the hub only
## needs a tab button and a call to build().
##
## List source: the relay's ranked leaderboard (/api/ranked/leaderboard, top 100 by points). A relay
## that does not serve it falls back to the same /api/players call the Players tab uses, and a relay
## that does not serve points shows only the local record instead of zeros or an error.

const DialogTheme := preload("res://scenes/launcher/dialog_theme.gd")
## Their leaderboard lists the top 100; the player's own row stays visible past that.
const TOP_LIMIT := 100

var _content: VBoxContainer
var _set_status: Callable       # (text: String, color: Color) -> void, the hub's status line
var _is_current: Callable       # () -> bool, true while the ranked tab is the visible one
var _card: VBoxContainer
var _pool := RankedPoints.POOL_COMPETITIVE
var _entries := {}                 # pool -> the relay's leaderboard entries, once fetched
var _own_rows := {}                # pool -> the relay's `me` row (true position), when it sends one
var _pool_buttons := {}            # pool -> Button, the two board buttons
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


## Board names: the competitive board and the sandbox board (the card-test pool).
static func pool_label(pool: String) -> String:
	var sandbox: bool = RankedPoints.pool_of(pool) == RankedPoints.POOL_SANDBOX
	match _lang():
		"a": return "ساندبوكس" if sandbox else "مبارزات"
		"s": return "Sandbox" if sandbox else "Duelos"
	return "Sandbox" if sandbox else "Ranked"


## Shown instead of a position while the player has no ranked result yet.
static func unranked_label() -> String:
	match _lang():
		"a": return "غير مصنّف"
		"s": return "Sin clasificar"
	return "Unranked"


static func rank_label() -> String:
	match _lang():
		"a": return "مركزك"
		"s": return "Tu posición"
	return "Your rank"


## Tier names, approved by the user. The English names are the ones their site shows (Rookie,
## Rising, Elite, Veteran, Master, Legendary Duelist, KING OF GAMES).
static func tier_label(id: String) -> String:
	match _lang():
		"a":
			match id:
				"bronze": return "مبتدئ"
				"silver": return "صاعد"
				"gold": return "نخبة"
				"platinum": return "خبير"
				"diamond": return "أستاذ"
				"legend": return "أسطورة"
				"king": return "ملك الألعاب"
		"s":
			match id:
				"bronze": return "Novato"
				"silver": return "Ascendente"
				"gold": return "Élite"
				"platinum": return "Veterano"
				"diamond": return "Maestro"
				"legend": return "Leyenda"
				"king": return "REY DE LOS JUEGOS"
	match id:
		"bronze": return "Rookie"
		"silver": return "Rising"
		"gold": return "Elite"
		"platinum": return "Veteran"
		"diamond": return "Master"
		"legend": return "Legendary Duelist"
		"king": return "KING OF GAMES"
	return id


static func tier_color(id: String) -> Color:
	match id:
		"bronze": return Color(0.80, 0.52, 0.32)
		"silver": return Color(0.78, 0.80, 0.86)
		"gold": return DialogTheme.GOLD
		"platinum": return Color(0.55, 0.86, 0.84)
		"diamond": return Color(0.56, 0.78, 1.0)
		"legend": return Color(0.85, 0.62, 1.0)
		"king": return Color(1.0, 0.45, 0.42)
	return Color(0.84, 0.78, 0.66)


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
		"top_tier": return "أعلى تصنيف" if a else ("Nivel máximo" if s else "Top tier")
		"streak": return "سلسلة" if a else ("racha" if s else "streak")
		"win_rate": return "نسبة الفوز" if a else ("% victorias" if s else "win rate")
	return key


## "N points to the next tier", or the top-tier line at KING OF GAMES.
static func next_tier_text(points: int) -> String:
	var nx: Dictionary = RankedPoints.next_tier(points)
	if nx.is_empty():
		return _text("top_tier")
	var n: int = RankedPoints.points_to_next(points)
	var name: String = tier_label(str(nx["id"]))
	match _lang():
		"a": return "باقي %d نقطة للوصول إلى %s" % [n, name]
		"s": return "Faltan %d puntos para %s" % [n, name]
	return "%d points to %s" % [n, name]


## "75%" for a wins/losses/draws record.
static func win_rate_text(wins: int, losses: int, draws: int) -> String:
	return "%d%%" % int(round(RankedPoints.win_rate(wins, losses, draws) * 100.0))


## The player's own record line under the rank card.
static func record_line(rec: Dictionary) -> String:
	var w: int = maxi(0, int(rec.get("wins", 0)))
	var l: int = maxi(0, int(rec.get("losses", 0)))
	var d: int = maxi(0, int(rec.get("draws", 0)))
	var streak: int = maxi(0, int(rec.get("streak", 0)))
	var best: int = maxi(streak, int(rec.get("best_streak", 0)))
	var rate: String = win_rate_text(w, l, d)
	match _lang():
		"a":
			return "فوز %d · خسارة %d · تعادل %d · سلسلة %d (أفضل %d) · نسبة الفوز %s" % [w, l, d, streak, best, rate]
		"s":
			return "%dV · %dD · %dE · racha %d (mejor %d) · %% victorias %s" % [w, l, d, streak, best, rate]
	return "%dW · %dL · %dD · streak %d (best %d) · win rate %s" % [w, l, d, streak, best, rate]


func build(content: VBoxContainer, set_status: Callable, is_current: Callable) -> void:
	_content = content
	_set_status = set_status
	_is_current = is_current
	var title := Label.new()
	title.text = "%s  ·  %s" % [tab_label(), points_label()]
	title.clip_text = true
	title.add_theme_font_override("font", Assets.ui_font(700))
	title.add_theme_font_size_override("font_size", 18)
	title.add_theme_color_override("font_color", DialogTheme.GOLD)
	_content.add_child(title)
	# The two boards. One tab, two boards: the switch keeps the hub's tab row at six.
	var switch := HBoxContainer.new()
	switch.add_theme_constant_override("separation", 8)
	_content.add_child(switch)
	for pool: String in RankedPoints.POOLS:
		var btn := Button.new()
		btn.text = pool_label(pool)
		btn.clip_text = true
		btn.toggle_mode = true
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.custom_minimum_size = Vector2(0, 32)
		btn.pressed.connect(func() -> void: _select_pool(pool))
		switch.add_child(btn)
		_pool_buttons[pool] = btn
	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", _box(Color(0.16, 0.17, 0.27, 0.98), DialogTheme.GOLD, 10, 2, 12))
	_card = VBoxContainer.new()
	_card.add_theme_constant_override("separation", 6)
	card.add_child(_card)
	_content.add_child(card)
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
	_footer.clip_text = true
	foot.add_child(_footer)
	_content.add_child(foot)
	_sync_pool_buttons()
	_render(_own_only_rows())
	_set_status.call(_text("loading"), Color(1.0, 0.94, 0.72))
	_load()


## Switches the board shown, and loads it the first time it is picked.
func _select_pool(pool: String) -> void:
	var p: String = RankedPoints.pool_of(pool)
	if p == _pool:
		return
	_pool = p
	_sync_pool_buttons()
	if _entries.has(p):
		_render(rows_from_leaderboard(_entries[p], Online.player_id, Online.display_name,
				RankedStore.record(_pool), int(_own_rows.get(p, {}).get("rank", 0))))
		_set_status.call("", Color(1.0, 0.94, 0.72))
		return
	_render(_own_only_rows())
	_set_status.call(_text("loading"), Color(1.0, 0.94, 0.72))
	_load()


## The current board stays lit, the other one plain: both stay pressable (pressing the current one
## does nothing).
func _sync_pool_buttons() -> void:
	for pool: String in _pool_buttons:
		var btn: Variant = _pool_buttons[pool]
		if is_instance_valid(btn):
			(btn as Button).button_pressed = pool == _pool


func _load() -> void:
	var pool: String = _pool
	var board: Dictionary = await Online.fetch_ranked_leaderboard(TOP_LIMIT, pool)
	if not _is_current.call() or not is_instance_valid(_list):
		return
	var entries: Array = []
	var raw: Variant = board.get("entries", [])
	if bool(board.get("ok", false)) and raw is Array:
		entries = raw
	# The endpoint answers the caller's own row separately, with the position it really holds on the
	# whole board. Keep it: the entries are only the top of the list, so a position derived from them
	# would put a player outside the top at the first place past the cut.
	var own_val: Variant = board.get("me", null)
	var own: Dictionary = own_val if own_val is Dictionary else {}
	if not entries.is_empty():
		_entries[pool] = entries
		_own_rows[pool] = own
		if pool == _pool:
			_set_status.call("", Color(1.0, 0.94, 0.72))
			_render(rows_from_leaderboard(entries, Online.player_id, Online.display_name,
					RankedStore.record(pool), int(own.get("rank", 0))))
		return
	# Older relay without the leaderboard endpoint: the players list, as the tab always did.
	var res: Dictionary = await Online.fetch_players("", false)
	if not _is_current.call() or not is_instance_valid(_list):
		return
	var players: Array = []
	var list_val: Variant = res.get("players", [])
	if bool(res.get("ok", false)) and list_val is Array:
		players = list_val
	if not _has_points(players):
		# Older relay or no connection: local record only, no zeros, no error banner.
		if pool == _pool:
			_render(_own_only_rows())
			_set_status.call(_text("local_only"), Color(1.0, 0.94, 0.72))
		return
	if pool == _pool:
		_set_status.call("", Color(1.0, 0.94, 0.72))
		_render(rows_for(players, Online.player_id, Online.display_name, RankedStore.points(pool),
				RankedStore.record(pool)))


## True when at least one player entry carries a points number (the relay serves it).
static func _has_points(players: Array) -> bool:
	for p: Variant in players:
		if p is Dictionary and (p as Dictionary).get("stats") is Dictionary \
				and RankedPoints.is_points(((p as Dictionary)["stats"] as Dictionary).get("points")):
			return true
	return false


## Ordered rows with the local player's own entry forced to the local (authoritative) points and
## record, added when the list does not contain them. Pure, so it can be tested.
static func rows_for(players: Array, own_id: String, own_name: String, own_points: int, own_stats := {}) -> Array:
	var mine: Dictionary = {"points": own_points}
	if own_stats is Dictionary:
		for k: String in ["wins", "losses", "draws", "streak", "best_streak"]:
			if (own_stats as Dictionary).has(k):
				mine[k] = int((own_stats as Dictionary)[k])
	var merged: Array = []
	var found := false
	for p: Variant in players:
		if p is Dictionary and str((p as Dictionary).get("playerId", "")) == own_id:
			var q: Dictionary = (p as Dictionary).duplicate(true)
			q["stats"] = mine.duplicate(true)
			merged.append(q)
			found = true
		else:
			merged.append(p)
	if not found:
		merged.append({"playerId": own_id, "displayName": own_name, "stats": mine.duplicate(true)})
	return RankedPoints.ordered(merged)


## Rows from the relay's leaderboard entries (points and the ranked record at the top level, the
## shape their leaderboard uses). Own row as in rows_for().
static func rows_from_leaderboard(entries: Array, own_id: String, own_name: String, own_record: Dictionary,
		own_rank := 0) -> Array:
	var players: Array = []
	for e: Variant in entries:
		if not (e is Dictionary):
			continue
		var d: Dictionary = e
		players.append({
			"playerId": str(d.get("playerId", "")),
			"displayName": str(d.get("displayName", "")),
			"stats": {
				"points": d.get("points", 0),
				"r_wins": d.get("r_wins", 0),
				"r_losses": d.get("r_losses", 0),
				"r_draws": d.get("r_draws", 0),
				"streak": d.get("streak", 0),
				"best_streak": d.get("best_streak", 0),
			},
		})
	var rows: Array = _decorate(rows_for(players, own_id, own_name, int(own_record.get("points", 0)), own_record), own_id)
	# The relay's own row carries the position it holds on the whole board, ties included; the entries
	# above it are only the top of that board. Without this the own row shows the place past the cut.
	if own_rank > 0:
		for r_val: Variant in rows:
			if r_val is Dictionary and str((r_val as Dictionary).get("id", "")) == own_id:
				(r_val as Dictionary)["rank"] = own_rank
				break
	return rows


## Adds the tier and the record to each row (tier from its points, record from the relay entry or
## the local record for the own row). Rows already decorated are left as they are.
static func _decorate(rows: Array, own_id: String) -> Array:
	var out: Array = []
	for r_val: Variant in rows:
		if not (r_val is Dictionary):
			continue
		var r: Dictionary = r_val
		if r.has("tier"):
			out.append(r)
			continue
		var entry: Dictionary = r.get("entry", {}) if r.get("entry") is Dictionary else {}
		var st: Dictionary = entry.get("stats", {}) if entry.get("stats") is Dictionary else {}
		var points: int = int(r["points"])
		var tier: String = RankedPoints.tier_of(points)
		var wins: int = maxi(0, int(st.get("r_wins", st.get("wins", 0))))
		var losses: int = maxi(0, int(st.get("r_losses", st.get("losses", 0))))
		var draws: int = maxi(0, int(st.get("r_draws", st.get("draws", 0))))
		var streak: int = maxi(0, int(st.get("streak", 0)))
		r["tier"] = tier
		r["tier_label"] = tier_label(tier)
		r["wins"] = wins
		r["losses"] = losses
		r["draws"] = draws
		r["streak"] = streak
		r["best_streak"] = maxi(streak, int(st.get("best_streak", 0)))
		r["win_rate"] = RankedPoints.win_rate(wins, losses, draws)
		out.append(r)
	return out


## The rows the list shows: the top TOP_LIMIT, plus the own row at the end when it falls outside.
static func visible_rows(rows: Array, own_id: String) -> Array:
	if rows.size() <= TOP_LIMIT:
		return rows
	var shown: Array = rows.slice(0, TOP_LIMIT)
	var mine: Dictionary = {}
	var has_own := false
	for r_val: Variant in shown:
		if r_val is Dictionary and str((r_val as Dictionary).get("id", "")) == own_id:
			has_own = true
	if has_own:
		return shown
	for r_val: Variant in rows:
		if r_val is Dictionary and str((r_val as Dictionary).get("id", "")) == own_id:
			mine = r_val
			break
	if not mine.is_empty():
		shown.append(mine)
	return shown


func _own_only_rows() -> Array:
	return rows_for([], Online.player_id, Online.display_name, RankedStore.points(_pool),
			RankedStore.record(_pool))


func _render(rows: Array) -> void:
	if not is_instance_valid(_list):
		return
	var own_id: String = Online.player_id
	var rec: Dictionary = RankedStore.record(_pool)
	var all: Array = _decorate(rows, own_id)
	_render_card(rec)
	for c in _list.get_children():
		c.queue_free()
	for r: Dictionary in visible_rows(all, own_id):
		_list.add_child(_row(r, str(r["id"]) == own_id))
	var rank: int = RankedPoints.rank_of(all, own_id)
	var pts: int = RankedStore.points(_pool)
	# Every player tied on 0 points shares position 1 (the relay's competition ranking), which is
	# correct arithmetic but reads as a false claim on a fresh account. Until the player has played
	# a ranked match, say so instead of printing a position.
	var played: int = int(rec.get("wins", 0)) + int(rec.get("losses", 0)) + int(rec.get("draws", 0))
	var rank_text: String = unranked_label() if (pts == 0 and played == 0) else (("#%d" % rank) if rank > 0 else "-")
	_footer.text = "%s: %d   ·   %s: %s   ·   %s   ·   %s" % [points_label(), pts, rank_label(),
			rank_text, tier_label(RankedPoints.tier_of(pts)), pool_label(_pool)]


func _render_card(rec: Dictionary) -> void:
	if not is_instance_valid(_card):
		return
	for c in _card.get_children():
		c.queue_free()
	var points: int = int(rec.get("points", 0))
	var tier: String = RankedPoints.tier_of(points)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 10)
	var tier_lbl := Label.new()
	tier_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tier_lbl.clip_text = true
	tier_lbl.text = tier_label(tier)
	tier_lbl.add_theme_font_override("font", Assets.ui_font(700))
	tier_lbl.add_theme_font_size_override("font_size", 20)
	tier_lbl.add_theme_color_override("font_color", tier_color(tier))
	head.add_child(tier_lbl)
	var pts := Label.new()
	pts.text = "%s: %d" % [points_label(), points]
	pts.add_theme_font_override("font", Assets.ui_font(700))
	pts.add_theme_font_size_override("font_size", 18)
	pts.add_theme_color_override("font_color", Color(1.0, 0.94, 0.72))
	head.add_child(pts)
	_card.add_child(head)
	var bar := ProgressBar.new()
	bar.min_value = 0.0
	bar.max_value = 100.0
	bar.value = RankedPoints.tier_progress(points) * 100.0
	bar.show_percentage = false
	bar.custom_minimum_size = Vector2(0, 10)
	bar.add_theme_stylebox_override("background", _box(Color(0.10, 0.11, 0.18, 0.95), Color(DialogTheme.CYAN, 0.30), 6, 1, 0))
	bar.add_theme_stylebox_override("fill", _box(tier_color(tier), tier_color(tier), 6, 0, 0))
	_card.add_child(bar)
	var next_lbl := Label.new()
	next_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	next_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	next_lbl.text = next_tier_text(points)
	next_lbl.add_theme_font_size_override("font_size", 14)
	next_lbl.add_theme_color_override("font_color", Color(0.86, 0.82, 0.70))
	_card.add_child(next_lbl)
	var rec_lbl := Label.new()
	rec_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	rec_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rec_lbl.text = record_line(rec)
	rec_lbl.add_theme_font_size_override("font_size", 13)
	rec_lbl.add_theme_color_override("font_color", Color(0.78, 0.76, 0.70))
	_card.add_child(rec_lbl)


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
	var names := VBoxContainer.new()
	names.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	names.add_theme_constant_override("separation", 0)
	var name_lbl := Label.new()
	name_lbl.clip_text = true
	name_lbl.text = "%s   (%s)%s" % [str(r["name"]), ("#" + str(r["id"]) if str(r["id"]).strip_edges() != "" else "—"), ("   ·  " + _text("you")) if own else ""]
	name_lbl.add_theme_font_override("font", Assets.ui_font(700))
	name_lbl.add_theme_font_size_override("font_size", 15)
	names.add_child(name_lbl)
	var sub := Label.new()
	sub.clip_text = true
	sub.text = "%s   ·   %s %d   ·   %s %s" % [str(r.get("tier_label", "")), _text("streak"),
			int(r.get("streak", 0)), _text("win_rate"), win_rate_text(int(r.get("wins", 0)),
			int(r.get("losses", 0)), int(r.get("draws", 0)))]
	sub.add_theme_font_size_override("font_size", 12)
	# The row has to fit both lines. At font 12 the second line's rect came up short and its glyphs were
	# cut off at the bottom, and that line is the player's own record.
	sub.custom_minimum_size = Vector2(0, 18)
	sub.add_theme_color_override("font_color", tier_color(str(r.get("tier", "bronze"))))
	names.add_child(sub)
	row.add_child(names)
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
