extends Node2D
## Nivel del duelista en la pantalla de modo de duelo (مبارزة فردية / مباراة كاملة).
##
## Va centrado bajo el titulo, en la banda libre entre el logo y el panel del menu: 6 px por
## encima del borde superior del panel, 242x14. El rect se calcula desde el rect del panel de
## cada personaje (title_screen._open_menu), no desde una posicion fija: el panel de Joey es
## 400x200 en (200,320) y el de Kaiba 347x240 en (227,330).
const WIDTH := 242.0
const HEIGHT := 14.0
const GAP := 6.0
const FONT_SIZE := 12

var game := "yugi"
## The band this strip paints into. Defaults to the menu strip's own 242x14 box; the duel submenu
## widens it to the panel header so the level reads as part of the panel.
var box := Vector2(WIDTH, HEIGHT)
## true prints board_line() instead of text(): the duel submenu has to agree with the in-duel
## badge, which reads board_line(), so a picked deck or a tier says the same thing in both places.
var use_board_line := false


## Places the strip inside a band that belongs to a panel (the duel submenu header).
func place_in_band(game_id: String, band: Rect2) -> void:
	game = game_id
	position = band.position
	box = band.size
	use_board_line = true
	z_index = 95
	queue_redraw()


## `panel_pos` y `panel_size` son el rect real del panel del menu de duelo.
func setup(game_id: String, panel_pos: Vector2, panel_size: Vector2) -> void:
	game = game_id
	position = Vector2(panel_pos.x + (panel_size.x - WIDTH) * 0.5, panel_pos.y - GAP - HEIGHT)
	z_index = 95
	queue_redraw()


## A difficulty tier replaces the ladder for the coming duel: no progress is credited.
func _tier_chosen() -> bool:
	if not is_instance_valid(LauncherSettings):
		return false
	return str(LauncherSettings.get_offline_tier(game)) in ["easy", "normal", "hard", "expert"]


## A deck picked in the setup is the deck the duel plays, so the ladder level no longer describes
## the duel and the strip must not print it. Same rule the duel follows (Game.choose_rival_deck).
func _deck_chosen() -> bool:
	if not is_instance_valid(LauncherSettings):
		return false
	var p := str(LauncherSettings.get_offline_rival_deck(game)).strip_edges()
	if p == "" or RivalDeckChoice.is_new_deck_random(p):
		return false
	return RivalDeckChoice.is_my_deck(p) or RivalDeckChoice.is_available(p)


## Either one takes the ladder away, so the strip and the board badge say so.
func _chosen_deck() -> bool:
	return _tier_chosen() or _deck_chosen()


func text() -> String:
	if _chosen_deck():
		if Assets.lang == "a":
			return "مجموعة مختارة · بدون تقدم"
		if Assets.lang == "s":
			return "Mazo elegido · sin avance"
		return "Chosen deck · no progress"
	return ladder_text()


## The short form a small panel can hold: the level and its progress, or a marker when a picked
## deck replaces the ladder. The board badge and the match-mode screen both print this, so the two
## screens cannot drift apart.
func board_line() -> String:
	if _chosen_deck():
		return _marker()
	return ladder_text()


## The match-mode screen keeps the level counter when only a tier is set. The tier already has its
## own band there (الصعوبة · <tier>), so the counter is not competing with it: the strip used to
## replace the counter with the marker, and the level vanished from the screen. A deck actually
## picked in the setup still replaces the ladder, so that case still prints the marker.
func mode_screen_line() -> String:
	if _deck_chosen():
		return _marker()
	return ladder_text()


func _marker() -> String:
	if Assets.lang == "a":
		return "مجموعة مختارة"
	if Assets.lang == "s":
		return "Mazo elegido"
	return "Chosen deck"


## Arabic-Indic digits keep a level-and-fraction line inside one right-to-left run. Western digits
## next to an Arabic label split the line into runs, and the number then lands on the wrong side.
static func arabic_digits(text: String) -> String:
	var out := text
	for i in 10:
		out = out.replace(str(i), "٠١٢٣٤٥٦٧٨٩"[i])
	return out


## The level and its progress, with no chosen-deck branch. The board badge prints only this: its
## free band is 106 px wide and the chosen-deck line measures 166, so that line stays on the strip.
func ladder_text() -> String:
	var fresh := NewLadder.is_active(game)
	var level := NewLadder.current(game) if fresh else DuelLevel.current(game)
	var done := NewLadder.beaten_count(game) if fresh else DuelLevel.beaten_count(game)
	var total := NewLadder.total_cells(game) if fresh else DuelLevel.total_cells(game)
	# A fraction over zero groups ("0/0") is what made this look broken, and the original ladder's
	# one-group levels only ever read 0/1 or 1/1, which says nothing. Where a progression has no
	# group count, or the level holds a single group, print the level alone.
	if total <= 1:
		if Assets.lang == "a":
			return arabic_digits("المستوى %d" % level)
		if Assets.lang == "s":
			return "Nivel %d" % level
		return "Level %d" % level
	if Assets.lang == "a":
		# The Arabic-Indic zero is a dot, and beside the slash it reads as a second digit: at 1x the
		# fraction ٠/٤ is read as ٤٠. Padding the slash with spaces fixes the gap but a space breaks
		# the number run, and the fraction then comes out reversed (٤/٠) - measured on this font, not
		# guessed. So the padded fraction is held in a left-to-right override: the gap grows, the
		# order stays 0 then 4. Arabic only; the English and Spanish lines are byte-identical.
		return arabic_digits("المستوى %d · \u202D%d\u2009/\u2009%d\u202C" % [level, done, total])
	if Assets.lang == "s":
		return "Nivel %d · %d/%d" % [level, done, total]
	return "Level %d · %d/%d" % [level, done, total]


func _draw() -> void:
	var size := box
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.04, 0.06, 0.11, 0.86), true)
	draw_rect(Rect2(0.5, 0.5, size.x - 1.0, size.y - 1.0), Color(0.80, 0.66, 0.30, 0.90), false, 1.0)
	var font := Assets.ui_font(700)
	var label := board_line() if use_board_line else text()
	var width := font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE).x
	var baseline := (size.y + font.get_ascent(FONT_SIZE) - font.get_descent(FONT_SIZE)) * 0.5
	draw_string(font, Vector2((size.x - width) * 0.5, baseline), label,
			HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE, Color(0.98, 0.92, 0.72))
