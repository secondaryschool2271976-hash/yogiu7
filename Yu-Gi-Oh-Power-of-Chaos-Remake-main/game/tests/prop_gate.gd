extends SceneTree
## Build gate: every monster row must carry a real level and a real attribute in its prop word.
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
const NON_MONSTERS := ["spell", "trap"]

var _failures := 0
var _rows := 0
var _monsters := 0
var _non_monsters := 0
var _bit15 := 0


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
	var name_attr := str(row.get("attribute", ""))
	if name_attr == "":
		# Two rows (3185, 3186) carry no attribute field at all; they are spells by frame_type and category.
		# Read the shape from there rather than failing a row that is merely quiet about it.
		var shape := str(row.get("frame_type", row.get("category", "")))
		name_attr = shape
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
	elif name_attr in NON_MONSTERS:
		_non_monsters += 1
		if level_bits != 0 or attr_bits != 0:
			_fail(iid, "%s row carrying monster bits: level=%d attribute=%d" % [name_attr, level_bits, attr_bits])
	else:
		_fail(iid, "attribute '%s' is neither a monster attribute nor spell/trap" % name_attr)


func _fail(iid: int, why: String) -> void:
	_failures += 1
	printerr("PROP GATE: internal %d: %s" % [iid, why])
