extends Node

## Does a repaint that needs a NEW sprite get a full rebuild, and is a hand row drawn short recorded
## as short? One cell, two holes, and no touch anywhere in it.
##
##   HOLE 1  replay_viewer._advance_visual (:245-246) chose light vs full from the table revision and
##           the rival hand only, while the trigger on the same line also fires for `hands_changed`,
##           a flight that ended (`was_busy`), an overlay that went away and `visual_state_changed`.
##           A light redraw returns at :1233 before anything is created, so the object that just
##           stopped being `moving` had no sprite until a full redraw - and in a quiet board the only
##           full redraw left is the input path (:941-955). That is "it appears when I touch the
##           screen", hand and field, 1.10.5, Joey.
##   HOLE 2  _drawn_hand_counts was written from _hand_counts at :1375 even when a card was skipped
##           as `moving` at :1333, so the light guard at :1237 believed the row was current and never
##           rebuilt it again.
##
## The reference has ONE `_redraw()` (ref replay_viewer.gd:799) and every trigger gets a full
## rebuild, so neither hole can exist there.
##
## TWO KINDS OF ARM:
##   DECISION ARMS  run anywhere, no data pack. They assert the two rules.
##   SPRITE ARMS    run only with the game data: `-- --data=<root holding common/duel/yugi_image.bin>`.
##                  They stand up a real duel, put a card in flight, end the flight, and require the
##                  sprite to exist with NO touch. Without --data they print NOT RUN and the cell
##                  exits 3 (incomplete), never 0.
##
## On 9b362e7 (before the fix) the decision arms are RED, each naming its hole; on the fix they are
## green and the sprite arms are what completes the run.

const VIEWER := preload("res://scenes/duel/replay_viewer.gd")
const CARD_A := 2555
const CARD_B := 2556

var _checks := 0
var _fails := 0
var _sprite_ran := false
var _viewer: Node = null

## The lane that runs this has the data pack: `-- --data=<root holding common/duel/yugi_image.bin>`.
func _data_arg() -> String:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--data="):
			return arg.trim_prefix("--data=")
	return ""

## A static function is not reachable through has_method() on the class, so ask the script for its
## method list. Missing means the decision is still inline, which is the red this cell exists for.
static func _has_static(script: Script, name: String) -> bool:
	for m: Dictionary in script.get_script_method_list():
		if String(m.get("name", "")) == name: return true
	for m: Dictionary in script.get_method_list():
		if String(m.get("name", "")) == name: return true
	return false

## Dynamic on purpose: a static call written `VIEWER.foo()` is resolved at PARSE time, so on a tree
## where the helper does not exist this whole file fails to load and the cell goes red for the wrong
## reason (measured on 9b362e7: parse errors, no RESULT line). Through an Object-typed local the file
## loads and the red names the hole.
static func _call(script: Script, name: String, args: Array) -> Variant:
	var as_object: Object = script
	return as_object.callv(name, args)

static func _needs_full(a: bool, b: bool, c: bool, d: bool) -> bool:
	return bool(_call(VIEWER, "repaint_needs_full", [a, b, c, d]))

static func _row_record(layout: int, drawn: int) -> int:
	return int(_call(VIEWER, "drawn_row_record", [layout, drawn]))

func _check(name: String, ok: bool, detail := "") -> void:
	_checks += 1
	if ok:
		print("  ok   %s" % name)
	else:
		_fails += 1
		print("  FAIL %s%s" % [name, "" if detail == "" else "  -> " + detail])

## Hand-row sprites for player 0. `_hand_sprites` entries are [key, node, pos] with key p*256+i.
func _hand_sprites(p: int) -> int:
	var n := 0
	for entry: Array in _viewer._hand_sprites:
		if int(entry[0]) / 256 == p: n += 1
	return n

func _ready() -> void:
	print("== repaint_holes: a repaint that needs a new sprite must be a full rebuild, and a row drawn short must be recorded short")

	print("-- HOLE 1: the light/full decision")
	if not _has_static(VIEWER, "repaint_needs_full"):
		_checks += 1
		_fails += 1
		print("  FAIL hole 1 - repaint_needs_full does not exist: the choice is still inline in _advance_visual (:245-246) and cannot be asserted")
	else:
		_check("a flight that ENDS needs a full rebuild",
				_needs_full(false, false, false, true),
				"a state change alone was choosing a light redraw, which creates no sprite")
		_check("the hand row changing needs a full rebuild",
				_needs_full(true, false, false, false), "hands_changed alone")
		_check("a table revision needs a full rebuild",
				_needs_full(false, true, false, false), "table_changed alone")
		_check("the rival hand reveal needs a full rebuild",
				_needs_full(false, false, true, false), "visibility_changed alone")
		_check("a mid-flight continuation may stay light",
				not _needs_full(false, false, false, false),
				"a continuing flight creates nothing, so the light path is still allowed")

	print("-- HOLE 2: what a row records as drawn")
	if not _has_static(VIEWER, "drawn_row_record"):
		_checks += 1
		_fails += 1
		print("  FAIL hole 2 - drawn_row_record does not exist: the record is still written from _hand_counts (:1375) whether or not the row was drawn")
	else:
		_check("a row with one card in flight is recorded SHORT, not at full count",
				_row_record(4, 3) == -1, "layout 4, drawn 3 -> %d" % _row_record(4, 3))
		_check("a fully drawn row is recorded at its count",
				_row_record(4, 4) == 4, "layout 4, drawn 4 -> %d" % _row_record(4, 4))
		_check("an empty row is recorded as drawn",
				_row_record(0, 0) == 0, "layout 0, drawn 0 -> %d" % _row_record(0, 0))
		_check("a row drawn short keeps the light guard from returning early",
				not (4 == _row_record(4, 3)),
				"the guard at :1237 compares _hand_counts with this record; -1 can never match")

	_sprite_arms()

	if not _sprite_ran:
		print("!! SPRITE ARMS DID NOT RUN: no --data, so 'the card ends up drawn with no touch' is unproven. Pass -- --data=<data root>.")
	print("RESULT %s fails=%d checks=%d sprite_arms=%s" % [
			"RED" if _fails > 0 else ("GREEN" if _sprite_ran else "DECISION-GREEN"),
			_fails, _checks, "RAN" if _sprite_ran else "NOT RUN"])
	get_tree().quit(1 if _fails > 0 else (0 if _sprite_ran else 3))


## The arms that need card art and the data pack: does the row actually END with a sprite, with no
## touch anywhere in the arm? One for the hand row (hole 2), one for a field card (hole 1).
func _sprite_arms() -> void:
	var data := _data_arg()
	if data == "":
		return
	var duel: Duel = Duel.create(data, "yugi")
	if duel == null:
		print("  !! Duel.create failed on %s - sprite arms NOT RUN" % data)
		return
	var vp := SubViewport.new()
	vp.size = Vector2i(1050, 600)
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(vp)
	_viewer = VIEWER.new("yugi", "replay")
	_viewer._duel = duel
	vp.add_child(_viewer)
	if _viewer._visual == null: _viewer._setup_presentation()
	_viewer._visual.reset(duel)
	_sprite_ran = true
	print("-- SPRITE ARMS on %s" % data)

	# S1, the hand row: two cards in the row, the second one still in flight.
	var pl0: int = DuelMem.pl(0)
	for i in 2:
		var cid: int = CARD_A if i == 0 else CARD_B
		duel.m.set_u16(pl0 + DuelMem.P_HAND + i * 4, duel.f401ad0(cid) & 0xfff)
	duel.m.set_u8(pl0 + DuelMem.P_HAND_N, 2)
	_viewer._visual.table.hand[0] = [
		{"card": CARD_A, "face": true},
		{"card": CARD_B, "face": true, "moving": true}]
	_viewer._hand_counts[0] = 2
	_viewer._redraw()
	_check("S1 a hand card still in flight is not drawn yet",
			_hand_sprites(0) == 1, "%d sprites for a row of 2" % _hand_sprites(0))
	_check("S1 a row drawn short is recorded SHORT, so the light guard cannot trust it",
			int(_viewer._drawn_hand_counts[0]) == -1,
			"recorded %d" % int(_viewer._drawn_hand_counts[0]))
	_viewer._visual.table.hand[0][1].erase("moving")
	_viewer._redraw(true)
	_check("S1 the card is drawn after its flight ends, with NO touch",
			_hand_sprites(0) == 2, "%d sprites for a row of 2" % _hand_sprites(0))

	# S2, a field card: the same shape one surface over.
	_viewer._redraw()
	var baseline: int = _viewer._board.get_children().size()
	_viewer._visual.table.field[0][0] = {"card": CARD_A, "face": true, "defense": false, "owner": 0, "moving": true}
	_viewer._redraw()
	_check("S2 a field card still in flight is not drawn by the board",
			_viewer._board.get_children().size() == baseline,
			"%d children vs baseline %d" % [_viewer._board.get_children().size(), baseline])
	_viewer._visual.table.field[0][0].erase("moving")
	# The decision the viewer makes for a flight that ended, applied to the real redraw.
	_viewer._redraw(not _needs_full(false, false, false, true))
	_check("S2 the card is drawn once its flight ends, with NO touch",
			_viewer._board.get_children().size() == baseline + 1,
			"%d children vs baseline %d" % [_viewer._board.get_children().size(), baseline])
