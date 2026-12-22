extends Node
## Cell: LA LISTA DE LA MANO TIENE CONTADOR Y ENTRADAS.
##
## SITE UNDER TEST: duel/core/duel_port_a.gd f407580 (FUN_00407580), the branch that fills the
## selection list. Until 2026-12-22 it covered loc 0xc..0xf and -1 only, so a list opened for the
## HAND (loc 11) got no count and no entries: the window opened, drew a frame with empty slots, and
## the duel waited behind it. duel_list_window.setup had no layout for loc 11 either.
##
## WHAT IT MEASURES, on a real Duel with no content pack (the port only reads and writes memory):
##   hand_count      f407580(p, 11, 0, 0) leaves the count equal to the hand size.
##   hand_entries    each entry returns the card index that sits in the hand table.
##   hand_open       the window record the engine publishes is for loc 11 and that player.
##   deck_unchanged  the neighbouring branch (loc 13 = deck) still fills its own count and entries,
##                   so the new branch did not take anything from the ones already ported.
##   layout_named    duel_list_window resolves a layout name for loc 11 (source-level: the map has
##                   an entry for 0xb), so the window has a file to draw from.
##
## WHAT IT DOES NOT MEASURE: what the window looks like. The layout file is content, and there is no
## pack on this box; the visual check is the fixture zz_hand_list_rows.json on a box that has one.
##
## RUN: xvfb-run -a <godot> --path game res://tests/zz_hand_list_rows_cell.tscn

var _fails := 0
var _checks := 0


func _check(name: String, ok: bool, detail := "") -> void:
	_checks += 1
	if not ok:
		_fails += 1
	print("%s %s %s" % ["PASS" if ok else "FAIL", name, detail])


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	var d: Duel = Duel.new(CardTables.new())
	# The hand table and counter are the ones the port already uses for draw and discard:
	# duel_prims.gd:415 m.u8(0xa11946 + q) and :134 0xa11fb8 + q + i * 4. p0 means q = 0.
	d.m.set_u8(0xa11946, 3)
	for i in 3:
		d.m.set_u32(0xa11fb8 + i * 4, 1000 + i)

	d.f407580(0, 11, 0, 0)
	_check("hand_count", d.f4073e0() == 3, "n=%d" % d.f4073e0())
	_check("hand_entries", d.f4073f0(0) == 1000 and d.f4073f0(1) == 1001 and d.f4073f0(2) == 1002,
		"%d,%d,%d" % [d.f4073f0(0), d.f4073f0(1), d.f4073f0(2)])
	var lo: Dictionary = d.list_open
	_check("hand_open", int(lo.get("loc", -1)) == 11 and int(lo.get("p", -1)) == 0, str(lo))

	# The neighbour that was already ported: loc 13 (0xd) is the deck, count at 0xa11947 and the
	# table at 0xa120f8. It must be untouched by the new branch.
	d.m.set_u8(0xa11947, 2)
	d.m.set_u32(0xa120f8, 2000)
	d.m.set_u32(0xa120f8 + 4, 2001)
	d.f407580(0, 13, 0, 0)
	_check("deck_unchanged", d.f4073e0() == 2 and d.f4073f0(0) == 2000 and d.f4073f0(1) == 2001,
		"n=%d e0=%d e1=%d" % [d.f4073e0(), d.f4073f0(0), d.f4073f0(1)])

	var src: String = (load("res://scenes/duel/duel_list_window.gd") as Script).source_code
	var named := src.contains('0xb: "selectlist"')
	_check("layout_named", named, "map_has_0xb=%s" % str(named))

	print("EXIT fails=%d checks=%d" % [_fails, _checks])
	get_tree().quit(1 if _fails > 0 else 0)
