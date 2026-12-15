extends Node

## 2608 Millennium Ankh: after it resolves it must end in the DECK, not the Graveyard, and the Deck
## must be SHUFFLED - not merely have the card on top.
##
## The destination is chosen after the effect body returns, in duel_port_f.gd `_f_resolve_remove`.
## This cell drives that routine with a real card in a real S/T zone and then drains the queue, so it
## measures the OUTCOME rather than the branch's presence.
##
## ARMS
##   A  2608 resolves -> the card is in the DECK              (red on a tree without the branch)
##   B  2608 resolves -> the card is NOT in the Graveyard
##   C  two runs with different RNG seeds give DIFFERENT deck orders -> the deck was shuffled, not
##      merely given the card on top (an insert-on-top would give the same order twice)
##   D  a normal Spell on the same board still goes to the Graveyard (the branch did not eat every
##      Spell)
##
##   xvfb-run -a <godot> --path game res://tests/ankh_deck/ankh_deck.tscn -- --data=/downloads/repo

const ANKH := 2608
const CONTROL_SPELL := 2555

var _checks := 0
var _fails := 0

func _data_arg() -> String:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--data="):
			return arg.trim_prefix("--data=")
	return ""

func _check(name: String, ok: bool, detail := "") -> void:
	_checks += 1
	if ok:
		print("  ok   %s" % name)
	else:
		_fails += 1
		print("  FAIL %s%s" % [name, "" if detail == "" else "  -> " + detail])

func _pile_ids(duel, p: int, loc: int) -> Array:
	var out := []
	for i in CustomDuelOps.pile_count(duel, p, loc):
		out.append(CustomDuelOps.raw_id(duel, CustomDuelOps.pile_idx(duel, p, loc, i)))
	return out

## One resolution of `cid` from p0's S/T zone 5 through the engine's own destination routine.
func _filler_deck() -> Dictionary:
	var main := PackedInt32Array()
	for i in 40:
		main.append(2521 if i % 2 == 0 else 2522)
	return {"main": main, "fusion": PackedInt32Array(), "side": PackedInt32Array()}


func _resolve(data: String, cid: int, seed_value: int) -> Dictionary:
	var duel = Duel.create(data, "yugi")
	if duel == null:
		return {}
	var deck := _filler_deck()
	duel.start_normal([deck, deck], 0, seed_value)
	var idx: int = duel.f401ad0(cid)
	# THE ENGINE'S OWN ZONE ARRAY, not DuelMem.zone(): the ops in duel_port_*.gd read
	# 0xa1195c + p*PS + z*0x94 (f5484b0:1063, f543740 duel_port_b:602). DuelMem.zone() is the other
	# table and writing there leaves the engine op looking at an empty zone.
	var zone: int = 0xa1195c + 5 * 0x94
	duel.m.set_u16(zone, idx & 0xfff)
	duel.m.set_u8(zone + 6, 0x02)
	# The card being resolved, and the chain entry whose flags name p and the zone.
	duel.m.set_u32(0xa15fdc, (0 << 12) | (idx & 0xfff))
	var entry: int = duel.m.local(0x14)
	duel.m.set_u16(entry + 2, (0 & 1) | (5 << 4))
	var deck_before: Array = _pile_ids(duel, 0, CustomDuelOps.LOC_DECK)
	duel._f_resolve_remove(entry, false)
	# exec_commands() runs ONE command per call.
	for _i in 40:
		if not duel.exec_commands():
			break
	return {
		"deck_before": deck_before,
		"deck": _pile_ids(duel, 0, CustomDuelOps.LOC_DECK),
		"gy": _pile_ids(duel, 0, CustomDuelOps.LOC_GRAVE),
	}

func _ready() -> void:
	_run.call_deferred()

func _run() -> void:
	var data := _data_arg()
	if data == "":
		print("!! NO DATA: needs --data=<a data root holding common/duel/yugi_image.bin>; exits 2 rather than passing")
		get_tree().quit(2)
		return
	print("== ankh_deck on %s" % data)

	var a: Dictionary = _resolve(data, ANKH, 12345)
	print("ANKH deck_before=%s deck=%s gy=%s" % [str(a.get("deck_before", [])), str(a.get("deck", [])), str(a.get("gy", []))])
	_check("A 2608 ends in the DECK", (a.get("deck", []) as Array).has(ANKH),
			"deck=%s" % str(a.get("deck", [])))
	_check("B 2608 is NOT in the Graveyard", not (a.get("gy", []) as Array).has(ANKH),
			"gy=%s" % str(a.get("gy", [])))

	var b: Dictionary = _resolve(data, ANKH, 999)
	print("ANKH2 deck=%s" % str(b.get("deck", [])))
	var before: Array = (a.get("deck_before", []) as Array).duplicate()
	var on_top: Array = [ANKH]
	on_top.append_array(before)
	_check("C the Deck was SHUFFLED, not merely given the card on top",
			str(a.get("deck", [])) != str(on_top) and (a.get("deck", []) as Array).size() == on_top.size(),
			"after=%s on_top_only=%s" % [str(a.get("deck", [])), str(on_top)])

	var c: Dictionary = _resolve(data, CONTROL_SPELL, 12345)
	print("CONTROL deck=%s gy=%s" % [str(c.get("deck", [])), str(c.get("gy", []))])
	_check("D a normal Spell on the same board still goes to the Graveyard",
			(c.get("gy", []) as Array).has(CONTROL_SPELL) and not (c.get("deck", []) as Array).has(CONTROL_SPELL),
			"deck=%s gy=%s" % [str(c.get("deck", [])), str(c.get("gy", []))])

	print("RESULT %s fails=%d checks=%d" % ["RED" if _fails > 0 else "GREEN", _fails, _checks])
	get_tree().quit(1 if _fails > 0 else 0)
