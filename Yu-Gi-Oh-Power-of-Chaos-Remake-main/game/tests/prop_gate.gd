extends SceneTree
## Build gate: every row must carry the shape its own fields claim, in its prop word.
##
## 2026-12-08: the gate now also reads the CLASS bits (18-19) against the row's monster_kind and the SPELL/TRAP
## SUBTYPE bits (17-19) against the row's subcategory, and reads ATK and DEF back against the row. The reason is
## 3625 Masked HERO Dian: its row says fusion in five fields (monster_kind, card_shape, frame_type,
## monster_card_types, classifications) and its prop said class 1, an effect monster. The engine never reads those
## five fields - `CustomDuelOps.is_extra_deck_monster` is `(prop >> 18) & 3 == 2` - so the card was not an Extra Deck
## monster: not Fusion Summonable, dealt to the main deck, and skipped by every caller of that test. The row formula
## every lane copies carries `| 0x40000`, which IS class 1, so every Fusion and every Ritual built with it lands the
## same way. 28 of the 124 HERO cards are Fusions, so this is a gate, not a repair.
##
## Class bits (monster): normal 0, effect 1, fusion 2, ritual 3. Subtype bits (spell/trap), measured over all 318
## non-monster rows in this pack with zero exceptions: normal 0, counter 1, field 2, equip 3, continuous 4,
## quick-play 5, ritual 6.
##
## The prop word is packed, and a monster whose level or attribute bits are zero is not a crash: it is a card that
## plays as a level-0 nothing, cannot be tributed, and never matches an attribute check. Five cards landed today with
## a prop word decoded by hand and nothing checking the shape of the next one, so this gate reads the bits back.
##
## Layout (measured against the rows that landed 2026-12-07, 3256 and 3259 among them):
##   bits 0-8    DEF / 10
##   bits 9-17   ATK / 10
##   bits 18-19  class
##   bits 20-24  type (race)
##   bits 25-28  level
##   bits 29-31  attribute
## Bit 15 is inside the ATK field's high end and is set on 208 of the 821 rows; this gate reads it and never writes
## it. Any change to that count is printed so it cannot move unnoticed.
##
## Run: godot --headless --path <game> --script res://tests/prop_gate.gd -- [--pack=<path>]
## Exit code 0 = every monster row is shaped, 1 = at least one is not (or the pack could not be read).

const MONSTER_ATTRS := {"dark": 2, "light": 1, "earth": 5, "wind": 6, "water": 3, "fire": 4, "divine": 7}
const CLASS_BITS := {"normal": 0, "effect": 1, "fusion": 2, "ritual": 3}
const SUBTYPE_BITS := {"normal": 0, "counter": 1, "field": 2, "equip": 3, "continuous": 4, "quickplay": 5, "ritual": 6}
const NON_MONSTERS := ["spell", "trap"]

## EFFECT-MONSTER BOUNDARY (2026-12-27). The class bits are normal/effect/fusion/ritual, which is NOT the printed rule
## ("an Effect Monster is any monster that is not a Normal Monster"): two class-2/3 monsters are not Effect Monsters,
## and nine more carry no ['effect'] label yet print effects. CustomDuelOps.is_effect_monster names the first group in
## NON_EFFECT_EXTRA_DECK_IDS; the second group is named here because a label-only rule would turn nine real Effect
## Fusions into non-Effect ones. THIS CHECK FAILS on any class-2/3 monster that is neither labelled 'effect' nor named
## in one of the two lists, so a new card has to be triaged instead of silently becoming an Effect Monster.
const NON_EFFECT_EXTRA_DECK_IDS := [2694, 3129]
const UNLABELLED_EFFECT_EXTRA_DECK_IDS := [2519, 2539, 2546, 2664, 3278, 3280, 3281, 3310, 3666]

var _failures := 0
var _rows := 0
var _monsters := 0
var _non_monsters := 0
var _bit15 := 0
var _effect_labelled := 0
var _non_effect_extra := 0
var _unlabelled_effect := 0


func _init() -> void:
	var pack_path := "res://assets/cards/extra_cards.json"
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--pack="):
			pack_path = arg.substr("--pack=".length())
	var text := FileAccess.get_file_as_string(pack_path)
	if text.is_empty():
		printerr("GATE ERROR: no se pudo leer %s" % pack_path)
		quit(1)
		return
	var parsed: Variant = JSON.parse_string(text)
	if not (parsed is Dictionary) or not (parsed as Dictionary).get("cards") is Array:
		printerr("GATE ERROR: %s no tiene una lista cards" % pack_path)
		quit(1)
		return
	var rows: Array = (parsed as Dictionary)["cards"]
	print("gate: pack=%s rows=%d" % [pack_path, rows.size()])
	for raw: Variant in rows:
		if raw is Dictionary:
			_check_row(raw as Dictionary)
	print("gate: rows=%d monsters=%d non_monsters=%d bit15_set=%d failures=%d" % [
		_rows, _monsters, _non_monsters, _bit15, _failures])
	print("gate: effect-monster boundary: class2/3 monsters labelled effect=%d non-effect(named)=%d unlabelled-but-effect(named)=%d" % [
		_effect_labelled, _non_effect_extra, _unlabelled_effect])
	if _failures == 0:
		print("PROP GATE PASS")
	else:
		print("PROP GATE FAIL failures=%d" % _failures)
	quit(1 if _failures > 0 else 0)


func _check_row(row: Dictionary) -> void:
	var iid := int(row.get("internal_id", 0))
	var prop := int(row.get("prop", 0))
	var attr_bits := (prop >> 29) & 0x7
	var level_bits := (prop >> 25) & 0xF
	var race_bits := (prop >> 20) & 0x1F
	var class_bits := (prop >> 18) & 0x3
	var subtype_bits := (prop >> 17) & 0x7
	var atk_bits := (prop >> 9) & 0x1FF
	var def_bits := prop & 0x1FF
	# Classify by CATEGORY first, then frame_type, and only then by the attribute field. Reading attribute first
	# misclassified 3690 Hero Medal and 3691 Legacy of a HERO as monsters: both are non-monster rows that still carry
	# a stray attribute field, and the engine does not read it for them (ctype comes from the prop, and theirs is 21
	# and 22). Two rows (3185, 3186) carry no attribute at all, which is why the attribute was read first originally.
	var shape := str(row.get("category", row.get("frame_type", ""))).to_lower()
	var name_attr := shape
	if not MONSTER_ATTRS.has(shape) and not (shape in NON_MONSTERS):
		name_attr = str(row.get("attribute", ""))
	if shape in NON_MONSTERS and str(row.get("attribute", "")) != "":
		print("gate: note: non-monster %d carries an attribute field '%s' the engine ignores" % [iid, str(row.get("attribute", ""))])
	_rows += 1
	if prop == 0:
		_fail(iid, "prop is 0: no level, no attribute, no race")
		return
	if (prop & (1 << 15)) != 0:
		_bit15 += 1

	if MONSTER_ATTRS.has(name_attr):
		_monsters += 1
		if level_bits == 0:
			_fail(iid, "monster with level bits 0 (attribute %s)" % name_attr)
		if attr_bits == 0:
			_fail(iid, "monster with attribute bits 0 (attribute %s)" % name_attr)
		if level_bits != 0 and level_bits != int(row.get("level", 0)):
			_fail(iid, "level bits %d but the row declares level %d" % [level_bits, int(row.get("level", 0))])
		if attr_bits != 0 and attr_bits != int(MONSTER_ATTRS[name_attr]):
			_fail(iid, "attribute bits %d but the row declares %s (bits %d)" % [
				attr_bits, name_attr, int(MONSTER_ATTRS[name_attr])])
		if race_bits == 0:
			_fail(iid, "monster with race bits 0")
		var kind := str(row.get("monster_kind", "")).to_lower()
		if CLASS_BITS.has(kind):
			if class_bits != int(CLASS_BITS[kind]):
				_fail(iid, "class bits %d but the row declares monster_kind '%s' (needs %d): the engine reads only these bits, so a %s row built with another class's constant is that other class to every effect that asks" % [
					class_bits, kind, int(CLASS_BITS[kind]), kind])
		else:
			_fail(iid, "monster_kind '%s' has no class bit in this engine" % kind)
		if class_bits == 2 or class_bits == 3:
			var cl_raw: Variant = row.get("classifications", [])
			var labelled := false
			if cl_raw is Array:
				for c: Variant in (cl_raw as Array):
					if str(c).to_lower() == "effect":
						labelled = true
						break
			if labelled:
				_effect_labelled += 1
			elif iid in NON_EFFECT_EXTRA_DECK_IDS:
				_non_effect_extra += 1
			elif iid in UNLABELLED_EFFECT_EXTRA_DECK_IDS:
				_unlabelled_effect += 1
			else:
				_fail(iid, "class %d monster is neither labelled ['effect'] nor named in one of the TWO lists this gate keeps: CustomDuelOps.NON_EFFECT_EXTRA_DECK_IDS (class-2/3 monsters that are NOT Effect Monsters) and UNLABELLED_EFFECT_EXTRA_DECK_IDS (class-2/3 monsters whose row carries no ['effect'] label but whose printed text does carry an effect sentence). Read the card's own text and put it in the right one - adding it to the wrong list either calls a non-Effect body an Effect Monster or makes a real Effect Fusion untargetable" % class_bits)
		var want_atk := int(row.get("atk", 0)) / 10
		if atk_bits != want_atk:
			_fail(iid, "atk bits %d but the row declares atk %d" % [atk_bits, int(row.get("atk", 0))])
		var want_def := int(row.get("defense", 0)) / 10
		if def_bits != want_def:
			_fail(iid, "def bits %d but the row declares defense %d" % [def_bits, int(row.get("defense", 0))])
	elif name_attr in NON_MONSTERS:
		_non_monsters += 1
		if level_bits != 0 or attr_bits != 0:
			_fail(iid, "%s row carrying monster bits: level=%d attribute=%d" % [name_attr, level_bits, attr_bits])
		var sub := str(row.get("subcategory", "")).to_lower()
		if SUBTYPE_BITS.has(sub):
			if subtype_bits != int(SUBTYPE_BITS[sub]):
				_fail(iid, "%s subtype bits %d but the row declares subcategory '%s' (needs %d)" % [
					name_attr, subtype_bits, sub, int(SUBTYPE_BITS[sub])])
		else:
			_fail(iid, "%s subcategory '%s' has no subtype bit in this engine" % [name_attr, sub])
	else:
		_fail(iid, "attribute '%s' is neither a monster attribute nor spell/trap" % name_attr)


func _fail(iid: int, why: String) -> void:
	_failures += 1
	printerr("PROP GATE: internal %d: %s" % [iid, why])
