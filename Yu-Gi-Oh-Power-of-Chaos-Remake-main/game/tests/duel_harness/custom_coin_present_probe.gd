extends "res://tests/duel_harness/duel_harness.gd"
## QUESTION: Fiend Comedian 2774 prints "Toss a coin and call it". Does the toss reach the presentation as a command,
## and does the branch the card prints still run?
##
## WHY THIS CELL EXISTS. duel().recorded is what the engine issues for the presentation: duel_base.gd:74 declares it and
## issue() appends [op, a, b, c] at :477. The WALK log does not print presentation commands, so a card whose coin is
## spent inside the custom layer and never issued looks exactly like a card that tosses a coin: the branch runs, the GY
## moves, and nothing on screen ever shows a coin. This cell reads recorded and asserts the row.
##
## THE COMMAND. A single coin is the native 0xe0 with the player bit on 15: op 224 for p0, 32992 for p1. Operands are
## (called, result, zone) - the face the player named, the face that counts, and the loc/zone the coin flies from (0 when
## the toss belongs to no field card). Both faces are 1 = Heads, 0 = Tails.
##
## SEEDS ARE PINNED BY THE COIN, NOT BY THE OUTCOME. On the tree without the coin patch, with the call declared Heads:
##   seed 1  the coin is HEADS  -> right call -> the opponent's five GY cards are banished
##   seed 3  the coin is TAILS  -> wrong call -> the activator's own deck mills five (its GY +5, deck -5)
## Those are read from last_coin on the unpatched tree, which is the same read the patched tree makes, so the seed choice
## does not depend on the code under test.
##
## ARMS
##   A  seed 1, p0 activates, call Heads   the right-call branch runs, one coin row [224, 1, 1, 0]
##   B  seed 3, p0 activates, call Heads   the wrong-call branch runs, one coin row [224, 1, 0, 0]
##   C  seed 1, p1 (the CPU) activates,    the same coin for player 1, one coin row [32992, 1, 1, 0] - the player bit
##      NO declared pick                   is read rather than assumed. This arm does NOT declare prompt_pick: see the
##                                         ladder note below, and the CPU-seat rule in README.md.
## Each arm also asserts the OUTCOME the branch produces, so an arm cannot pass on a coin row alone: a coin issued by a
## card whose branch never ran would still be a wrong board.
##
## EXPECTED LADDER, stated rather than assumed, and read on 9aabb9bf with the coin patches applied one at a time
## (2026-12-10, seed 1). Every line is a measurement, not an expectation:
##   neither patch        A  branch OK, coin FAIL (no 0xE0 row at all)
##                        B  branch OK x2, coin FAIL
##                        C  both FAIL, last_coin -1 - the card resolved to nothing
##   ask-pick alone       A and B identical to neither
##                        C  branch OK, coin FAIL (last_coin 1, no row)
##   presentation alone   A  all 5 OK, row [224, 1, 1, 0]
##                        B  all 6 OK, row [224, 1, 0, 0]
##                        C  both FAIL, last_coin -1
##   both                 A and B all OK
##                        C  all OK, row [32992, 1, 1, 0]
## WHICH PATCH EACH ARM PROVES: A and B prove custom-coin-presentation and nothing else moves them. C proves both - ask-pick
## alone moves it from "nothing happened" to "the right-call branch ran, no coin row", and the presentation patch then adds
## the row. That is the four-way reading a patch has to survive: a green that cannot be told from its absence is not a green.
## ARM C MUST NOT DECLARE prompt_pick. Declaring one installs the harness answer hook by switching the duel to GAME_NETWORK
## with p0 as the local player (duel_harness.gd:3926-3932); for p1 that makes net_role "remote" with no second machine, so
## the call-the-face question is never answered in ANY configuration - measured last_coin -1 with neither patch, either patch
## and both. The CPU seat's shape is the shape with no declared pick, and that is what arm C measures.
##
## RUN:
##   xvfb-run -a godot --path game res://tests/duel_harness/custom_coin_present_probe.tscn -- --data=<pack>

const FIEND_COMEDIAN := 2774
const OPP_GY := [2907, 2842, 2678, 2907, 2842]
const COIN_OP := 0xe0
const PLAYER_BIT := 0x8000

var failed := 0
var unverified := false


func _check(label: String, ok: bool, detail: String) -> void:
	if ok:
		print("  OK   %s (%s)" % [label, detail])
	else:
		failed += 1
		print("  FAIL %s (%s)" % [label, detail])


func _bail(why: String) -> void:
	unverified = true
	print("  UNVERIFIED %s" % why)


## A board with 2774 set in `who`'s S/T zone and the five-card GY on the other side, so the right-call branch has
## something to banish and the wrong-call branch has a count to mill by.
func _cell(seed: int, who: int, declare_pick := true) -> Dictionary:
	var field := [[], []]
	field[who] = [{"card": FIEND_COMEDIAN, "zone": 5, "c": 0}]
	var grave := [[], []]
	grave[1 - who] = OPP_GY
	var d := {
		"name": "2774 coin seed%d p%d" % [seed, who],
		"rng_seed": seed,
		"hand": [[], []],
		"field": field,
		"grave": grave,
		"act": {"kind": "activate", "p": who, "card": FIEND_COMEDIAN, "loc": "st", "z": 5, "ctx": {"is_trap": true}},
		"dump_cmds": true,
	}
	if declare_pick:
		# Only for a p0 arm. A declared pick switches the harness into network mode with p0 local, which makes p1 a
		# "remote" seat with no machine to answer it - see the ladder note above.
		d["prompt_pick"] = "Heads"
	return d


## The coin rows the engine recorded: op 0xe0 with either player bit. Everything else is ignored, so the count is a
## statement about coins and not about the length of the log.
func _coin_rows(duel) -> Array:
	var out: Array = []
	for c in duel.recorded:
		if int(c[0]) & 0x7fff == COIN_OP:
			out.append([int(c[0]), int(c[1]), int(c[2]), int(c[3])])
	return out


func _tail(duel, n: int) -> String:
	var rows: Array = duel.recorded.slice(maxi(0, duel.recorded.size() - n))
	var parts := PackedStringArray()
	for c in rows:
		parts.append("[%d %d %d %d]" % [int(c[0]), int(c[1]), int(c[2]), int(c[3])])
	return " ".join(parts)


## Runs one arm and asserts both halves: the branch's own outcome and the coin row that presents it.
## `want_result` is the face that counts (1 heads, 0 tails); `who` is the activating player.
func _arm(data: String, tag: String, seed: int, who: int, want_result: int, declare_pick := true) -> void:
	print("== arm %s: seed %d, p%d activates, call Heads" % [tag, seed, who])
	_scenario(data, _cell(seed, who, declare_pick))
	var duel = _cur
	if duel == null:
		_bail("arm %s: no duel after the cell ran" % tag)
		return
	print("  PRINT arm%s last_coin=%s last_coin_call=%s recorded=%d" % [tag,
			str(CustomDuelOps.state(duel).get("last_coin", "-")),
			str(CustomDuelOps.state(duel).get("last_coin_call", "-")), duel.recorded.size()])
	print("  TAIL arm%s %s" % [tag, _tail(duel, 12)])

	var opp: int = 1 - (who & 1)
	var deck: int = CustomDuelOps.pile_count(duel, who & 1, CustomDuelOps.LOC_DECK)
	var own_gy: int = CustomDuelOps.pile_count(duel, who & 1, CustomDuelOps.LOC_GRAVE)
	var opp_gy: int = CustomDuelOps.pile_count(duel, opp, CustomDuelOps.LOC_GRAVE)
	var opp_banish: int = CustomDuelOps.pile_count(duel, opp, CustomDuelOps.LOC_BANISH)
	print("  PRINT arm%s piles p%d.deck=%d p%d.gy=%d p%d.gy=%d p%d.banish=%d" % [tag,
			who & 1, deck, who & 1, own_gy, opp, opp_gy, opp, opp_banish])

	if want_result == 1:
		# Right call: every card in the opponent's GY is banished, and the activator's own piles do not move.
		_check("arm %s: the right-call branch banished the opponent's GY" % tag,
				opp_gy == 0 and opp_banish == OPP_GY.size() and own_gy == 0,
				"p%d.gy=%d p%d.banish=%d want 0/%d, own gy=%d" % [opp, opp_gy, opp, opp_banish, OPP_GY.size(), own_gy])
	else:
		# Wrong call: the activator's deck loses five and its own GY gains them, and the opponent's GY is untouched.
		_check("arm %s: the wrong-call branch milled five from the activator's deck" % tag,
				own_gy == OPP_GY.size() and opp_gy == OPP_GY.size() and opp_banish == 0,
				"own gy=%d want %d, p%d.gy=%d, p%d.banish=%d" % [own_gy, OPP_GY.size(), opp, opp_gy, opp, opp_banish])
		_check("arm %s: the activator's deck is five shorter" % tag, deck == 30, "deck=%d want 30" % deck)

	var rows: Array = _coin_rows(duel)
	var want_op: int = ((who & 1) << 15) | COIN_OP
	if rows.is_empty():
		_check("arm %s: one 0xe0 coin row with the called face and the drawn result" % tag, false,
				"NO COIN ROW RECORDED - the toss was spent in code and never issued to the presentation")
		return
	if rows.size() != 1:
		_check("arm %s: exactly one coin row" % tag, false, "%d rows: %s" % [rows.size(), str(rows)])
		return
	var r: Array = rows[0]
	_check("arm %s: exactly one coin row" % tag, true, str(r))
	_check("arm %s: the row's op carries the activating player" % tag, int(r[0]) == want_op,
			"op=%d want %d" % [int(r[0]), want_op])
	_check("arm %s: the called face is Heads and the drawn result is %s" % [tag, "Heads" if want_result == 1 else "Tails"],
			int(r[1]) == 1 and int(r[2]) == want_result,
			"called=%d result=%d want 1/%d" % [int(r[1]), int(r[2]), want_result])
	_check("arm %s: the coin belongs to no field card, so the zone operand is 0" % tag, int(r[3]) == 0,
			"c=%d want 0" % int(r[3]))


func _ready() -> void:
	var data := ""
	for a in OS.get_cmdline_user_args():
		if str(a).begins_with("--data="):
			data = str(a).substr(7)
	if data == "":
		_bail("no --data=<pack> on the command line")
		print("== CUSTOM COIN PRESENT UNVERIFIED")
		get_tree().quit(2)
		return
	_index_names()
	print("== Fiend Comedian 2774: the coin the card's text promises, read from duel().recorded")

	_arm(data, "A", 1, 0, 1)
	_arm(data, "B", 3, 0, 0)
	_arm(data, "C", 1, 1, 1, false)   # the CPU seat: no declared pick, by rule

	if unverified:
		print("== CUSTOM COIN PRESENT UNVERIFIED (a board could not be built; this is not a verdict)")
		get_tree().quit(2)
		return
	print("== CUSTOM COIN PRESENT %s (%d failed)" % ["PASS" if failed == 0 else "FAIL", failed])
	get_tree().quit(0 if failed == 0 else 1)
