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
func setup(mode: String, title: String, on_done: Callable, options: Array = [], _cancelable := false) -> void:
	_mode = mode
	_options = options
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
		var names: Dictionary = card.get("names", {})
		var local_key: String = str({"a": "ara", "s": "spa"}.get(Assets.lang, "eng"))
		var label: String = str(names.get(local_key, names.get("eng", "")))
		if label == "":
			continue
		var cid := int(card.get("internal_id", 0))
		if cid <= 0 or seen.has(label):
			continue
		seen[label] = true
		var hay := norm(label + " " + str(names.get("eng", "")) + " " + str(cid))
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


func _row(text: String, value: int) -> void:
	var b := Button.new()
	b.text = text
	b.clip_text = true
	b.custom_minimum_size = Vector2(0, 52)
	b.add_theme_font_size_override("font_size", 20)
	b.alignment = HORIZONTAL_ALIGNMENT_RIGHT if Assets.lang == "a" else HORIZONTAL_ALIGNMENT_LEFT
	b.pressed.connect(func() -> void: _finish(value))
	_list.add_child(b)


func _refresh(query: String) -> void:
	for c in _list.get_children():
		c.queue_free()
	if _mode == "list":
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
		return
	_done = true
	if _on_done.is_valid():
		_on_done.call(value)
	queue_free()
