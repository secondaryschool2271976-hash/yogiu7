extends Node
## PROBE (2026-12-20): does the MIRROR (what the two green dots ask on Joey) ever disagree with the ENGINE (what the
## pile tap asks)? The dot asks duel.extra_deck_feasible / extra_deck_summonable on the adapter's read copy; the tap
## asks extra_engine_slots on the engine. On Yugi both are the same memory, so a disagreement is a Joey-only defect
## and would be exactly "the dot is dark while the tap would summon" (or the reverse).

var _duel
var _engine

func _arg(n: String, d := "") -> String:
	var prefix := "--%s=" % n
	for a in OS.get_cmdline_user_args():
		if a.begins_with(prefix):
			return a.substr(prefix.length())
	return d

func _setup(fusion: Array, field: Array) -> void:
	_duel = Duel.create(_arg("data"), "joey")
	_engine = _duel.engine
	var main := PackedInt32Array()
	for i in 40: main.append(2521)
	var fz := PackedInt32Array()
	for c in fusion: fz.append(int(c))
	var decks: Array[Dictionary] = [
		{"main": main, "side": PackedInt32Array(), "fusion": fz},
		{"main": main, "side": PackedInt32Array(), "fusion": PackedInt32Array()},
	]
	_duel.start_normal(decks, 0, 1234)
	_duel.run_until_idle(1200)
	for c in field:
		CustomDuelOps.special_summon_by_id(_engine, 1, int(c), -1, -1, true, false, 0)
	_duel.run_until_idle(800)

func _report(tag: String) -> void:
	var mirror: Array = _duel.extra_deck_feasible(0)
	var eng: Array = _duel.extra_engine_slots(0)
	var agree: bool = str(mirror) == str(eng)
	print("%s mirror=%s engine=%s %s" % [tag, str(mirror), str(eng), "AGREE" if agree else "DISAGREE"])
	if not agree:
		print("   !! the dot and the tap answer differently on this board")

func _ready() -> void:
	_run.call_deferred()

func _run() -> void:
	# the known route, as the control
	_setup([2554], [2588]); _report("A 2554 slime / 2588 guardian")
	# Armityle by contact fusion of the three Sacred Beasts
	_setup([2513], [2510, 2511, 2512]); _report("B 2513 armityle / 2510 2511 2512")
	_setup([2514], [2510, 2511, 2512]); _report("C 2514 armityle / 2510 2511 2512")
	# XYZ route
	_setup([2687], [2686, 2688]); _report("D 2687 / 2686 2688")
	# a pile of everything at once, no materials: nothing should be feasible on either side
	_setup([2554, 2513, 2514, 2687, 2691], [81]); _report("E nothing feasible")
	get_tree().quit(0)
