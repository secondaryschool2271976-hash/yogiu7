extends Node
## Cell: a networked duel whose deck cannot be loaded does not leave a silent dead board.
##
##   xvfb-run -a godot --path . res://tests/online_lan_deck_refusal_cell.tscn
##
## NOT with --headless: this project's platform_input needs a screen host (platform_input.gd throws
## on a missing _screen_host), and on a tree without an import cache a headless run never compiles
## the script and the scene sits there until the watchdog fails it. Measured 2026-12-16 on a fresh
## worktree: --headless hung both times, xvfb-run passed.
##
## Why this cell exists (2026-12-16). duel.gd `_load_deck` refuses a deck it cannot load and the duel
## does not start (`f5418a0` is not called). On the OFFLINE branch the screen says so and goes back to
## the title; on the `_lan` branch nothing looked at `deck_refusal`, so an online duel with a deck that
## cannot load left an engine that never started, no turn, no result, no sentence - and a rival
## waiting for a game this side was never going to play. Not a loss and not a crash: a dead board.
##
## It also pins WHOSE deck failed, because the sentence is not the same for the two people: the
## player's own deck is fixed in the deck editor, the rival's is not fixed from this phone.
##
## What it proves:
##   A  the engine records which player's deck was refused, and -1 when there was none;
##   B  the rival's sentence is not the player's own-deck sentence, and does not send him to his editor;
##   C  CONTROL: the player's own-deck sentence still does;
##   D  the `_lan` branch checks the refusal before it pretends the duel is running, and the exit
##      closes the session;
##   E  CONTROL: the offline branch still shows the refusal and returns.

const NormalDuelLib := preload("res://scenes/duel/normal_duel.gd")
const DuelLib := preload("res://duel/core/duel.gd")

var failures := 0
var _checks := 0


func _check(name: String, ok: bool, detail := "") -> void:
	_checks += 1
	print(("PASS " if ok else "FAIL ") + name + ("   [" + detail + "]" if detail != "" else ""))
	if not ok:
		failures += 1


func _ready() -> void:
	Assets.lang = "a"

	# A: el motor dice de quien era el mazo. Sin duelo (necesita el paquete de datos) se lee del
	# propio objeto Duel: es un campo, no un comportamiento que dependa de las cartas.
	var duel_script: Script = DuelLib
	var names := PackedStringArray()
	for prop: Dictionary in duel_script.get_script_property_list():
		names.append(str(prop.get("name", "")))
	_check("A1 Duel records which player's deck was refused", names.has("deck_refusal_player"), str(names.has("deck_refusal_player")))
	var duel_src := FileAccess.get_file_as_string("res://duel/core/duel.gd")
	_check("A2 the record is set where the refusal is recorded",
			duel_src.contains("deck_refusal_player = p"), "")
	_check("A3 it is cleared with the refusal", duel_src.contains("deck_refusal_player = -1"), "")

	# B / C: la frase. Dos personas distintas, dos mensajes distintos.
	var screen: Object = NormalDuelLib.new("yugi")
	# Llamadas dinamicas a proposito: contra el arbol sin el arreglo esta funcion tiene UN parametro,
	# y una llamada estatica con dos no compila - la celda entera se caeria en vez de decir que falla.
	var own := str(screen.call("_deck_refusal_phrase", "unresolved:65535"))
	var rival := str(screen.call("_deck_refusal_phrase", "unresolved:65535", true))
	var own_empty := str(screen.call("_deck_refusal_phrase", "empty"))
	var rival_empty := str(screen.call("_deck_refusal_phrase", "empty", true))
	_check("B1 the rival's sentence is not the player's own-deck sentence", own != rival, rival)
	_check("B2 the rival's sentence does not send him to his own deck editor",
			not rival.contains("شيلها") and not rival.contains("محرر"), rival)
	_check("B3 the rival's sentence says nothing can be fixed on his side",
			rival.contains("مفيش حاجة تتصلح من عندك"), rival)
	_check("C1 control: the player's own-deck sentence still names his deck",
			own.contains("الديک فيه بطاقة") or own.contains("الديک"), own)
	_check("B4 the rival's empty deck says so instead of blaming the player",
			rival_empty.contains("الخصم") and rival_empty != own_empty, rival_empty)
	screen.free()

	# D / E: el cableado, que es lo que esta celda existe para fijar.
	var src := FileAccess.get_file_as_string("res://scenes/duel/normal_duel.gd")
	var start_net := src.find("_duel.start_network(decks, first, rand_seed, Lan)")
	var check_at := src.find("if _duel.deck_refusal != \"\"", start_net)
	var wait_label := src.find("_wait_label = DuelWaitLabel.new()", start_net)
	_check("D1 the `_lan` branch checks the refusal after start_network",
			start_net > 0 and check_at > start_net, "%d %d" % [start_net, check_at])
	_check("D2 and it does so BEFORE it builds the wait label, so nothing pretends the duel is running",
			check_at > 0 and wait_label > 0 and check_at < wait_label, "%d %d" % [check_at, wait_label])
	var handler := src.find("func _online_deck_refusal(")
	var close_at := src.find("Lan.close()", handler)
	_check("D3 the refusal closes the session, so the rival is not left waiting",
			handler > 0 and close_at > handler and close_at - handler < 200, "%d %d" % [handler, close_at])
	var offline := src.find("_duel.start_normal(decks, first, rand_seed)")
	var offline_check := src.find("if _duel.deck_refusal != \"\"", offline)
	_check("E1 control: the offline branch still shows the refusal and returns",
			offline > 0 and offline_check > offline, "%d %d" % [offline, offline_check])

	print("== online lan deck refusal cell: %d checks, %d failed" % [_checks, failures])
	get_tree().quit(0 if failures == 0 else 1)
