extends "res://tests/duel_harness/duel_harness.gd"
## QUESTION: the player reports that Level Limit - Area B (2597) online "can be used without limit".
##
## THE CLAIM THIS FILE MEASURES: in an online duel, the card's continuous position rule must change each
## monster's position ONCE and leave it there. Both clients run the enforce pass every frame, and
## change_position queues a native 0x7f TOGGLE (it XORs the position bit), so a rule that asks from both
## machines asks twice per settle: the two toggles cancel, the monster returns to Attack, and the rule asks
## again - for as long as the card is face up. That is the effect being "used without limit".
##
## THREE ARMS, and each one can fail:
##   1 CONTROL  no card on the board at all: nothing may flip. If this arm flips, the fixture is moving
##              monsters and every number below is the fixture's.
##   2 SUBJECT  the card played from the hand in a two-engine online duel: each monster flips exactly once
##              on each engine, and the two engines agree on every monster at the end.
##   3 OFFLINE  the same card activated in a single-engine duel: exactly one flip and the monster stays in
##              Defence. This is the arm that catches a "fix" that changes offline play.
##
## RUN:
##   godot --headless --path game res://tests/duel_harness/llab_probe.tscn -- --data=<pack>
## Exit 0 = every arm held; exit 1 = an arm failed; exit 2 = the fixture could not be built (nothing measured).

const LLAB := 2597
const MON := 2686          # X-Head Cannon, Level 4
const BOOT := 300
const DRIVE := 400

var failed := 0
var unverified := 0


func _check(label: String, ok: bool, detail: String) -> void:
	if ok:
		print("  OK   %s (%s)" % [label, detail])
	else:
		failed += 1
		print("  FAIL %s (%s)" % [label, detail])


## Counts, per engine and per seat, how many times the monster in zone 0 changed position.
class PosWatch:
	var seq := {}
	func sample(tag: String, duel) -> void:
		for pp in 2:
			var key := "%s:%d:0" % [tag, pp]
			var cur := "atk" if CustomDuelOps.is_atk_pos(duel, pp, 0) else "def"
			if not seq.has(key):
				seq[key] = cur
			elif str(seq[key]).split(",")[-1] != cur:
				seq[key] = str(seq[key]) + "," + cur
	func flips(key: String) -> int:
		return maxi(0, str(seq.get(key, "")).split(",").size() - 1)
	func line() -> String:
		var out := []
		for k in seq.keys():
			out.append("%s=%s" % [k, str(seq[key_of(k)])])
		return " | ".join(out)
	func key_of(k: String) -> String:
		return k


func _new_duel(data: String, deck_extra: Array) -> Duel:
	var main := _filler()
	for c in deck_extra:
		main.append(int(c))
	return Duel.create(data, "yugi")


func _arm_control(data: String) -> void:
	print("-- ARM 1 CONTROL: no Level Limit anywhere; nothing may flip")
	var da := _new_duel(data, [])
	var db := _new_duel(data, [])
	var ta := LoopT.new()
	var tb := LoopT.new()
	ta.is_host = true
	ta.tag = "A"
	tb.tag = "B"
	ta.peer = tb
	tb.peer = ta
	var decks: Array[Dictionary] = [{"main": _filler(), "side": PackedInt32Array(), "fusion": PackedInt32Array()}, {"main": _filler(), "side": PackedInt32Array(), "fusion": PackedInt32Array()}]
	da.start_network(decks, 0, 1234, ta)
	db.start_network(decks, 1, 1234, tb)
	var fld := [[{"card": MON, "zone": 0, "c": 0}], [{"card": MON, "zone": 0, "c": 0}]]
	da.apply_scenario({"hands": [[], []], "field": fld, "grave": [[], []], "lp": []})
	db.apply_scenario({"hands": [[], []], "field": fld, "grave": [[], []], "lp": []})
	var w := PosWatch.new()
	for i in BOOT + DRIVE:
		ta.frame_no = i
		tb.frame_no = i
		da.frame()
		db.frame()
		w.sample("A", da)
		w.sample("B", db)
	print("  CONTROL POSSEQ %s" % w.line())
	var total: int = w.flips("A:0:0") + w.flips("A:1:0") + w.flips("B:0:0") + w.flips("B:1:0")
	_check("control: nothing flips without the card", total == 0, "flips=%d" % total)


## Plays the card from A's hand online and reports what the rule did to both monsters on both engines.
func _arm_online(data: String) -> void:
	print("-- ARM 2 SUBJECT: 2597 played from the hand, two engines on a loop transport")
	var da := _new_duel(data, [LLAB])
	var db := _new_duel(data, [LLAB])
	CustomDuelOps.net_test_hook = func(_kind: String, _text: String, _extra: Dictionary) -> Dictionary:
		return {"yes": false, "val": -1}
	var ta := LoopT.new()
	var tb := LoopT.new()
	ta.is_host = true
	ta.tag = "A"
	tb.tag = "B"
	ta.peer = tb
	tb.peer = ta
	var maina := _filler()
	maina.append(LLAB)
	var mainb := _filler()
	var decksa: Array[Dictionary] = [
		{"main": maina, "side": PackedInt32Array(), "fusion": PackedInt32Array()},
		{"main": mainb, "side": PackedInt32Array(), "fusion": PackedInt32Array()},
	]
	var decksb: Array[Dictionary] = [
		{"main": mainb, "side": PackedInt32Array(), "fusion": PackedInt32Array()},
		{"main": maina, "side": PackedInt32Array(), "fusion": PackedInt32Array()},
	]
	da.start_network(decksa, 0, 1234, ta)
	db.start_network(decksb, 1, 1234, tb)
	print("  warn A=", da.apply_scenario({"hands": [[LLAB], []], "field": [[{"card": MON, "zone": 0, "c": 0}], [{"card": MON, "zone": 0, "c": 0}]], "grave": [[], []], "lp": []}))
	print("  warn B=", db.apply_scenario({"hands": [[], [LLAB]], "field": [[{"card": MON, "zone": 0, "c": 0}], [{"card": MON, "zone": 0, "c": 0}]], "grave": [[], []], "lp": []}))
	var w := PosWatch.new()
	for i in BOOT:
		ta.frame_no = i
		tb.frame_no = i
		da.frame()
		db.frame()
		w.sample("A", da)
		w.sample("B", db)
	var hi: int = CustomDuelOps.find_pile_index_by_id(da, 0, 11, LLAB)
	if hi < 0:
		unverified += 1
		print("  UNVERIFIED arm 2: 2597 is not in A's hand after the deal (hand %s)" % str(_pile(da, 0, 11)))
		return
	var clicks := 0
	for f in DRIVE:
		ta.frame_no = 2000 + f
		tb.frame_no = 2000 + f
		var hv := {"p": 0, "loc": 11, "i": hi, "card": da.f541a90(0, 11, hi)}
		var press := 0
		if f % 15 == 0 and clicks < 2:
			press = 0x200
			clicks += 1
		da.set_frame_input(press, 0, hv, -1)
		da.frame()
		db.frame()
		w.sample("A", da)
		w.sample("B", db)
	print("  ONLINE POSSEQ %s" % w.line())
	print("  FINAL A: %s" % _state(da))
	print("  FINAL B: %s" % _state(db))
	print("  S/T zone5 A=%d face_up=%s | B p1z5=%d face_up=%s | hand A=%d B=%d" % [
		CustomDuelOps.zone_id(da, 0, 5), str(CustomDuelOps.is_face_up(da, 0, 5)),
		CustomDuelOps.zone_id(db, 1, 5), str(CustomDuelOps.is_face_up(db, 1, 5)),
		CustomDuelOps.find_pile_index_by_id(da, 0, 11, LLAB), CustomDuelOps.find_pile_index_by_id(db, 1, 11, LLAB)])
	_check("the card reaches A's S/T zone face up", CustomDuelOps.zone_id(da, 0, 5) == LLAB and CustomDuelOps.is_face_up(da, 0, 5), "zone5=%d" % CustomDuelOps.zone_id(da, 0, 5))
	_check("the peer's engine holds it face up in the remote seat's S/T zone", CustomDuelOps.zone_id(db, 1, 5) == LLAB and CustomDuelOps.is_face_up(db, 1, 5), "B p1z5=%d" % CustomDuelOps.zone_id(db, 1, 5))
	_check("the card left both views of A's hand", CustomDuelOps.find_pile_index_by_id(da, 0, 11, LLAB) < 0 and CustomDuelOps.find_pile_index_by_id(db, 1, 11, LLAB) < 0, "A=%d B=%d" % [CustomDuelOps.find_pile_index_by_id(da, 0, 11, LLAB), CustomDuelOps.find_pile_index_by_id(db, 1, 11, LLAB)])
	var flips := [w.flips("A:0:0"), w.flips("A:1:0"), w.flips("B:0:0"), w.flips("B:1:0")]
	_check("each monster flips at most once on each engine", flips[0] <= 1 and flips[1] <= 1 and flips[2] <= 1 and flips[3] <= 1, "flips own/other A=%d/%d B=%d/%d" % [flips[0], flips[1], flips[2], flips[3]])
	_check("the rule's result holds: both monsters are in Defence at the end",
		not CustomDuelOps.is_atk_pos(da, 0, 0) and not CustomDuelOps.is_atk_pos(da, 1, 0), "A p0 atk=%s p1 atk=%s" % [str(CustomDuelOps.is_atk_pos(da, 0, 0)), str(CustomDuelOps.is_atk_pos(da, 1, 0))])
	_check("the two engines agree on every monster's position",
		CustomDuelOps.is_atk_pos(da, 0, 0) == CustomDuelOps.is_atk_pos(db, 1, 0) and CustomDuelOps.is_atk_pos(da, 1, 0) == CustomDuelOps.is_atk_pos(db, 0, 0),
		"A p0=%s vs B p1=%s ; A p1=%s vs B p0=%s" % [str(CustomDuelOps.is_atk_pos(da, 0, 0)), str(CustomDuelOps.is_atk_pos(db, 1, 0)), str(CustomDuelOps.is_atk_pos(da, 1, 0)), str(CustomDuelOps.is_atk_pos(db, 0, 0))])
	CustomDuelOps.net_test_hook = Callable()


## Single engine: the card is activated directly and the rule must change the monster once and leave it.
func _arm_offline(data: String) -> void:
	print("-- ARM 3 OFFLINE CONTROL: the same card in a single-engine duel")
	var d := _new_duel(data, [LLAB])
	var main := _filler()
	main.append(LLAB)
	d.start_normal([{"main": main, "side": PackedInt32Array(), "fusion": PackedInt32Array()}, {"main": _filler(), "side": PackedInt32Array(), "fusion": PackedInt32Array()}], 0, 1234)
	d.apply_scenario({"hands": [[], []], "field": [[{"card": LLAB, "zone": 5, "c": 0}, {"card": MON, "zone": 0, "c": 0}], [{"card": MON, "zone": 0, "c": 0}]], "grave": [[], []], "lp": []})
	# The card is face up in the S/T zone from the fixture, so what runs here is the continuous pass alone.
	var w := PosWatch.new()
	for i in BOOT + 300:
		d.frame()
		w.sample("A", d)
	print("  OFFLINE POSSEQ %s" % w.line())
	_check("offline: the controller's own monster flips once", w.flips("A:0:0") <= 1, "flips=%d" % w.flips("A:0:0"))
	_check("offline: the monster is in Defence after the rule", not CustomDuelOps.is_atk_pos(d, 0, 0), "p0 atk=%s" % str(CustomDuelOps.is_atk_pos(d, 0, 0)))


func _ready() -> void:
	var data := ""
	for a in OS.get_cmdline_user_args():
		if str(a).begins_with("--data="):
			data = str(a).substr(7)
	if data == "":
		print("== LLAB PROBE UNVERIFIED: no --data=<pack>")
		get_tree().quit(2)
		return
	print("== Level Limit - Area B online: is its continuous rule applied once, or again and again?")
	_arm_control(data)
	_arm_online(data)
	_arm_offline(data)
	if unverified > 0:
		print("== LLAB PROBE UNVERIFIED (%d arm(s) could not be built); nothing above is a measurement" % unverified)
		get_tree().quit(2)
		return
	print("== LLAB PROBE %s (failed=%d)" % ["GREEN" if failed == 0 else "RED", failed])
	get_tree().quit(0 if failed == 0 else 1)
