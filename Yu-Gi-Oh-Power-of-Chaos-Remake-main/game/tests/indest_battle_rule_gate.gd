extends Node
## Gate: the indest_battle VALUE rule, the stamp that re-applies it, and the wiring of every reader.
##
## indest_battle carries two meanings in one key: a bool true is the persistent "cannot be destroyed by battle", and
## an int is the turn-stamped PER-BATTLE marker that on_damage_calc writes (monsters_1:2238) and that the battle-end
## and end-phase sweeps clear (monsters_2:2376, :3102). Two sites used bool(value) instead of the rule, and the two
## failed in opposite directions:
##   custom_duel_ops.gd:2258 destroy_zone's by_battle branch - bool() honours ANY nonzero int, so a marker left from
##     an earlier turn blocked destruction for good in that path and nowhere else.
##   custom_card_effects.gd:951/:953 the Kishido Spirit stamp - bool() reads that same stale marker as "already
##     protected", skips the stamp, and the monster is not protected for the battle it is in.
## Both now go through indest_battle_holds(), and the stamp through stamp_indest_battle().
##
## WHAT THIS PROVES: the value rule for eight fixed inputs; the stamp's effect on the stored value for three starting
## values; and that every reader in the tree still goes through these two functions (a source read, because the call
## sites themselves need engine memory). The Phoenix Enforcer clause is pinned as four statements that must stay in
## agreement - see _agreement_3148() for what the pin can and cannot catch.
## WHAT THIS DOES NOT PROVE: that a real duel allows or refuses a destruction, or that a real damage step stamps a
## marker. Those need the engine and the data pack: rig cells, named as follow-up, NOT run here.
##
## The duel argument is read only through turn_number(), which calls duel.m.u16(0xa133f0) on the Core path, and the
## net send returns early on a non-Duel object, so a stub with that one method is enough - the same stub the
## turn-norm gate uses.
##
## Run: godot --headless --path <game> res://tests/indest_battle_rule_gate.tscn
## Exit code 0 = every case behaved as documented, 1 = at least one did not.

const LOCAL_TURN := 5
const CORE := "res://duel/core/custom_duel_ops.gd"
const CARD_EFFECTS := "res://duel/core/custom_card_effects.gd"
const MONSTERS2 := "res://duel/core/custom_effects_monsters_2.gd"

var _failures := 0
var _cases := 0


class StubMem:
	extends RefCounted
	var turn_value: int = 1
	func u16(_addr: int) -> int:
		return turn_value


class StubDuel:
	extends RefCounted
	var m: StubMem = StubMem.new()


func _ready() -> void:
	var duel: StubDuel = StubDuel.new()
	duel.m.turn_value = LOCAL_TURN
	print("gate: stub local_turn=%d" % LOCAL_TURN)

	_rule(duel)
	_stamp(duel)
	_wiring()
	_one_rule_3148()

	print("gate: %d cases, %d failures" % [_cases, _failures])
	if _failures == 0:
		print("INDEST BATTLE RULE GATE PASS (rule, stamp and wiring only - no real destruction or damage step)")
	else:
		print("INDEST BATTLE RULE GATE FAIL failures=%d" % _failures)
	get_tree().quit(1 if _failures > 0 else 0)


## The value rule, called directly.
func _rule(duel) -> void:
	# Case 4 is the one the destroy_zone fix is about: a marker stamped with the turn before must not protect.
	_expect("bool true protects", _holds(duel, true), true)
	_expect("bool false does not", _holds(duel, false), false)
	_expect("int on this turn protects", _holds(duel, LOCAL_TURN), true)
	_expect("int from the previous turn does NOT protect", _holds(duel, LOCAL_TURN - 1), false)
	_expect("int from an older turn does NOT protect", _holds(duel, 1), false)
	_expect("float on this turn protects", _holds(duel, float(LOCAL_TURN)), true)
	_expect("absent does not protect", _holds(duel, null), false)
	# The rule this replaced, recorded so the cell documents what it caught rather than only what it wants:
	# bool(stale int) is true, which is the permanent block destroy_zone used to apply.
	var stale: Variant = LOCAL_TURN - 1
	_expect("the old rule (bool(value)) treated a stale marker as protection", bool(stale), true)


## The stamp the Kishido Spirit sites call. The stored value is what matters: a stale marker must be replaced by this
## turn's number, not left alone because it is nonzero.
func _stamp(duel) -> void:
	_plant(duel, LOCAL_TURN - 1)
	CustomDuelOps.stamp_indest_battle(duel, 0, 0)
	_expect("a stale marker is re-stamped to this turn", _raw(duel), LOCAL_TURN)
	_expect("and then protects", _holds(duel, _raw(duel)), true)

	_plant(duel, true)
	CustomDuelOps.stamp_indest_battle(duel, 0, 0)
	_expect("a bool true is left alone (still bool, not overwritten with a turn number)", typeof(_raw(duel)) == TYPE_BOOL, true)
	_expect("and still protects", _holds(duel, _raw(duel)), true)

	_plant(duel, null)
	CustomDuelOps.stamp_indest_battle(duel, 0, 0)
	_expect("an absent marker is stamped with this turn", _raw(duel), LOCAL_TURN)
	_expect("and then protects", _holds(duel, _raw(duel)), true)


func _holds(duel, value: Variant) -> bool:
	_plant(duel, value)
	return CustomDuelOps.indest_battle_holds(duel, 0, 0)


func _plant(duel, value: Variant) -> void:
	var zf: Dictionary = CustomDuelOps.zflags(duel, 0, 0)
	if value == null:
		zf.erase("indest_battle")
	else:
		zf["indest_battle"] = value


func _raw(duel) -> Variant:
	return CustomDuelOps.zflags(duel, 0, 0).get("indest_battle", null)


## A source read of the call sites, because they need engine memory. It fails if a site goes back to testing the value
## on its own.
func _wiring() -> void:
	var core := _read(CORE)
	var ce := _read(CARD_EFFECTS)
	if core == "" or ce == "":
		return
	_expect("indest_battle_holds is defined", core.contains("static func indest_battle_holds("), true)
	_expect("stamp_indest_battle is defined", core.contains("static func stamp_indest_battle("), true)
	_expect("indest_battle_holds has one call from battle_indestructible", core.count("indest_battle_holds(") == 3, true)
	_expect("no reader in the core tests bool(indest_battle) any more", core.contains("bool(zf.get(\"indest_battle\""), false)
	var dz := _body(core, "static func destroy_zone(")
	_expect("destroy_zone's by_battle branch goes through battle_indestructible", dz.contains("by_battle and battle_indestructible(duel, p, z)"), true)
	_expect("both Kishido Spirit sites stamp through the helper", ce.count("CustomDuelOps.stamp_indest_battle(duel") == 2, true)
	_expect("custom_card_effects reads the raw key nowhere", ce.contains("get(\"indest_battle\""), false)


## The Phoenix Enforcer (3148) rule was stated twice: as a clause inside battle_indestructible, and as the value the
## enforce pass stamps for the net. Both now call phoenix_enforcer_protected(), so there is one rule and two call
## sites. The first six cases are what makes that true; the last two are the older pin, kept because a redundant check
## that still fails when one side drifts is worth its lines.
func _one_rule_3148() -> void:
	var core := _read(CORE)
	var m2 := _read(MONSTERS2)
	if core == "" or m2 == "":
		return
	_expect("3148: the rule is written once in the core",
		core.contains("return zone_id(duel, p, z) == 3148 and is_face_up(duel, p, z) and not is_skill_drain_active(duel)"), true)
	_expect("3148: the core does not state it a second time", core.count("== 3148") == 1, true)
	# A TEXT PIN, NOT A PROOF - and it is a compromise, written 2026-12-12 after this case sat RED for a long time.
	# It used to require the literal `return phoenix_enforcer_protected(duel, p, z)`. The clause was rewritten as
	# `if phoenix_enforcer_protected(duel, p, z): return true`, a change that altered no behaviour, and the case went
	# red and stayed red - so every run in that window was known-red and everything the other 28 cases would have
	# caught went through under it. A pin on a whole statement cannot tell "the behaviour was removed" from "the
	# sentence was rewritten".
	# A bare substring pin was the first attempt and it was WORSE: with the call disabled as `if false and
	# phoenix_enforcer_protected(...)` the substring is still there and the gate stays green, so it proved nothing.
	# This checks the two shapes the clause has actually been written in - a bare `return <predicate>` line, or an
	# `if <predicate>` whose next line returns true - so a rewrite between those two shapes stays green and a call
	# that is negated, guarded off or deleted goes red. It still cannot prove the clause runs in a duel; that needs
	# the engine and a rig cell (see the header).
	_expect("3148: battle_indestructible's clause calls the predicate",
		_clause_calls_predicate(_body(core, "static func battle_indestructible("), "phoenix_enforcer_protected(duel, p, z)"), true)
	var enf := _body(m2, "static func on_continuous_enforce(")
	_expect("3148: the enforce pass stamps from the same predicate",
		enf.contains("[\"indest_battle\"] = CustomDuelOps.phoenix_enforcer_protected(duel, pl, z)"), true)
	_expect("3148: the enforce pass keeps no second copy of the rule", enf.count("== 3148") == 1, true)
	_expect("3148: the predicate has exactly two call sites", core.count("phoenix_enforcer_protected(") == 2 and m2.count("phoenix_enforcer_protected(") == 1, true)
	_expect("3148: the enforce pass still uses the same skill-drain test", m2.contains("var sd = CustomDuelOps.is_skill_drain_active(duel)"), true)
	_expect("3148: the enforce loop still skips face-down monsters", m2.contains("not CustomDuelOps.is_face_up(duel, pl, z)"), true)


func _read(path: String) -> String:
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		printerr("INDEST BATTLE RULE: cannot read %s" % path)
		_failures += 1
		return ""
	var t := f.get_as_text()
	f.close()
	return t


## True when `pred` is the whole of a return statement, or the condition of an `if` whose body is a bare `return
## true`. Whitespace and comments between the two lines are ignored; anything else (a negation, a guard, a different
## body) answers false. This is a structural text read, not a behavioural one - see the 3148 case for why it exists.
func _clause_calls_predicate(body: String, pred: String) -> bool:
	var lines := body.split("\n")
	for i in lines.size():
		var ln := lines[i].strip_edges()
		if ln == "return %s" % pred:
			return true
		if ln == "if %s:" % pred:
			for j in range(i + 1, lines.size()):
				var nx := lines[j].strip_edges()
				if nx == "" or nx.begins_with("#"):
					continue
				return nx == "return true"
	return false


func _body(src: String, header: String) -> String:
	var i := src.find(header)
	if i < 0:
		return ""
	var j := src.find("\nstatic func ", i + header.length())
	return src.substr(i, (j - i) if j >= 0 else src.length() - i)


func _expect(what: String, got: Variant, want: Variant) -> void:
	_cases += 1
	if got == want:
		print("gate: %s -> %s" % [what, str(got)])
		return
	_failures += 1
	printerr("INDEST BATTLE RULE: %s: expected %s, got %s" % [what, str(want), str(got)])
