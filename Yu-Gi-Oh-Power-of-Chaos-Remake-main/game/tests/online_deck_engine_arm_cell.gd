extends Node
## Cell: the ENGINE-START ARM of the online deck refusal. A network duel whose deck cannot be loaded
## must not start, and the engine must say WHICH player's deck stopped it.
##
##   godot --headless --path . res://tests/online_deck_engine_arm_cell.tscn -- --data=<data dir>
##
## This is the arm that needs the card pack: `Duel.create()` reads common/bin/card_*.bin from the data
## dir. Without a pack the cell says so and exits 2 - it does not pass, because a run that judged
## nothing is not a green.
##
## What it proves:
##   A  MY deck naming an id this pack does not bring: the duel does not start, the refusal names the
##      id, the record says it was MINE, and nothing was executed;
##   B  the same deck in the RIVAL's seat: the record says it was HIS (the online branch needs this to
##      address the right person);
##   C  an EMPTY deck (the save path) is refused as "empty";
##   D  CONTROL: two legal decks start the duel, no refusal, the record is -1, and cards were dealt -
##      so the three arms above are not a refusal that always fires.

var failures := 0
var _checks := 0


func _check(name: String, ok: bool, detail := "") -> void:
	_checks += 1
	print(("PASS " if ok else "FAIL ") + name + ("   [" + detail + "]" if detail != "" else ""))
	if not ok:
		failures += 1


func _deck(overrides := {}) -> Dictionary:
	var main := PackedInt32Array()
	for i in 40:
		main.append(2521 + (i % 2))
	var deck := {"main": main, "fusion": PackedInt32Array(), "side": PackedInt32Array()}
	for k: String in overrides:
		deck[k] = overrides[k]
	return deck


func _pile(duel: Duel, p: int) -> int:
	return int(duel.m.u8(DuelMem.pl(p) + DuelMem.P_DECK_N))


func _ready() -> void:
	var data_dir := ""
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--data="):
			data_dir = arg.trim_prefix("--data=").strip_edges()
	var probe := Duel.create(data_dir)
	if probe == null:
		print("ENGINE ARM: no data pack at '%s' - this arm needs common/bin/card_*.bin. Not run, not green." % data_dir)
		get_tree().quit(2)
		return

	# A: mi mazo nombra un id que este paquete no trae, en un duelo de RED.
	var da := Duel.create(data_dir)
	var bad := _deck()
	bad["main"][3] = 60000
	da.start_normal([bad, _deck()], 0, 1234, Duel.GAME_NETWORK)
	_check("A1 the network duel does not start", da.deck_refusal != "", da.deck_refusal)
	_check("A2 the refusal names the id", da.deck_refusal.contains("60000"), da.deck_refusal)
	_check("A3 the record says the deck was MINE", da.deck_refusal_player == 0, str(da.deck_refusal_player))
	_check("A4 nothing was executed", da.executed == 0, str(da.executed))
	_check("A5 my pile is untouched at zero", _pile(da, 0) == 0, str(_pile(da, 0)))

	# B: el mismo mazo, en la silla del rival.
	var db := Duel.create(data_dir)
	db.start_normal([_deck(), bad], 0, 1234, Duel.GAME_NETWORK)
	_check("B1 the rival's deck is refused too", db.deck_refusal.contains("60000"), db.deck_refusal)
	_check("B2 the record says the deck was the RIVAL's", db.deck_refusal_player == 1, str(db.deck_refusal_player))

	# C: mazo vacio, el camino del guardado.
	var dc := Duel.create(data_dir)
	dc.start_normal([{"main": PackedInt32Array(), "fusion": PackedInt32Array(), "side": PackedInt32Array()}, _deck()], 0, 1234, Duel.GAME_NETWORK)
	_check("C1 an empty deck is refused as empty", dc.deck_refusal == "empty", dc.deck_refusal)
	_check("C2 and it says whose it was", dc.deck_refusal_player == 0, str(dc.deck_refusal_player))

	# D: CONTROL - dos mazos legales arrancan el duelo y reparten.
	var dd := Duel.create(data_dir)
	dd.start_normal([_deck(), _deck()], 0, 1234, Duel.GAME_NETWORK)
	_check("D1 control: no refusal", dd.deck_refusal == "", dd.deck_refusal)
	_check("D2 control: the record is -1", dd.deck_refusal_player == -1, str(dd.deck_refusal_player))
	_check("D3 control: cards were dealt (35 left after the five-card hand)", _pile(dd, 0) == 35, str(_pile(dd, 0)))

	print("== online deck engine arm: %d checks, %d failed" % [_checks, failures])
	get_tree().quit(0 if failures == 0 else 1)
