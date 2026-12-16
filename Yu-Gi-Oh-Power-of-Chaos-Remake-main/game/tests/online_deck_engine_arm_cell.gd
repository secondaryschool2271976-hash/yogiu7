extends Node
## Cell: the ENGINE-START ARM of the online deck refusal. A network duel whose deck cannot be loaded
## must not start, and the engine must say WHICH player's deck stopped it.
##
##   xvfb-run -a godot --path . res://tests/online_deck_engine_arm_cell.tscn -- --data=<data dir>
##
## NOT with --headless: this project's platform_input needs a screen host (platform_input.gd throws
## on a missing _screen_host), and on a tree without an import cache a headless run never compiles
## the script and the scene sits there until the watchdog fails it. Measured 2026-12-16 on a fresh
## worktree: --headless hung both times, xvfb-run passed.
##
## REQUIRES THE `deck_refusal_player` FIELD (the online-deck-refusal change). Run it on a tree that
## has that change; on a tree without it, arm A3 fails BY NAME instead of dying on a missing property.
##
## This is the arm that needs the card pack: `Duel.create()` reads common/bin/card_*.bin from the data
## dir. Without a pack the cell says so and exits 2 - it does not pass, because a run that judged
## nothing is not a green.
##
## IT CANNOT HANG. A cell that dies mid-way and leaves the scene running takes a whole suite down
## (measured 2026-12-16: this cell hung for 110 s, twice, after a script error). Every exit goes
## through _finish(), and a watchdog fails the cell with a named stage if it has not finished in
## WATCHDOG_SECS. The watchdog has its own arm so it is not a promise: --watchdog-only=<secs>.
##
## What it proves:
##   A  MY deck naming an id this pack does not bring: the duel does not start, the refusal names the
##      id, the record says it was MINE, and nothing was executed;
##   B  the same deck in the RIVAL's seat: the record says it was HIS (the online branch needs this to
##      address the right person);
##   C  an EMPTY deck (the save path) is refused as "empty";
##   D  CONTROL: two legal decks start the duel, no refusal, the record is -1, and cards were dealt -
##      so the three arms above are not a refusal that always fires.

const WATCHDOG_SECS := 20.0

var failures := 0
var _checks := 0
var _finished := false
var _elapsed := 0.0
var _stage := "start"
var _watchdog_secs := WATCHDOG_SECS


func _check(name: String, ok: bool, detail := "") -> void:
	_checks += 1
	print(("PASS " if ok else "FAIL ") + name + ("   [" + detail + "]" if detail != "" else ""))
	if not ok:
		failures += 1


## Every exit goes through here, so "the cell ended" and "the cell quit" cannot drift apart.
func _finish(code := -1) -> void:
	_finished = true
	var rc: int = code if code >= 0 else (0 if failures == 0 else 1)
	# Una salida que no es 0 nunca puede imprimir "0 failed" y parecer verde.
	print("== online deck engine arm: %s - %d checks, %d failed (stage %s, rc %d)" % ["PASSED" if rc == 0 else "FAILED", _checks, failures, _stage, rc])
	get_tree().quit(rc)


func _process(delta: float) -> void:
	if _finished:
		return
	_elapsed += delta
	if _elapsed >= _watchdog_secs:
		print("ENGINE ARM: did not finish in %.0f s at stage '%s' - failing rather than hanging" % [_watchdog_secs, _stage])
		_finish(3)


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


## El campo que la frase del aviso en red necesita. get() no revienta si no existe: devuelve null, y
## asi la celda dice QUE falta en vez de morir con "Invalid access to property" y dejar la escena viva.
func _refusal_player(duel: Duel) -> Variant:
	return duel.get("deck_refusal_player")


func _ready() -> void:
	var data_dir := ""
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--data="):
			data_dir = arg.trim_prefix("--data=").strip_edges()
		elif arg.begins_with("--watchdog-only="):
			# Arma del propio vigilante: no corre ninguna comprobacion, solo espera a que dispare.
			_watchdog_secs = maxf(1.0, float(arg.trim_prefix("--watchdog-only=")))
			_stage = "watchdog arm"
			print("ENGINE ARM: watchdog arm, waiting %.0f s for it to fire" % _watchdog_secs)
			return

	_stage = "pack probe"
	var probe := Duel.create(data_dir)
	if probe == null:
		print("ENGINE ARM: no data pack at '%s' - this arm needs common/bin/card_*.bin. Not run, not green." % data_dir)
		_finish(2)
		return

	# A: mi mazo nombra un id que este paquete no trae, en un duelo de RED.
	_stage = "A"
	var da := Duel.create(data_dir)
	var bad := _deck()
	bad["main"][3] = 60000
	da.start_normal([bad, _deck()], 0, 1234, Duel.GAME_NETWORK)
	_check("A1 the network duel does not start", da.deck_refusal != "", da.deck_refusal)
	_check("A2 the refusal names the id", da.deck_refusal.contains("60000"), da.deck_refusal)
	var pa: Variant = _refusal_player(da)
	if not (pa is int):
		_check("A3 the record says the deck was MINE", false, "field deck_refusal_player missing - the online-deck-refusal change is not in this tree")
		_finish(1)
		return
	_check("A3 the record says the deck was MINE", int(pa) == 0, str(pa))
	_check("A4 nothing was executed", da.executed == 0, str(da.executed))
	_check("A5 my pile is untouched at zero", _pile(da, 0) == 0, str(_pile(da, 0)))

	# B: el mismo mazo, en la silla del rival.
	_stage = "B"
	var db := Duel.create(data_dir)
	db.start_normal([_deck(), bad], 0, 1234, Duel.GAME_NETWORK)
	_check("B1 the rival's deck is refused too", db.deck_refusal.contains("60000"), db.deck_refusal)
	_check("B2 the record says the deck was the RIVAL's", int(_refusal_player(db)) == 1, str(_refusal_player(db)))

	# C: mazo vacio, el camino del guardado.
	_stage = "C"
	var dc := Duel.create(data_dir)
	dc.start_normal([{"main": PackedInt32Array(), "fusion": PackedInt32Array(), "side": PackedInt32Array()}, _deck()], 0, 1234, Duel.GAME_NETWORK)
	_check("C1 an empty deck is refused as empty", dc.deck_refusal == "empty", dc.deck_refusal)
	_check("C2 and it says whose it was", int(_refusal_player(dc)) == 0, str(_refusal_player(dc)))

	# D: CONTROL - dos mazos legales arrancan y REPARTEN. El control tiene que CORRER el motor:
	# medido en la caja con paquete (2026-12-16), GAME_NORMAL + 60 fotogramas deja 34 (mano de cinco
	# mas el robo del turno 1), sin fotogramas deja 40 en cualquier modo, y un duelo de RED solo no
	# reparte nunca sin su rival - que es lo correcto. La version anterior de este control miraba la
	# pila antes de que corriera un fotograma y en modo red: no podia pasar, y no medIa nada.
	_stage = "D"
	var dd := Duel.create(data_dir)
	dd.start_normal([_deck(), _deck()], 0, 1234, Duel.GAME_NORMAL)
	_check("D1 control: no refusal", dd.deck_refusal == "", dd.deck_refusal)
	_check("D2 control: the record is -1", int(_refusal_player(dd)) == -1, str(_refusal_player(dd)))
	var dealt_before := _pile(dd, 0)
	for _i in 60:
		dd.frame()
	var dealt_after := _pile(dd, 0)
	_check("D3 control: nothing is dealt before a frame runs", dealt_before == 40, str(dealt_before))
	_check("D4 control: 34 left = five-card hand + the turn-1 draw", dealt_after == 34, str(dealt_after))

	_finish()
