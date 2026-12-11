extends CanvasLayer
## Offline duel setup overlay & modal: opponent difficulty & ready-made preset decks per character.
## Uses touch-safe in-scene selection modals (never native OptionButton popups that freeze on Android).

signal closed

const DialogTheme := preload("res://scenes/launcher/dialog_theme.gd")

const CHAR_NAMES := {
	"yugi": {"a": "يوغي (Yugi)", "s": "Yugi", "e": "Yugi"},
	"kaiba": {"a": "كايبا (Kaiba)", "s": "Kaiba", "e": "Kaiba"},
	"joey": {"a": "جوي (Joey)", "s": "Joey", "e": "Joey"},
}

## The few original-ladder decks that have no preset entry of their own: named by what the deck
## actually does (read from its cards), never by its file stem.
const LADDER_DECK_NAMES := {
	"joey/file/ful_1ins.json": {"ar": "حشرات: كل وحش يتحوّل إلى حشرة، والملكة تتغذى عليها",
			"es": "Insectos: todo monstruo se vuelve insecto y la Reina se alimenta de ellos",
			"en": "Insects: every monster turns insect, and the Queen feeds on them"},
	"joey/file/ful_1umi.json": {"ar": "بحر: أمي تقوّي الأفاعي البحرية، والصياد الأسطوري يختبئ فيه",
			"es": "Mar: Umi refuerza a las serpientes marinas y el Pescador legendario se esconde en él",
			"en": "Sea: Umi boosts the sea serpents, and the Legendary Fisherman hides in it"},
	"joey/file/ful_2val.json": {"ar": "مغناطيس: ألفا وبيتا وغاما تتّحد في فالكيريون",
			"es": "Imanes: Alfa, Beta y Gamma se unen en Valkyrion",
			"en": "Magnets: Alpha, Beta and Gamma merge into Valkyrion"},
	"joey/file/ful_1too.json": {"ar": "كرتون: عالم الكرتون يخفيها، والحشرات تملأ الميدان",
			"es": "Toons: el Mundo Toon las esconde y los bichos llenan el campo",
			"en": "Toons: Toon World hides them, and the swarm keeps the field full"},
}

## Names for the twenty-four new-ladder decks, in the player's language. Same rule as the original
## ladder table: what the deck does, read from its own cards, never a file stem or an English line
## standing alone in an Arabic list. The registry's English engine line stays as the fallback.
const NEW_LADDER_NAMES := {
	"newladder:yugi:1:0": {"ar": "HERO: أجساد صغيرة، ثم دمج واحد يهدد",
			"es": "HERO: cuerpos pequeños y una fusión que amenaza",
			"en": "HERO: small bodies, then one fusion that threatens"},
	"newladder:yugi:2:0": {"ar": "نيوس: جسد 2500 ودمج تماس بلا Polymerization",
			"es": "Neos: un cuerpo de 2500 y fusión por contacto",
			"en": "Neos: one 2500 body and contact fusion"},
	"newladder:yugi:3:0": {"ar": "الصامت: جسد 1000 يصعد إلى 3500",
			"es": "Silencioso: un cuerpo de 1000 que sube a 3500",
			"en": "Silent: a 1000 body that climbs to 3500"},
	"newladder:yugi:4:0": {"ar": "ساحر الظلام: الأصل، ثم فارس التنين",
			"es": "Mago Oscuro: el original y luego el Caballero Dragón",
			"en": "Dark Magician: the original, then the Dragon Knight"},
	"newladder:yugi:5:0": {"ar": "حراس القبر: جدران دفاع 2000 تغلق المقبرة",
			"es": "Guardianes de la Tumba: muros de 2000 que cierran el cementerio",
			"en": "Gravekeeper: 2000 DEF walls that shut the graveyard"},
	"newladder:yugi:6:0": {"ar": "باستر بليدر: 2600 يكبر على التنانين، ثم Dark Paladin",
			"es": "Buster Blader: 2600 que crece con dragones, luego Dark Paladin",
			"en": "Buster Blader: a 2600 body that grows on dragons, then Dark Paladin"},
	"newladder:yugi:7:0": {"ar": "غاندورا: تدفع الحياة، تفجّر الميدان، وتضرب بالباقي",
			"es": "Gandora: pagas vida, revientas el campo y golpeas",
			"en": "Gandora: pay life, blow up the board, hit for the rest"},
	"newladder:yugi:8:0": {"ar": "الآلهة: ثلاث تضحيات وأجساد 4000",
			"es": "Dioses: tres sacrificios y cuerpos de 4000",
			"en": "Gods: three tributes and 4000 bodies"},
	"newladder:kaiba:1:0": {"ar": "أزرق العينين: جسد 3000 والتنين النهائي",
			"es": "Ojos Azules: 3000 y el Dragón Definitivo",
			"en": "Blue-Eyes: 3000 bodies and the Ultimate Dragon"},
	"newladder:kaiba:2:0": {"ar": "التنين الإلكتروني: 2100 مجاناً، ثم Twin أو End",
			"es": "Ciber Dragón: 2100 gratis, luego Twin o End",
			"en": "Cyber Dragon: a free 2100, then Twin or End"},
	"newladder:kaiba:3:0": {"ar": "التنين المسلّح: ترمي ورقة لتصعد، وكل مستوى إزالة",
			"es": "Dragón Armado: descartas para subir y cada nivel elimina",
			"en": "Armed Dragon: discard to level up, every level is removal"},
	"newladder:kaiba:4:0": {"ar": "آلات: آلة واحدة تتضاعف، ثم Limiter Removal قاتل",
			"es": "Máquinas: una máquina duplicada y un Limiter Removal letal",
			"en": "Machines: one machine doubled, then a lethal Limiter Removal"},
	"newladder:kaiba:5:0": {"ar": "XYZ: ثلاث آلات تتّحد",
			"es": "XYZ: tres máquinas que se combinan",
			"en": "XYZ: three machines that combine"},
	"newladder:kaiba:6:0": {"ar": "حورس: سلسلة مستويات تُسكِت السحر",
			"es": "Horus: una cadena de niveles que calla la magia",
			"en": "Horus: a level chain that shuts spells out"},
	"newladder:kaiba:7:0": {"ar": "جندي البريق الأسود: طقس، ثم المبعوثان",
			"es": "Soldado del Brillo Negro: ritual y luego los dos Enviados",
			"en": "Black Luster Soldier: ritual, then the two Envoys"},
	"newladder:kaiba:8:0": {"ar": "الفوضى: نور وظلام في المقبرة يصيران جسد 3000 يزيل",
			"es": "Caos: luz y oscuridad en el cementerio dan un 3000 que elimina",
			"en": "Chaos: light and dark in the graveyard become a 3000 body that removes"},
	"newladder:joey:1:0": {"ar": "أحمر العينين: التنين 2400 الأصلي، ثم دمج أحمر العينين",
			"es": "Ojos Rojos: el dragón 2400 original y luego su fusión",
			"en": "Red-Eyes: the original 2400 dragon, then Red-Eyes Fusion"},
	"newladder:joey:2:0": {"ar": "محاربون: جسدان في الدور، ومحارب يضحّي بنفسه",
			"es": "Guerreros: dos cuerpos por turno y uno que se sacrifica",
			"en": "Warriors: two bodies a turn, and one that trades itself"},
	"newladder:joey:3:0": {"ar": "وحوش: أجساد تستبدل نفسها ولا تُهزم في القتال",
			"es": "Bestias: cuerpos que se reemplazan y no caen en batalla",
			"en": "Beasts: bodies that replace themselves and cannot be answered in battle"},
	"newladder:joey:4:0": {"ar": "الأمازونيات: قبيلة واحدة، والنمرة التي تحتاجها",
			"es": "Amazoness: una tribu y la Tigresa que las necesita",
			"en": "Amazoness: one tribe, and the Tiger that needs them"},
	"newladder:joey:5:0": {"ar": "العقرب المظلم: أجساد صغيرة تضرب اليد",
			"es": "Escorpión Oscuro: cuerpos pequeños que golpean la mano",
			"en": "Dark Scorpion: small bodies that hit the hand"},
	"newladder:joey:6:0": {"ar": "الوحوش المقدسة: ثلاثة أجساد 4000 والميدان يغذّيها",
			"es": "Bestias Sagradas: tres cuerpos de 4000 y el campo que los alimenta",
			"en": "Sacred Beasts: three 4000 bodies and the field that feeds them"},
	"newladder:joey:7:0": {"ar": "محاربون وأسلحة: Gearfried والفأس",
			"es": "Guerreros y equipo: Gearfried y el Hacha",
			"en": "Warriors and equips: Gearfried and the Axe"},
	"newladder:joey:8:0": {"ar": "ظلام أحمر العينين: تنين ينمو من المقبرة",
			"es": "Oscuridad de Ojos Rojos: un dragón que crece del cementerio",
			"en": "Red-Eyes Darkness: the dragon that grows out of the graveyard"},
}

## The two progressions, in the order the screen lists them. Both walk levels 1..8 and both rise by
## play; the only difference is which cards the decks are built from.
const PROGRESSION_OPTIONS := [
	{"id": "orig", "a": "تدرج أصلي", "s": "Escala original", "e": "Original progression"},
	{"id": "new", "a": "تدرج جديد", "s": "Escala nueva", "e": "New progression"},
]

## One line under the selector, so the two entries explain themselves without a manual.
const PROGRESSION_NOTES := {
	"orig": {
		"a": "بطاقات الأصل، من المستوى 1 إلى 8، ويتقدّم بالفوز.",
		"s": "Cartas originales, del nivel 1 al 8, sube al ganar.",
		"e": "Original cards, levels 1 to 8, rising as you win."},
	"new": {
		"a": "البطاقات الجديدة، من المستوى 1 إلى 8، ويتقدّم بالفوز.",
		"s": "Cartas nuevas, del nivel 1 al 8, sube al ganar.",
		"e": "New cards, levels 1 to 8, rising as you win."},
}

var _game := "joey"
var _modal_open := false
var _allow_trigger := false
var _trigger_pressed := false
var _trigger_btn := Button.new()
var _unlock_btn := Button.new()
var _unlock_note := Label.new()
var _unlock_note_t := 0.0
var _trigger_normal: StyleBoxFlat
var _trigger_hover: StyleBoxFlat
var _trigger_press: StyleBoxFlat
var _backdrop: ColorRect
var _panel: PanelContainer
var _title_lbl: Label
var _subtitle_lbl: Label
var _diff_lbl: Label
var _diff_btn: Button
var _prog_note: Label
var _rival_lbl: Label
var _rival_btn: Button
var _player_lbl: Label
var _player_btn: Button
var _note_lbl: Label
var _reset_btn: Button
var _save_btn: Button
var _close_btn: Button

var _diff_items: Array[Dictionary] = []
var _rival_items: Array[Dictionary] = []
var _player_items: Array[Dictionary] = []
var _diff_selected := 0
var _rival_selected := 0
var _player_selected := 0

# Touch-safe in-scene picker overlay (replaces OptionButton popup that freezes Android).
var _picker_layer: CanvasLayer = null
var _picker_backdrop: ColorRect = null
var _picker_panel: PanelContainer = null
var _picker_title: Label = null
var _picker_list: VBoxContainer = null
var _picker_spacer_top: Control = null
var _picker_spacer_bottom: Control = null
var _picker_open := false
var _picker_kind := ""


func setup(game_id: String) -> void:
	_game = game_id if game_id in ["yugi", "kaiba", "joey"] else "joey"
	_refresh_trigger_label()


func _ready() -> void:
	layer = 96
	_build_trigger()
	_build_modal()
	_build_picker_overlay()
	_refresh_trigger_label()
	if get_viewport() != null:
		get_viewport().size_changed.connect(_on_viewport_resized)


func _exit_tree() -> void:
	if _picker_layer != null and is_instance_valid(_picker_layer):
		_picker_layer.queue_free()
		_picker_layer = null


func _lang() -> String:
	var l: String = Assets.lang if is_instance_valid(Assets) else "e"
	return l if l in ["a", "s", "e"] else "e"


func _tr(a: String, s: String, e: String) -> String:
	var l := _lang()
	if l == "a":
		return a
	if l == "s":
		return s
	return e


func _style_box(bg: Color, border: Color, radius := 10, border_w := 2, pad := 12) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(border_w)
	sb.set_corner_radius_all(radius)
	sb.set_content_margin_all(pad)
	sb.anti_aliasing = true
	return sb


func _style_button(btn: Button, primary := false) -> void:
	var bg := Color(0.16, 0.24, 0.44, 0.98) if primary else DialogTheme.SURFACE
	var bg_hover := Color(0.22, 0.34, 0.58, 1.0) if primary else DialogTheme.SURFACE_HOVER
	var border := DialogTheme.GOLD if primary else Color(DialogTheme.CYAN, 0.58)
	btn.add_theme_stylebox_override("normal", _style_box(bg, border, 8, 2 if primary else 1, 8))
	btn.add_theme_stylebox_override("hover", _style_box(bg_hover, DialogTheme.GOLD, 8, 2, 8))
	btn.add_theme_stylebox_override("pressed", _style_box(bg.darkened(0.15), DialogTheme.GOLD, 8, 2, 8))
	btn.add_theme_stylebox_override("focus", _style_box(bg_hover, DialogTheme.GOLD, 8, 2, 8))
	btn.add_theme_font_override("font", Assets.ui_font(700))
	btn.add_theme_font_size_override("font_size", 15)
	btn.add_theme_color_override("font_color", DialogTheme.GOLD_LIGHT)
	btn.add_theme_color_override("font_hover_color", Color.WHITE)
	btn.add_theme_color_override("font_pressed_color", Color.WHITE)
	btn.focus_mode = Control.FOCUS_NONE


func _style_selector_button(btn: Button) -> void:
	_style_button(btn, false)
	btn.custom_minimum_size = Vector2(490, 42)
	btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn.alignment = HORIZONTAL_ALIGNMENT_RIGHT if _lang() == "a" else HORIZONTAL_ALIGNMENT_LEFT
	btn.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS


func _build_trigger() -> void:
	var mobile: bool = OS.has_feature("mobile") or Paths.cmdline_value("mobile-controls") == "true"
	_trigger_btn.focus_mode = Control.FOCUS_NONE
	_trigger_btn.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_trigger_btn.size = Vector2(218, 44) if mobile else Vector2(204, 36)
	_trigger_btn.add_theme_font_override("font", Assets.ui_font(700))
	_trigger_btn.add_theme_font_size_override("font_size", 15 if mobile else 14)
	_trigger_btn.add_theme_color_override("font_color", DialogTheme.GOLD_LIGHT)
	_trigger_normal = _style_box(Color(0.08, 0.11, 0.22, 0.94), Color(0.95, 0.78, 0.34, 0.95), 9, 2, 6)
	_trigger_hover = _style_box(Color(0.14, 0.20, 0.36, 0.98), Color(1.0, 0.88, 0.48, 1.0), 9, 2, 6)
	_trigger_press = _style_box(Color(0.06, 0.08, 0.16, 0.98), Color(1.0, 0.90, 0.54, 1.0), 9, 2, 6)
	_trigger_btn.add_theme_stylebox_override("normal", _trigger_normal)
	_trigger_btn.add_theme_stylebox_override("hover", _trigger_hover)
	_trigger_btn.add_theme_stylebox_override("pressed", _trigger_press)
	_trigger_btn.hide()
	add_child(_trigger_btn)
	_unlock_btn.focus_mode = Control.FOCUS_NONE
	_unlock_btn.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_unlock_btn.size = _trigger_btn.size
	_unlock_btn.add_theme_font_override("font", Assets.ui_font(700))
	_unlock_btn.add_theme_font_size_override("font_size", 15 if mobile else 14)
	_unlock_btn.add_theme_color_override("font_color", DialogTheme.GOLD_LIGHT)
	_unlock_btn.text = "🔒 " + _tr("فتح ديكات جديدة", "Desbloquear mazos", "Unlock new decks")
	_unlock_btn.add_theme_stylebox_override("normal", _trigger_normal)
	_unlock_btn.hide()
	add_child(_unlock_btn)
	_unlock_note.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_unlock_note.add_theme_font_override("font", Assets.ui_font(700))
	_unlock_note.add_theme_font_size_override("font_size", 14)
	_unlock_note.add_theme_color_override("font_color", DialogTheme.GOLD_LIGHT)
	_unlock_note.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	_unlock_note.add_theme_constant_override("outline_size", 4)
	_unlock_note.text = _tr("تجريبي: ديكات جديدة قريباً", "Experimental: nuevos mazos pronto", "Experimental: new decks coming soon")
	_unlock_note.hide()
	add_child(_unlock_note)


func _refresh_trigger_label() -> void:
	if _trigger_btn == null:
		return
	var custom_active := false
	if is_instance_valid(LauncherSettings):
		# The player preset deck is gone from offline duels (d4c669b1), so a stored path must not
		# light the star: it would say "custom settings active" for a setting that does nothing.
		custom_active = LauncherSettings.get_offline_progression(_game) != "orig" \
			or LauncherSettings.get_offline_rival_deck(_game) != ""
	var prefix := "★ " if custom_active else "⚙ "
	_trigger_btn.text = prefix + _tr("الصعوبة والمجموعات", "Dificultad y Mazos", "Difficulty & Decks")


func _build_modal() -> void:
	_backdrop = ColorRect.new()
	_backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
	_backdrop.color = Color(0.01, 0.015, 0.04, 0.80)
	_backdrop.mouse_filter = Control.MOUSE_FILTER_STOP
	_backdrop.gui_input.connect(func(ev: InputEvent) -> void:
		if ev is InputEventMouseButton and ev.pressed and (ev as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
			close_modal())
	_backdrop.hide()
	add_child(_backdrop)

	_panel = PanelContainer.new()
	_panel.custom_minimum_size = Vector2(560, 0)
	_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	var panel_sb := _style_box(DialogTheme.BACKGROUND, DialogTheme.CYAN.lerp(DialogTheme.GOLD, 0.65), 14, 2, 20)
	panel_sb.shadow_color = Color(0, 0, 0, 0.72)
	panel_sb.shadow_size = 20
	panel_sb.shadow_offset = Vector2(0, 8)
	_panel.add_theme_stylebox_override("panel", panel_sb)
	_panel.hide()
	add_child(_panel)

	var root_box := VBoxContainer.new()
	root_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	root_box.add_theme_constant_override("separation", 12)
	_panel.add_child(root_box)

	var header := HBoxContainer.new()
	header.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_theme_constant_override("separation", 8)
	root_box.add_child(header)

	_title_lbl = Label.new()
	_title_lbl.custom_minimum_size = Vector2(440, 0)
	_title_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_title_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_title_lbl.add_theme_font_override("font", Assets.ui_font(700))
	_title_lbl.add_theme_font_size_override("font_size", 20)
	_title_lbl.add_theme_color_override("font_color", DialogTheme.GOLD)
	_title_lbl.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
	_title_lbl.add_theme_constant_override("outline_size", 4)
	header.add_child(_title_lbl)

	_close_btn = Button.new()
	_close_btn.text = "✕"
	_close_btn.custom_minimum_size = Vector2(40, 40)
	_style_button(_close_btn, false)
	_close_btn.pressed.connect(close_modal)
	header.add_child(_close_btn)

	_subtitle_lbl = Label.new()
	_subtitle_lbl.custom_minimum_size = Vector2(500, 0)
	_subtitle_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_subtitle_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_subtitle_lbl.add_theme_font_override("font", Assets.ui_font(400))
	_subtitle_lbl.add_theme_font_size_override("font_size", 14)
	_subtitle_lbl.add_theme_color_override("font_color", DialogTheme.CYAN_SOFT)
	root_box.add_child(_subtitle_lbl)

	var sep := HSeparator.new()
	sep.modulate = Color(DialogTheme.GOLD, 0.35)
	root_box.add_child(sep)

	_diff_lbl = _make_field_label()
	root_box.add_child(_diff_lbl)
	_diff_btn = Button.new()
	_style_selector_button(_diff_btn)
	_diff_btn.pressed.connect(func() -> void: _open_picker("diff"))
	root_box.add_child(_diff_btn)

	_prog_note = Label.new()
	_prog_note.custom_minimum_size = Vector2(500, 0)
	_prog_note.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_prog_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_prog_note.add_theme_font_override("font", Assets.ui_font(400))
	_prog_note.add_theme_font_size_override("font_size", 13)
	_prog_note.add_theme_color_override("font_color", DialogTheme.CYAN_SOFT)
	root_box.add_child(_prog_note)

	_rival_lbl = _make_field_label()
	root_box.add_child(_rival_lbl)
	_rival_btn = Button.new()
	_style_selector_button(_rival_btn)
	_rival_btn.pressed.connect(func() -> void: _open_picker("rival"))
	root_box.add_child(_rival_btn)

	# The player's offline deck is always the deck editor deck: no selector for it here.

	var actions := HBoxContainer.new()
	actions.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	actions.alignment = BoxContainer.ALIGNMENT_END
	actions.add_theme_constant_override("separation", 10)
	root_box.add_child(actions)

	_reset_btn = Button.new()
	_reset_btn.custom_minimum_size = Vector2(150, 42)
	_style_button(_reset_btn, false)
	_reset_btn.pressed.connect(_on_reset)
	actions.add_child(_reset_btn)

	_save_btn = Button.new()
	_save_btn.custom_minimum_size = Vector2(160, 42)
	_style_button(_save_btn, true)
	_save_btn.pressed.connect(_on_save)
	actions.add_child(_save_btn)


func _build_picker_overlay() -> void:
	_picker_layer = CanvasLayer.new()
	_picker_layer.layer = 98
	add_child(_picker_layer)

	_picker_backdrop = ColorRect.new()
	_picker_backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
	_picker_backdrop.color = Color(0.01, 0.015, 0.04, 0.72)
	_picker_backdrop.mouse_filter = Control.MOUSE_FILTER_STOP
	_picker_backdrop.gui_input.connect(func(ev: InputEvent) -> void:
		if ev is InputEventMouseButton and ev.pressed and (ev as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
			_close_picker())
	_picker_backdrop.hide()
	_picker_layer.add_child(_picker_backdrop)

	_picker_panel = PanelContainer.new()
	_picker_panel.custom_minimum_size = Vector2(520, 0)
	_picker_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	var sb := _style_box(DialogTheme.BACKGROUND, DialogTheme.GOLD, 14, 2, 16)
	sb.shadow_color = Color(0, 0, 0, 0.78)
	sb.shadow_size = 24
	_picker_panel.add_theme_stylebox_override("panel", sb)
	_picker_panel.hide()
	_picker_layer.add_child(_picker_panel)

	var vbox := VBoxContainer.new()
	vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vbox.add_theme_constant_override("separation", 10)
	_picker_panel.add_child(vbox)

	var hdr := HBoxContainer.new()
	hdr.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hdr.add_theme_constant_override("separation", 8)
	vbox.add_child(hdr)

	_picker_title = Label.new()
	_picker_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_picker_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_picker_title.add_theme_font_override("font", Assets.ui_font(700))
	_picker_title.add_theme_font_size_override("font_size", 18)
	_picker_title.add_theme_color_override("font_color", DialogTheme.GOLD)
	hdr.add_child(_picker_title)

	var close_btn := Button.new()
	close_btn.text = "✕"
	close_btn.custom_minimum_size = Vector2(40, 40)
	_style_button(close_btn, false)
	close_btn.pressed.connect(_close_picker)
	hdr.add_child(close_btn)

	var sep := HSeparator.new()
	sep.modulate = Color(DialogTheme.GOLD, 0.35)
	vbox.add_child(sep)

	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(480, 320)
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	vbox.add_child(scroll)

	_picker_list = VBoxContainer.new()
	_picker_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_picker_list.add_theme_constant_override("separation", 8)
	scroll.add_child(_picker_list)


func _open_picker(kind: String) -> void:
	_picker_kind = kind
	var items: Array[Dictionary] = []
	var selected := 0
	if kind == "diff":
		items = _diff_items
		selected = _diff_selected
		_picker_title.text = _diff_lbl.text
	elif kind == "rival":
		items = _rival_items
		selected = _rival_selected
		_picker_title.text = _rival_lbl.text
	else:
		return  # no player-deck picker: the duel always uses the deck editor deck

	var rtl := _lang() == "a"
	_picker_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT if rtl else HORIZONTAL_ALIGNMENT_LEFT
	for child in _picker_list.get_children():
		child.queue_free()

	var radio_on := DialogTheme.radio_icon(true)
	var radio_off := DialogTheme.radio_icon(false)
	var last_group := ""
	for i in items.size():
		var item_group := str(items[i].get("group", ""))
		if item_group != "" and item_group != last_group:
			var head := Label.new()
			head.text = item_group
			head.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			head.add_theme_font_override("font", Assets.ui_font(700))
			head.add_theme_font_size_override("font_size", 14)
			head.add_theme_color_override("font_color", DialogTheme.CYAN)
			_picker_list.add_child(head)
		last_group = item_group
		var is_sel: bool = i == selected
		var row := Button.new()
		row.focus_mode = Control.FOCUS_NONE
		row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.custom_minimum_size = Vector2(0, 46)
		row.text = str(items[i].get("label", ""))
		row.icon = radio_on if is_sel else radio_off
		row.alignment = HORIZONTAL_ALIGNMENT_RIGHT if rtl else HORIZONTAL_ALIGNMENT_LEFT
		row.icon_alignment = HORIZONTAL_ALIGNMENT_RIGHT if rtl else HORIZONTAL_ALIGNMENT_LEFT
		row.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		row.add_theme_font_override("font", Assets.ui_font(700))
		row.add_theme_font_size_override("font_size", 15)
		row.add_theme_color_override("font_color", Color.WHITE if is_sel else DialogTheme.GOLD_LIGHT)
		row.add_theme_color_override("font_hover_color", Color.WHITE)
		var bg := Color(0.14, 0.25, 0.44, 0.98) if is_sel else DialogTheme.SURFACE
		var border := DialogTheme.GOLD if is_sel else Color(DialogTheme.CYAN, 0.45)
		row.add_theme_stylebox_override("normal", _style_box(bg, border, 9, 2 if is_sel else 1, 10))
		row.add_theme_stylebox_override("hover", _style_box(DialogTheme.SURFACE_HOVER, DialogTheme.GOLD, 9, 2, 10))
		row.add_theme_stylebox_override("pressed", _style_box(bg.darkened(0.12), DialogTheme.GOLD, 9, 2, 10))
		row.pressed.connect(_on_picker_item_chosen.bind(i))
		_picker_list.add_child(row)

	# The panel takes its height from the list, and the picker layer will not let a short list be
	# short: two rows sat in a 416-tall frame with a third of it blank. So the blank space says
	# something useful instead - what the two ladders actually differ in.
	if kind == "diff" and items.size() <= 3:
		var note := Label.new()
		note.text = ("تدرج أصلي: بطاقات الطقم الأصلي، كل مستوى مجموعة واحدة.\n"
				+ "تدرج جديد: بطاقات جديدة، كل مستوى أربع إلى ست مجموعات، والأصعب في آخرها.")
		note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		note.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		note.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT if rtl else HORIZONTAL_ALIGNMENT_LEFT
		note.add_theme_font_override("font", Assets.ui_font(400))
		note.add_theme_font_size_override("font_size", 14)
		note.add_theme_color_override("font_color", Color(DialogTheme.GOLD_LIGHT, 0.92))
		note.custom_minimum_size = Vector2(460, 0)
		_picker_list.add_child(note)

	# Breathing room under the last row: with the scroll snapped to the end the row's border sat
	# right on the panel frame.
	var tail := Control.new()
	tail.custom_minimum_size = Vector2(0, 12)
	_picker_list.add_child(tail)
	_fit_picker()

	_picker_open = true
	_picker_backdrop.show()
	_picker_panel.show()
	_center_picker()
	_fit_picker.call_deferred()
	_center_picker.call_deferred()


func _on_picker_item_chosen(index: int) -> void:
	if _picker_kind == "diff":
		_diff_selected = clampi(index, 0, maxi(0, _diff_items.size() - 1))
		_apply_row_labels()
	elif _picker_kind == "rival":
		_rival_selected = clampi(index, 0, maxi(0, _rival_items.size() - 1))
	elif _picker_kind == "player":
		_player_selected = clampi(index, 0, maxi(0, _player_items.size() - 1))
	if is_instance_valid(Audio):
		Audio.play_sfx("%s/voice/internal/decide.wav" % _game)
	_refresh_selector_texts()
	# Picking a row IS the choice: write it now. Waiting for "Save & Close" is how a picked
	# new-ladder level could be lost and the duel then played the default deck.
	if is_instance_valid(LauncherSettings):
		var ridx := clampi(_rival_selected, 0, maxi(0, _rival_items.size() - 1))
		var rpath := str(_rival_items[ridx].get("path", "")) if ridx < _rival_items.size() else ""
		var didx := clampi(_diff_selected, 0, maxi(0, _diff_items.size() - 1))
		var did := str(_diff_items[didx].get("id", "orig")) if didx < _diff_items.size() else "orig"
		LauncherSettings.set_offline_setup(_game, did, rpath, "")
	_close_picker()


func _close_picker() -> void:
	if not _picker_open:
		return
	_picker_open = false
	_picker_backdrop.hide()
	_picker_panel.hide()


## The panel keeps its 520 width but takes its height from the list, so two options no longer sit
## in a 440-tall frame with a third of it blank. Long lists still stop at 320 and scroll.
func _fit_picker() -> void:
	var scroll := _picker_list.get_parent() as ScrollContainer
	if scroll == null:
		return
	var want := 0.0
	for child in _picker_list.get_children():
		# Rows from a previous open are queue_free'd but still children until the frame ends, and
		# counting them kept the list (and the panel) at the tall minimum.
		if child.is_queued_for_deletion():
			continue
		if child is Control:
			want += maxf((child as Control).custom_minimum_size.y, 22.0)
		want += 8.0
	# The estimate above is a floor; once the rows and the note have been laid out their real
	# minimum (a wrapped note is taller than its row count suggests) is the number to use.
	want = maxf(want, _picker_list.get_combined_minimum_size().y)
	scroll.custom_minimum_size = Vector2(480, minf(320.0, want))
	_center_short_list(scroll, want < 300.0)


## The picker layer owns the panel height and no minimum set on the list moves it, so a short list
## leaves a void under the rows. Short lists get an expanding spacer above and below the scroll, so
## the rows sit centred in the fixed frame and the leftover reads as margin.
func _center_short_list(scroll: ScrollContainer, short: bool) -> void:
	var vbox := _picker_panel.get_child(0) as VBoxContainer
	if vbox == null:
		return
	if _picker_spacer_top == null:
		_picker_spacer_top = Control.new()
		_picker_spacer_top.size_flags_vertical = Control.SIZE_EXPAND_FILL
		_picker_spacer_top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if _picker_spacer_bottom == null:
		_picker_spacer_bottom = Control.new()
		_picker_spacer_bottom.size_flags_vertical = Control.SIZE_EXPAND_FILL
		_picker_spacer_bottom.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if short:
		if _picker_spacer_top.get_parent() == null:
			vbox.add_child(_picker_spacer_top)
			vbox.move_child(_picker_spacer_top, scroll.get_index())
		if _picker_spacer_bottom.get_parent() == null:
			vbox.add_child(_picker_spacer_bottom)
		scroll.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	else:
		if _picker_spacer_top.get_parent() != null:
			vbox.remove_child(_picker_spacer_top)
		if _picker_spacer_bottom.get_parent() != null:
			vbox.remove_child(_picker_spacer_bottom)
		scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL


func _center_picker() -> void:
	if _picker_panel == null or not is_instance_valid(_picker_panel):
		return
	var vp := get_viewport()
	if vp == null:
		return
	var vp_size := vp.get_visible_rect().size
	if vp_size.x <= 0.0 or vp_size.y <= 0.0:
		return
	var target_w := minf(520.0, vp_size.x - 24.0)
	var want_h := maxf(_picker_panel.get_combined_minimum_size().y, 200.0)
	var target_h := minf(minf(440.0, vp_size.y - 36.0), want_h)
	_picker_panel.custom_minimum_size = Vector2(target_w, 0.0)
	_picker_panel.size = Vector2(target_w, target_h)
	_picker_panel.position = Vector2(
		roundf((vp_size.x - target_w) * 0.5),
		roundf((vp_size.y - target_h) * 0.5)
	)


func _on_viewport_resized() -> void:
	_center_panel()
	if _picker_open:
		_center_picker()


func _make_field_label() -> Label:
	var lbl := Label.new()
	lbl.custom_minimum_size = Vector2(500, 0)
	lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lbl.add_theme_font_override("font", Assets.ui_font(700))
	lbl.add_theme_font_size_override("font_size", 15)
	lbl.add_theme_color_override("font_color", DialogTheme.GOLD_LIGHT)
	return lbl


func set_trigger_allowed(allowed: bool) -> void:
	_allow_trigger = allowed


func button_visible() -> bool:
	return not _modal_open and _trigger_btn.visible


func unlock_visible() -> bool:
	return _unlock_btn.visible


func unlock_rect() -> Rect2:
	return _unlock_btn.get_global_rect()


## Placeholder: no unlock logic yet, just shows an "experimental" note.
func press_unlock() -> void:
	if is_instance_valid(Audio):
		Audio.play_sfx("%s/voice/internal/decide.wav" % _game)
	_unlock_note.show()
	_unlock_note_t = 3.0


func button_rect() -> Rect2:
	return _trigger_btn.get_global_rect()


func is_open() -> bool:
	return _modal_open


func open_for_game(game_id := "") -> void:
	if game_id in ["yugi", "kaiba", "joey"]:
		_game = game_id
	_populate()
	_modal_open = true
	_trigger_pressed = false
	_trigger_btn.hide()
	_backdrop.show()
	_panel.show()
	_center_panel()
	_center_panel.call_deferred()


func close_modal() -> void:
	_close_picker()
	if not _modal_open:
		return
	_modal_open = false
	_backdrop.hide()
	_panel.hide()
	_refresh_trigger_label()
	closed.emit()


func _refresh_selector_texts() -> void:
	var arrow := "▼  " if _lang() == "a" else "  ▼"
	if _diff_selected >= 0 and _diff_selected < _diff_items.size():
		var label := str(_diff_items[_diff_selected].get("label", ""))
		_diff_btn.text = (arrow + label) if _lang() == "a" else (label + arrow)
	if _rival_selected >= 0 and _rival_selected < _rival_items.size():
		var label := str(_rival_items[_rival_selected].get("label", ""))
		_rival_btn.text = (arrow + label) if _lang() == "a" else (label + arrow)
	if is_instance_valid(_player_btn) and _player_selected >= 0 and _player_selected < _player_items.size():
		var label := str(_player_items[_player_selected].get("label", ""))
		_player_btn.text = (arrow + label) if _lang() == "a" else (label + arrow)


func _populate() -> void:
	var l := _lang()
	var rtl := l == "a"
	var align := HORIZONTAL_ALIGNMENT_RIGHT if rtl else HORIZONTAL_ALIGNMENT_LEFT
	var char_map: Dictionary = CHAR_NAMES.get(_game, CHAR_NAMES["joey"])
	var char_name := str(char_map.get(l, char_map.get("e", _game)))

	_title_lbl.text = _tr(
		"⚔ التدرج والمجموعات الجاهزة · %s" % char_name,
		"⚔ Dificultad y Mazos · %s" % char_name,
		"⚔ Offline Difficulty & Decks · %s" % char_name
	)
	_subtitle_lbl.text = _tr(
		"اختر التدرج ومستواه، أو حدد مجموعة جاهزة للخصم في المبارزات الأوفلاين.",
		"Elige la escala y su nivel, o un mazo predefinido para el rival en modo offline.",
		"Pick the progression and its level, or a preset deck for the rival in offline duels."
	)
	_diff_lbl.text = _tr("1. مستوى صعوبة الخصم:", "1. Dificultad del rival:", "1. Opponent Difficulty:")
	_rival_lbl.text = _tr("2. مجموعة الخصم الجاهزة:", "2. Mazo predefinido del rival:", "2. Opponent Preset Deck:")
	_reset_btn.text = _tr("إعادة للافتراضي", "Restablecer", "Reset Default")
	_save_btn.text = _tr("حفظ وإغلاق", "Guardar", "Save & Close")

	for lbl in [_title_lbl, _subtitle_lbl, _diff_lbl, _rival_lbl, _prog_note]:
		lbl.horizontal_alignment = align

	_style_selector_button(_diff_btn)
	_style_selector_button(_rival_btn)

	var saved_prog := LauncherSettings.get_offline_progression(_game) if is_instance_valid(LauncherSettings) else "orig"
	var saved_rival := LauncherSettings.get_offline_rival_deck(_game) if is_instance_valid(LauncherSettings) else ""

	var preset_key := "ar" if l == "a" else ("es" if l == "s" else "en")

	# 1. Progression: three entries, never a list of levels.
	_diff_items.clear()
	_diff_selected = 0
	for i in PROGRESSION_OPTIONS.size():
		var opt: Dictionary = PROGRESSION_OPTIONS[i]
		_diff_items.append({"id": str(opt["id"]), "label": str(opt.get(l, opt["e"]))})
		if str(opt["id"]) == saved_prog:
			_diff_selected = i
	_apply_row_labels()
	# 2. Rival preset decks: the original ladder's eight decks. The new progression's groups are not
	# listed here any more: thirty-six decks per duelist cannot live in this panel, and the
	# progression hands out the next unbeaten group of its level by itself.
	_rival_items.clear()
	_rival_items.append({"path": "", "label": _tr("عشوائي حسب مستوى الصعوبة", "Aleatorio según dificultad", "Random by difficulty"), "group": ""})
	_rival_selected = 0
	var original_group := _tr("التدرج الأصلي · 8 مستويات", "Escala original · 8 niveles", "Original ladder · 8 levels")
	# A deck a player recognises: the preset's own name in this language, never the file stem.
	var deck_names := {}
	for entry: Dictionary in RivalDeckChoice.available_presets(_game, false):
		deck_names[str(entry.get("path", ""))] = str(entry.get(preset_key, entry.get("en", "")))
	for level in range(1, DuelLevel.MAX_LEVEL + 1):
		var dpath := DuelLevel.deck_for(_game, level)
		if dpath == "":
			continue
		var idx := _rival_items.size()
		var dname := str(deck_names.get(dpath, ""))
		if dname == "":
			dname = str(LADDER_DECK_NAMES.get(dpath, {}).get(preset_key, ""))
		if dname == "":
			dname = dpath.get_file().get_basename()
		_rival_items.append({"path": dpath, "label": "L%d · %s" % [level, dname], "group": original_group})
		if dpath == saved_rival:
			_rival_selected = idx
	# The older preset decks stay, below the ladders, as they were.
	for entry: Dictionary in RivalDeckChoice.available_presets(_game, true):
		var p := str(entry.get("path", ""))
		var label := str(entry.get(preset_key, entry.get("en", p.get_file())))
		var idx3 := _rival_items.size()
		_rival_items.append({"path": p, "label": label, "group": _tr("مجموعات أخرى", "Otros mazos", "Other decks")})
		if p == saved_rival:
			_rival_selected = idx3
	# The user's own decks (active deck + decks saved in the deck editor) can also be the rival.
	for entry: Dictionary in RivalDeckChoice.my_decks():
		var p := str(entry.get("path", ""))
		var label: String
		if str(entry.get("kind", "")) == "active":
			label = "📁 " + _tr("مجموعتي النشطة", "Mi mazo activo", "My active deck")
		else:
			label = "📁 " + str(entry.get("label", ""))
		var idx4 := _rival_items.size()
		_rival_items.append({"path": p, "label": label, "group": _tr("مجموعاتي", "Mis mazos", "My decks")})
		if p == saved_rival:
			_rival_selected = idx4

	# 3. Player deck: no longer a choice; the duel always uses the deck editor deck.
	_player_items.clear()
	_player_selected = 0

	_refresh_selector_texts()


func _on_reset() -> void:
	if is_instance_valid(LauncherSettings):
		LauncherSettings.set_offline_setup(_game, "orig", "", "")
	_populate()
	_refresh_selector_texts()
	if is_instance_valid(Audio):
		Audio.play_sfx("%s/voice/internal/return.wav" % _game)
	_refresh_trigger_label()


## The progression the selector currently points at.
func _progression_id() -> String:
	if _diff_items.is_empty():
		return "orig"
	var i := clampi(_diff_selected, 0, _diff_items.size() - 1)
	return str(_diff_items[i].get("id", "orig"))


## Row numbers follow what is on screen: progression, then the rival deck.
func _apply_row_labels() -> void:
	_diff_lbl.text = "1. %s" % _tr("التدرج:", "Escala:", "Progression:")
	_rival_lbl.text = "2. %s" % _tr("مجموعة الخصم الجاهزة:", "Mazo predefinido del rival:", "Opponent Preset Deck:")
	var note: Dictionary = PROGRESSION_NOTES.get(_progression_id(), {})
	var text := str(note.get(_lang(), note.get("e", "")))
	# The new progression hands the next stage out by itself, so this panel never lists the stages. Each
	# stage still has a name in the player's language (NEW_LADDER_NAMES), and a name nobody shows is copy
	# that rots - which is what the table above spent three languages on. The registry's own line stays
	# as the fallback, the way the table's comment says it should.
	if _progression_id() == NewLadder.PROGRESSION_NEW:
		var stage := _next_stage_name()
		if stage != "":
			if text == "":
				text = stage
			else:
				text = "%s · %s" % [text, stage]
	_prog_note.text = text


## The stage the new progression is about to hand out, in the player's language, with the registry's
## own engine line as the fallback when the table has no entry for it.
func _next_stage_name() -> String:
	var group: Dictionary = NewLadder.next_group(_game)
	if group.is_empty():
		return ""
	var preset_key := "ar" if _lang() == "a" else ("es" if _lang() == "s" else "en")
	var named := str(NEW_LADDER_NAMES.get(str(group.get("path", "")), {}).get(preset_key, ""))
	if named != "":
		return named
	return str(group.get("engine", ""))


func _on_save() -> void:
	var diff_idx := clampi(_diff_selected, 0, maxi(0, _diff_items.size() - 1))
	var diff_id := str(_diff_items[diff_idx].get("id", "orig")) if diff_idx < _diff_items.size() else "orig"
	var rival_idx := clampi(_rival_selected, 0, maxi(0, _rival_items.size() - 1))
	var rival_path := str(_rival_items[rival_idx].get("path", "")) if rival_idx < _rival_items.size() else ""
	if is_instance_valid(LauncherSettings):
		LauncherSettings.set_offline_setup(_game, diff_id, rival_path, "")
	if is_instance_valid(Audio):
		Audio.play_sfx("%s/voice/internal/decide.wav" % _game)
	close_modal()


func _center_panel() -> void:
	if _panel == null or not is_instance_valid(_panel):
		return
	var vp := get_viewport()
	if vp == null:
		return
	var vp_size := vp.get_visible_rect().size
	if vp_size.x <= 0.0 or vp_size.y <= 0.0:
		return
	var target_w := minf(560.0, vp_size.x - 24.0)
	_panel.custom_minimum_size = Vector2(target_w, 0.0)
	_panel.reset_size()
	var sz := _panel.get_combined_minimum_size()
	sz.x = clampf(maxf(sz.x, target_w), 300.0, vp_size.x - 16.0)
	sz.y = minf(sz.y, vp_size.y - 24.0)
	_panel.size = sz
	_panel.position = Vector2(
		roundf((vp_size.x - sz.x) * 0.5),
		roundf((vp_size.y - sz.y) * 0.5)
	)


func _process(_delta: float) -> void:
	if _unlock_note_t > 0.0:
		_unlock_note_t -= _delta
		if _unlock_note_t <= 0.0:
			_unlock_note.hide()
	var vp := get_viewport()
	if vp != null:
		var bounds: Rect2 = vp.get_visible_rect()
		_trigger_btn.position = Vector2(bounds.end.x - _trigger_btn.size.x - 12.0, bounds.position.y + 10.0)
	_trigger_btn.visible = _allow_trigger and not _modal_open and not Game.has_active_root_dialog()
	_unlock_btn.position = _trigger_btn.position + Vector2(0, _trigger_btn.size.y + 8.0)
	_unlock_btn.visible = _trigger_btn.visible
	_unlock_note.position = _unlock_btn.position + Vector2(_unlock_btn.size.x - _unlock_note.size.x, _unlock_btn.size.y + 6.0)
	if not _unlock_btn.visible:
		_unlock_note.hide()


func _input(event: InputEvent) -> void:
	if _modal_open:
		if event is InputEventKey and event.pressed and not event.echo and (event as InputEventKey).keycode == KEY_ESCAPE:
			get_viewport().set_input_as_handled()
			if _picker_open:
				_close_picker()
			else:
				close_modal()
		return
	if not _trigger_btn.visible or bool(event.get_meta("platform_touch", false)):
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and _unlock_btn.get_global_rect().has_point(event.position):
		get_viewport().set_input_as_handled()
		if event.pressed:
			press_unlock()
		return
	if event is InputEventMouseMotion:
		var over: bool = _trigger_btn.get_global_rect().has_point(event.position)
		_trigger_btn.add_theme_stylebox_override("normal", _trigger_press if _trigger_pressed else (_trigger_hover if over else _trigger_normal))
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		var over: bool = _trigger_btn.get_global_rect().has_point(event.position)
		if event.pressed:
			if over:
				_trigger_pressed = true
				_trigger_btn.add_theme_stylebox_override("normal", _trigger_press)
				get_viewport().set_input_as_handled()
		elif _trigger_pressed:
			_trigger_pressed = false
			_trigger_btn.add_theme_stylebox_override("normal", _trigger_hover if over else _trigger_normal)
			get_viewport().set_input_as_handled()
			if _trigger_btn.get_global_rect().grow(4.0).has_point(event.position):
				if is_instance_valid(Audio):
					Audio.play_sfx("%s/voice/internal/decide.wav" % _game)
				open_for_game(_game)
