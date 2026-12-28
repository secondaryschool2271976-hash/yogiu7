extends CanvasLayer
## Pantalla reutilizable para "declarar" algo en un efecto: un nombre de carta (cuadro de busqueda
## + lista tocable) o un tipo de carta (Monstruo / Magia / Trampa). Es un panel normal de Control
## (nunca un OptionButton, que se congela en Android). Se usa desde normal_duel (Core y Joey).
##
## setup(mode, title, on_done): mode = "name" | "type". on_done recibe el id de la carta
## (CardDB internal_id) o 0/1/2 para monstruo/magia/trampa, o -1 si se cierra sin elegir.

const MAX_ROWS := 40

var _mode := "name"
var _title := ""
var _on_done: Callable
var _items: Array = []   # [{id, label, norm}]
var _list: VBoxContainer
var _search: LineEdit
var _done := false
var _options: Array = []
## Location of each option, one entry per option ("hand", "field", "grave", "deck", "banish", "fusion").
## An empty array keeps the flat list this picker has always drawn, so every caller that does not pass
## groups behaves exactly as before. With groups the list is drawn per location (see _refresh_grouped).
var _groups: Array = []
## Location headers the player has opened. Everything starts closed: a section opens when it is tapped.
var _open_groups: Dictionary = {}


static func lang_text(ar: String, es: String, en: String) -> String:
	if Assets.lang == "a":
		return ar
	if Assets.lang == "s":
		return es
	return en


## Normaliza para buscar: sin tashkeel, alef/ya/ta marbuta unificados, digitos arabes a ASCII.
static func norm(text: String) -> String:
	var out := ""
	for ch in text.to_lower():
		var c: int = ch.unicode_at(0)
		if c >= 0x064B and c <= 0x065F or c == 0x0640:
			continue
		if c in [0x0622, 0x0623, 0x0625]:
			out += "\u0627"
		elif c == 0x0649:
			out += "\u064A"
		elif c == 0x0629:
			out += "\u0647"
		elif c >= 0x0660 and c <= 0x0669:
			out += str(c - 0x0660)
		else:
			out += ch
	return out


## `_cancelable` is kept for the callers that pass the dialog's declare_cancel flag; the window no longer
## needs it, because closing without a row is the same answer for an optional pick (decline) and for a
## mandatory one (the question is re-asked), and that is now the only thing the bottom button does.
func setup(mode: String, title: String, on_done: Callable, options: Array = [], _cancelable := false, groups: Array = []) -> void:
	_mode = mode
	_options = options
	# Only a full parallel array is usable: a short or long one would label the wrong rows, and a list drawn
	# with the wrong location on a card is worse than a flat list.
	_groups = groups if groups.size() == options.size() else []
	_open_groups = {}
	_title = title
	_on_done = on_done
	layer = 120
	process_mode = Node.PROCESS_MODE_ALWAYS
	if mode == "name":
		_build_name_items()
	_build_ui()


func is_open() -> bool:
	return not _done


func _build_name_items() -> void:
	var seen := {}
	for card: Dictionary in CardDB.cards:
		# El nombre se lee por CardDB.text y no de la fila: hay filas del pack sin nombre en la
		# fila misma que solo lo tienen por el override de visualizacion (1250, 1251, 1257, 1258).
		# Leido en crudo, label salia "" y la carta desaparecia del selector, que es un fallo que
		# el jugador vive como que la carta no existe.
		var local_key: String = str({"a": "ara", "s": "spa"}.get(Assets.lang, "eng"))
		var eng_name: String = str(CardDB.text(card, "names", "eng")).strip_edges()
		var label: String = str(CardDB.text(card, "names", local_key)).strip_edges()
		if label == "":
			label = eng_name
		if label == "":
			continue
		var cid := int(card.get("internal_id", 0))
		if cid <= 0 or seen.has(label):
			continue
		seen[label] = true
		var hay := norm(label + " " + eng_name + " " + str(cid))
		_items.append({"id": cid, "label": label, "norm": hay})
	_items.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return str(a["label"]).naturalnocasecmp_to(str(b["label"])) < 0)


func _build_ui() -> void:
	var dim := ColorRect.new()
	dim.color = Color(0.03, 0.05, 0.12, 0.88)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(dim)
	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for edge in ["left", "top", "right", "bottom"]:
		margin.add_theme_constant_override("margin_" + edge, 24)
	dim.add_child(margin)
	var page := VBoxContainer.new()
	page.add_theme_constant_override("separation", 10)
	if Assets.lang == "a":
		page.layout_direction = Control.LAYOUT_DIRECTION_RTL
	margin.add_child(page)

	var title := Label.new()
	title.text = _title
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	title.add_theme_font_size_override("font_size", 24)
	title.add_theme_color_override("font_color", Color(1.0, 0.86, 0.45))
	page.add_child(title)

	if _mode == "name":
		_search = LineEdit.new()
		_search.placeholder_text = lang_text("اكتب اسم البطاقة", "Escribe el nombre de la carta", "Type the card name")
		_search.custom_minimum_size = Vector2(0, 52)
		_search.add_theme_font_size_override("font_size", 20)
		_search.clear_button_enabled = true
		_search.text_changed.connect(_refresh)
		page.add_child(_search)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	page.add_child(scroll)
	_list = VBoxContainer.new()
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list.add_theme_constant_override("separation", 6)
	scroll.add_child(_list)

	# Cancel closes the window WITHOUT choosing. It used to be an "Auto-select" button that handed back -1,
	# which normal_duel answered as Yes with row 0: the player backed out of a list and the first card was
	# taken for him (his report, Telegram 109959167). -1 is the value this screen documents as "closed without
	# choosing" (see the header), and normal_duel answers every negative value with No.
	var cancel := Button.new()
	cancel.text = lang_text("إلغاء", "Cancelar", "Cancel")
	cancel.custom_minimum_size = Vector2(0, 52)
	cancel.add_theme_font_size_override("font_size", 18)
	cancel.pressed.connect(func() -> void: _finish(-1))
	page.add_child(cancel)
	_refresh("")


## The list split by location: one header per location that actually holds something, in board order, and a
## section's cards are drawn only once its header is tapped. A list that comes from a single location has
## nothing to choose between, so it opens itself instead of costing the player a tap to see what is in it.
func _refresh_grouped() -> void:
	var order: Array = []
	for oi in _options.size():
		var k := _group_of(oi)
		if not order.has(k):
			order.append(k)
	order.sort_custom(func(a, b) -> bool: return _group_rank(str(a)) < _group_rank(str(b)))
	var single: bool = order.size() == 1
	for k in order:
		var idxs: Array[int] = []
		for oi in _options.size():
			if _group_of(oi) == str(k):
				idxs.append(oi)
		var open: bool = single or bool(_open_groups.get(str(k), false))
		# A HEADER IS NOT AN ANSWER, AND IT USED TO LOOK LIKE THE BIGGEST ONE (2026-12-19). With groups, this
		# list drew a full-width Button reading "- Graveyard (2)" in the same gold as the card rows, above them.
		# The player pressed the heading, the group folded, nothing was answered, the window stayed up, and
		# online the other machine waited with it - his report on Miracle Fusion's material pick (Telegram
		# 187072988): «عم اكبس علفاضي وبتعلق». Three changes, all here:
		#   - a group that holds ONE card draws that card and no header at all: a fold button that hides a
		#     single row costs a tap and answers nothing.
		#   - a single-location list draws no header either (it opens itself, so the heading only misleads).
		#   - a header that is still drawn is drawn as a header: muted, flat, small, with a fold glyph, and
		#     never the same style as a card row.
		if idxs.size() > 1 and not single:
			var head := Button.new()
			head.text = "%s %s (%d)" % ["\u25be" if open else "\u25b8", _group_label(str(k)), idxs.size()]
			head.clip_text = true
			head.custom_minimum_size = Vector2(0, 34)
			head.add_theme_font_size_override("font_size", 16)
			head.add_theme_color_override("font_color", Color(0.72, 0.72, 0.78))
			head.add_theme_color_override("font_hover_color", Color(0.82, 0.82, 0.88))
			head.add_theme_color_override("font_pressed_color", Color(0.82, 0.82, 0.88))
			var flat := StyleBoxFlat.new()
			flat.bg_color = Color(0.16, 0.17, 0.22, 0.85)
			flat.border_color = Color(0.30, 0.31, 0.38, 0.9)
			flat.border_width_bottom = 1
			for st_name: String in ["normal", "hover", "pressed", "focus"]:
				head.add_theme_stylebox_override(st_name, flat)
			head.alignment = HORIZONTAL_ALIGNMENT_RIGHT if Assets.lang == "a" else HORIZONTAL_ALIGNMENT_LEFT
			head.pressed.connect(func() -> void: _toggle_group(str(k)))
			_list.add_child(head)
		if not open and idxs.size() > 1:
			continue
		for oi in idxs:
			_row(str(_options[oi]), oi)


func _group_of(i: int) -> String:
	return str(_groups[i]) if i >= 0 and i < _groups.size() else ""


## Board order, not alphabetical: the player reads his own board hand-first.
func _group_rank(key: String) -> int:
	var order: Array = ["hand", "field", "grave", "deck", "banish", "fusion"]
	var at := order.find(key)
	return at if at >= 0 else order.size()


## The same words the duel screen already uses for these places (arabic_dialogs.gd: اليد / المقبرة / المجموعة).
func _group_label(key: String) -> String:
	match key:
		"hand": return lang_text("اليد", "Mano", "Hand")
		"field": return lang_text("الملعب", "Campo", "Field")
		"grave": return lang_text("المقبرة", "Cementerio", "Graveyard")
		"deck": return lang_text("المجموعة", "Mazo", "Deck")
		"banish": return lang_text("المنفي", "Desterradas", "Banished")
		"fusion": return lang_text("ديك الدمج", "Fusión", "Extra Deck")
	return lang_text("بطاقات", "Cartas", "Cards")


## THE WINDOW MUST NEVER IGNORE A FINGER SILENTLY (2026-12-19). normal_duel.handle_mobile_touch takes every
## touch inside this window, and a touch that lands on nothing pressable used to vanish: the player pressed at a
## live window that did not answer, and online the other machine waited with him. This is the visible "not that"
## - a short border pulse, no state change.
var _flash_tween: Tween = null

func flash() -> void:
	if not is_inside_tree():
		return
	# This window is a CanvasLayer, which has no modulate: the pulse goes on its panel Control.
	var target: Variant = null
	for c in get_children():
		if c is Control:
			target = c
			break
	if target == null:
		return
	if _flash_tween != null and _flash_tween.is_valid():
		_flash_tween.kill()
	(target as Control).modulate = Color(1.0, 1.0, 1.0)
	_flash_tween = create_tween()
	_flash_tween.tween_property(target, "modulate", Color(1.0, 0.72, 0.72), 0.08)
	_flash_tween.tween_property(target, "modulate", Color(1.0, 1.0, 1.0), 0.16)


func _toggle_group(key: String) -> void:
	_open_groups[key] = not bool(_open_groups.get(key, false))
	_refresh("")


func _row(text: String, value: int) -> void:
	var b := Button.new()
	b.text = text
	b.clip_text = true
	b.custom_minimum_size = Vector2(0, 52)
	b.add_theme_font_size_override("font_size", 20)
	b.alignment = HORIZONTAL_ALIGNMENT_RIGHT if Assets.lang == "a" else HORIZONTAL_ALIGNMENT_LEFT
	# THE PRESS ON THE PICKER'S OWN ROW (2026-12-19). This is the window a "declare" or "choose a card from
	# the Deck" effect opens, and it is the one his screenshot shows - a text list with an إلغاء button, not
	# duel_list_window's card slots. Until now a press here left nothing behind, which is why a crash on this
	# row had no trail at all. pick_trace_append flushes and closes per line.
	b.pressed.connect(func() -> void:
		CustomDuelOps.pick_trace_append("picker press mode=%s value=%d label=%s rows=%d" % [_mode, value, text.substr(0, 40), _list.get_child_count()])
		_finish(value))
	_list.add_child(b)


func _refresh(query: String) -> void:
	# remove_child before queue_free: queue_free only takes the node out at the end of the frame, and a header
	# whose rows were just rebuilt would leave the old buttons tappable under the new ones for that frame.
	for c in _list.get_children():
		_list.remove_child(c)
		c.queue_free()
	if _mode == "list":
		if _groups.size() == _options.size():
			_refresh_grouped()
			return
		for oi in _options.size():
			_row(str(_options[oi]), oi)
		return
	if _mode == "type":
		_row(lang_text("وحش", "Monstruo", "Monster"), 0)
		_row(lang_text("سحر", "Mágica", "Spell"), 1)
		_row(lang_text("فخ", "Trampa", "Trap"), 2)
		return
	var q := norm(query.strip_edges())
	var shown := 0
	for it: Dictionary in _items:
		if q != "" and not str(it["norm"]).contains(q):
			continue
		_row("%s  ·  #%d" % [str(it["label"]), int(it["id"])], int(it["id"]))
		shown += 1
		if shown >= MAX_ROWS:
			break
	if shown == 0:
		var none := Label.new()
		none.text = lang_text("لا توجد نتائج", "Sin resultados", "No results")
		none.add_theme_font_size_override("font_size", 18)
		_list.add_child(none)


func _finish(value: int) -> void:
	if _done:
		CustomDuelOps.pick_trace_append("picker finish IGNORED (already done) value=%d" % value)
		return
	_done = true
	# The two lines that separate "the press never reached the effect" from "the effect killed the process":
	# the one before the call and the one after it. A crash inside on_done leaves the first and not the second.
	CustomDuelOps.pick_trace_append("picker finish value=%d mode=%s on_done=%s" % [value, _mode, str(_on_done.is_valid())])
	if _on_done.is_valid():
		_on_done.call(value)
	CustomDuelOps.pick_trace_append("picker finish returned value=%d" % value)
	queue_free()
