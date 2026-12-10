extends "res://tests/duel_harness/duel_harness.gd"
## QUESTION: Skill Drain 2644 prints "Negate the effects of all face-up monsters while they are face-up on the field
## (but their effects can still be activated)". Twelve sites in custom_effects_monsters_2.gd gated a trigger that
## resolves AFTER the card has left the field, so the gate switched off an effect Skill Drain cannot reach.
##
## THIS CELL MEASURES ONE THING PER ARM: whether the branch runs at all. Each arm builds its own board, puts the card
## where the branch expects to find it (the Graveyard for a destroyed trigger, the Graveyard for a GY Standby effect),
## and then calls the hook. The effect's own outcome is the evidence: a pile or a monster zone moves. With the gate in
## place nothing moves, because the branch never executes; with the gate gone the branch asks, this cell answers yes,
## and something moves.
##
## EVERY ARM CARRIES ITS OWN CONTROL, taken immediately before it: the same board with NO Skill Drain must move too.
## Without that control an arm that reads "nothing moved" cannot be told apart from a fixture that could never move,
## and a cell in that state reads green while measuring nothing.
##
## ARMS 1-12, one per site, card and hook:
##    1 3183 Wake Up Your Elemental HERO      on_destroyed, destroyed, SS a Warrior from hand
##    2 3263 Elemental HERO Core              on_destroyed, destroyed, SS a Level<=8 E-HERO Fusion from GY
##    3 3230 Yubel                            on_destroyed, destroyed, SS 3231 from Deck
##    4 3232 Spirit of Yubel                  on_destroyed, destroyed, SS a Yubel from Deck
##    5 3184 Elemental HERO Darkbright        on_destroyed, by battle, destroys an opponent's monster
##    6 3187 Elemental HERO Shadow Mist       on_destroyed, sent to GY, adds a HERO from Deck
##    7 3269 Elemental HERO Flash             on_destroyed, by battle, banishes itself and 3 names, adds a Spell
##    8 3315 Wroughtweiler                    on_destroyed, by battle, adds a HERO and Polymerization from GY
##    9 3704 Destiny HERO - Double Dude       on_standby_tick, in GY, two tokens
##   10 3627 Destiny HERO - Departed          on_standby_tick, in GY, SS to the opponent's field
##   11 3633 Destiny HERO - Fear Monger       on_standby_tick, battle-destroyed then GY, SS another Destiny HERO
##   12 3231 Yubel - Terror Incarnate         on_left_field, leaves the field, SS 3234
##
## ARM 13 IS THE GUARD, and it is the arm that fails if a fix deletes drain tests wholesale: 2633 Sengenjin Wakes
## face up, Skill Drain face up, destroyed by a monster effect - it must BE DESTROYED, because its protection is a
## face-up monster's continuous effect. Its control is the same board with no Skill Drain, where it survives.
##
## ARMS 15 AND 16 ARE THE TWO C2 SITES THIS FILE DID NOT CARRY, from the call-site census: 3252 Ojama Blue and 3512
## Timaeus the Knight of Destiny, both destroyed by battle, both resolving with the card already in the Graveyard. Their
## gates are removed by drain-c2-two-offfield-sites, which does not land until these two arms exist.
##
## ARM 14 IS THE CELL'S OWN NO-OP CONTROL: on_destroyed for 2686 X-Head Cannon, which is not one of the twelve, with
## Skill Drain face up. Nothing may move. If this arm moves, the hook has a side effect this cell is not accounting
## for and every arm above it is suspect.
##
## EXPECTED LADDER, on the tree, not assumed:
##   before the patch   arms 1-12 red (nothing moves under Skill Drain), 13 and 14 green
##   after the patch    all fourteen green
##
## HOW THE YES IS GIVEN. Headless Godot declines every optional prompt (_ask_optional_ui returns false when
## DisplayServer is headless), so a cell that only calls the hook would see the No branch and report "nothing moved"
## for a branch that did run. The duel is therefore put in network mode and CustomDuelOps.net_test_hook answers yes,
## which is the same single-engine test path the harness uses for its NET_DESTROYED op. Every prompt that fires is
## printed, so an arm that moved because of a different prompt is visible rather than inferred.
##
## ARMS 4 AND 8, named rather than left to a silent green. Arm 4 (3232 destroyed -> revive a "Yubel") seeds 3230,
## because ss_route_ok refuses 3231 and 3234 and the clause can legally reach 3230 and another 3232. Arm 8 (3315
## destroyed by battle -> add a HERO and a Polymerization) seeds 2555 Elemental HERO Avian and 1003, which is
## NATIVE_POLYMERIZATION and one of the two ids the branch's filter accepts, so the board matches what the branch asks
## for. If arm 8 still moves nothing with no Skill Drain, then its pick path is not reachable from a cell and the arm
## cannot exist as written; the cell bails rather than passing, which is the honest outcome and is what it does.
##
## A CELL CAN DEPEND ON THE SHUFFLE, and this file did. start_normal(decks, 0, 1234) draws an opening hand from a
## seeded shuffle of THAT ARM'S list, so the same seed over a different deck deals a different hand - and an arm whose
## card happens to be drawn takes a different path through _place than one whose card stays in the Deck. Arm 1 (3183)
## was the only arm in this file that had never built for exactly that reason: its copy was drawn, the hand path
## summons without ignore_conditions, and the card's own Summoning condition refused it silently. That is a class of
## fixture fragility worth naming in the harness notes: a cell that passes or fails on a draw is a cell whose verdict
## depends on the seed, and the fix is to make every path through the board builder say which path it took.
##
## NOT MEASURED: whether the summoned card's own restrictions hold, whether the tokens' Type/Attribute match the
## printed ones (the pack has no token row - see the note at on_standby_tick), and every on-field site in the same
## file, which must stay gated. The guard arm is the only evidence on that side.
##
## RUN:
##   godot --headless --path game res://tests/duel_harness/drain_offfield_trigger_probe.tscn -- --data=<pack>

const SKILL_DRAIN := 2644
const PLAIN := 2686
const OJAMA_BLUE := 3252       # arm 15: destroyed by battle -> add 2 Ojama cards from the Deck
const OJAMA_A := 3177          # two Ojama cards to be found
const OJAMA_B := 3178
const KNIGHT_OF_DESTINY := 3512  # arm 16: destroyed by battle -> SS 3 Legendary Knights
const KNIGHTS := [3500, 3501, 3502]
const NORMAL_SPELL := 2522      # Brain Control: a Normal Spell, for 3269's add
const POLY := 1003              # Polymerization, for 3315's add
const SETTLE := 2500

var failed := 0
var unverified := false
var asks: Array = []


func _check(label: String, ok: bool, detail: String) -> void:
	if ok:
		print("  OK   %s (%s)" % [label, detail])
	else:
		failed += 1
		print("  FAIL %s (%s)" % [label, detail])


## Set instead of calling get_tree().quit(2) and carrying on: quit is DEFERRED, so a bare call leaves the run alive and
## the next arm runs against a half-built board. Every caller returns out of its arm, and the verdict exits 2.
func _bail(why: String) -> void:
	unverified = true
	print("  UNVERIFIED %s" % why)


func _yes_hook() -> void:
	asks.clear()
	CustomDuelOps.net_test_hook = func(kind: String, text: String, _extra: Dictionary) -> Dictionary:
		asks.append("%s:%s" % [kind, text.substr(0, 48)])
		return {"yes": true, "val": 0}


func _hook_off() -> void:
	CustomDuelOps.net_test_hook = Callable()


func _deck(extra: Array) -> PackedInt32Array:
	var mainc: PackedInt32Array = _filler()
	for c in extra:
		mainc.append(int(c))
	return mainc


## Move one copy of `cid` to `loc`, from wherever the deal put it. False when the card is not in this deck at all, which
## is a fixture failure, not a verdict.
func _move(duel, p: int, cid: int, loc: int) -> bool:
	for l in [CustomDuelOps.LOC_HAND, CustomDuelOps.LOC_DECK, CustomDuelOps.LOC_GRAVE, CustomDuelOps.LOC_BANISH, CustomDuelOps.LOC_FUSION]:
		var i: int = CustomDuelOps.find_pile_index_by_id(duel, p & 1, l, cid)
		if i < 0:
			continue
		if l == loc:
			return true
		return CustomDuelOps.move_pile_card(duel, p & 1, l, i, p & 1, loc) > 0
	return false


func _place(duel, p: int, cid: int) -> int:
	# v2's path, restored verbatim, because it is the one that boarded 3263, 3184 and 3512 on this tree. Two additions
	# sit outside it and only a card whose move is refused can reach either.
	for l in [CustomDuelOps.LOC_HAND, CustomDuelOps.LOC_DECK, CustomDuelOps.LOC_GRAVE, CustomDuelOps.LOC_FUSION]:
		var i: int = CustomDuelOps.find_pile_index_by_id(duel, p & 1, l, cid)
		if i < 0:
			continue
		if l != CustomDuelOps.LOC_HAND:
			if CustomDuelOps.move_pile_card(duel, p & 1, l, i, p & 1, CustomDuelOps.LOC_HAND) <= 0:
				# ONE CHANGE FROM v2, and it is the whole of arm 1. v2 returned -1 here, and 3183 is the card whose
				# move reports nothing positive where 3263, 3184 and 3512 report positive. Do not decide on the count:
				# the reads below are what can see where the card actually is.
				break
		break
	var hi: int = CustomDuelOps.find_pile_index_by_id(duel, p & 1, CustomDuelOps.LOC_HAND, cid)
	if hi < 0:
		# A FUSION monster does not land in the hand: the engine files it in its own pile by card type. Measured
		# 2026-12-10 (the 3292 cell, a4ceb860): move_pile_card(deck -> hand) for Magma Neos 3211 returns and the card
		# appears at LOC_FUSION index 0, while Elemental HERO Neos 2561 reaches hand index 6. This read is the path that
		# boarded arms 2, 5 and 16 and it is not to be rearranged: reading the Extra Deck BEFORE the move above finds
		# nothing, because the move is what relocates the card there.
		var fi: int = CustomDuelOps.find_pile_index_by_id(duel, p & 1, CustomDuelOps.LOC_FUSION, cid)
		if fi >= 0:
			var fz: int = CustomDuelOps.special_summon_from_pile(duel, p & 1, CustomDuelOps.LOC_FUSION, fi, p & 1, true, false, -1, true)
			if fz < 0:
				print("  PRINT _place: %d is in the Extra Deck and special_summon_from_pile refused it (fz=%d)" % [cid, fz])
				return -1
			if CustomDuelOps.zone_id(duel, p & 1, fz) != cid:
				print("  PRINT _place: %d summoned from the Extra Deck but zone %d holds %d" % [cid, fz, CustomDuelOps.zone_id(duel, p & 1, fz)])
				return -1
			return fz
		# LAST RESORT, only when the card is in neither the hand nor the Extra Deck after that move: summon it from the
		# pile it is actually in, the way a Deck-summoning effect does, with ignore_conditions because it is a fixture.
		var di: int = CustomDuelOps.find_pile_index_by_id(duel, p & 1, CustomDuelOps.LOC_DECK, cid)
		if di >= 0:
			var dz: int = CustomDuelOps.special_summon_from_pile(duel, p & 1, CustomDuelOps.LOC_DECK, di, p & 1, true, false, -1, true)
			if dz >= 0 and CustomDuelOps.zone_id(duel, p & 1, dz) == cid:
				print("  PRINT _place: %d summoned from the Deck (last resort: it is in neither hand nor Extra Deck after the move)" % cid)
				return dz
			print("  PRINT _place: %d is in the Deck and special_summon_from_pile refused it (dz=%d)" % [cid, dz])
			return -1
		print("  PRINT _place: %d is in no pile this helper can reach (hand, Deck, Graveyard, Extra Deck)" % cid)
		return -1
	var z: int = CustomDuelOps.special_summon_from_pile(duel, p & 1, CustomDuelOps.LOC_HAND, hi, p & 1)
	if z < 0:
		# ONE RETRY, ON THIS PATH AND NOWHERE ELSE. The five-argument call above passes no ignore_conditions, so a card
		# whose own text forbids a Special Summon from the hand is refused here and the arm loses its board without
		# saying so: 3183 Wake Up Your Elemental HERO is that case, and it is the only arm in this file that has never
		# built. The retry is the same card from the same pile, once, with ignore_conditions, because what these arms
		# measure is the off-field trigger and not the summon legality of a card arriving from the hand. The Extra Deck
		# and Deck routes below are untouched: they already pass ignore_conditions and they are not reachable from here.
		var hi2: int = CustomDuelOps.find_pile_index_by_id(duel, p & 1, CustomDuelOps.LOC_HAND, cid)
		if hi2 >= 0:
			z = CustomDuelOps.special_summon_from_pile(duel, p & 1, CustomDuelOps.LOC_HAND, hi2, p & 1, true, false, -1, true)
		if z < 0:
			print("  PRINT _place: %d is in the hand and both the plain and the ignore_conditions summon refused it (z=%d)" % [cid, z])
			return -1
	if CustomDuelOps.zone_id(duel, p & 1, z) != cid:
		print("  PRINT _place: %d summoned from the hand but zone %d holds %d" % [cid, z, CustomDuelOps.zone_id(duel, p & 1, z)])
		return -1
	return z


func _place_st(duel, cid: int) -> int:
	var hi: int = CustomDuelOps.find_pile_index_by_id(duel, 0, CustomDuelOps.LOC_HAND, cid)
	if hi < 0:
		var i: int = CustomDuelOps.find_pile_index_by_id(duel, 0, CustomDuelOps.LOC_DECK, cid)
		if i < 0:
			return -1
		if CustomDuelOps.move_pile_card(duel, 0, CustomDuelOps.LOC_DECK, i, 0, CustomDuelOps.LOC_HAND) <= 0:
			return -1
		hi = CustomDuelOps.find_pile_index_by_id(duel, 0, CustomDuelOps.LOC_HAND, cid)
		if hi < 0:
			return -1
	var z: int = CustomDuelOps.set_st_from_pile(duel, 0, CustomDuelOps.LOC_HAND, hi, 0, true)
	if z < 0 or CustomDuelOps.zone_id(duel, 0, z) != cid or not CustomDuelOps.is_face_up(duel, 0, z):
		return -1
	return z


## What an arm is allowed to move: pile counts per side and the card id in each monster zone. No LP, so a burn effect
## firing elsewhere cannot be mistaken for this branch running.
func _snapshot(duel) -> Dictionary:
	var s := {}
	for p in 2:
		for loc in [CustomDuelOps.LOC_DECK, CustomDuelOps.LOC_HAND, CustomDuelOps.LOC_GRAVE, CustomDuelOps.LOC_BANISH, CustomDuelOps.LOC_FUSION]:
			s["%d/%d" % [p, loc]] = CustomDuelOps.pile_count(duel, p, loc)
		for z in 5:
			s["%d/z%d" % [p, z]] = CustomDuelOps.zone_id(duel, p, z)
	return s


func _diff(a: Dictionary, b: Dictionary) -> Array:
	var out: Array = []
	for k in a.keys():
		if a[k] != b.get(k):
			out.append("%s %s->%s" % [k, str(a[k]), str(b.get(k))])
	return out


func _board(data: String, with_drain: bool, extra: Array, opp_extra: Array) -> Variant:
	# Skill Drain has to be IN THE DECK before _place_st can set it: _filler() deals 40 Traps (2521/2522) and nothing
	# else, so a board built from `extra` alone has no 2644 in it, _place_st finds no copy in hand or Deck, returns -1
	# and every drain half bails as "could not be built". Measured 2026-12-10: ten drain boards unverified in one run
	# for this reason, while the same tree set the same card fine from the 2993 cell, whose deck list names it.
	var p0: Array = extra.duplicate()
	if with_drain:
		p0.append(SKILL_DRAIN)
	var duel: Duel = Duel.create(data, "yugi")
	var decks: Array[Dictionary] = [
		{"main": _deck(p0), "side": PackedInt32Array(), "fusion": PackedInt32Array()},
		{"main": _deck(opp_extra), "side": PackedInt32Array(), "fusion": PackedInt32Array()},
	]
	duel.start_normal(decks, 0, 1234)
	duel.run_until_idle(SETTLE)
	if with_drain:
		if _place_st(duel, SKILL_DRAIN) < 0:
			return null
		duel.run_until_idle(SETTLE)
	if CustomDuelOps.is_skill_drain_active(duel) != with_drain:
		return null
	# A second blanket gate on the board would make the arm measure that gate instead of Skill Drain.
	for other in [3915, 3400, 3004, 2846, 2619, 2576]:
		if CustomDuelOps.has_faceup_id(duel, 0, other) or CustomDuelOps.has_faceup_id(duel, 1, other):
			return null
	return duel


## Every card an arm needs has to be dealt to that side before it can be moved, so the board carries them.
func _seed_ids(cid: int) -> Array:
	match cid:
		3183:
			return [2555]
		3263:
			return [3184]
		3230:
			return [3231]
		3232:
			# 3230 Yubel, not 3234: the destroyed-revive clause asks ss_route_ok, which refuses 3231 and 3234 because
			# their own procedures only allow being summoned by 3230/3231 (custom_effects_monsters_2.gd:3885-3890).
			# Measured 2026-12-10: with 3234 seeded the arm moved nothing even with no Skill Drain, and the board was
			# asking for a target the engine is right to refuse.
			return [3230]
		3187:
			return [2555]
		3269:
			return [2555, 2556, 2557, NORMAL_SPELL]
		3315:
			return [2555, POLY]
		3633:
			return [3627]
		3231:
			return [3234]
		_:
			return []


## The cards each branch needs to have a legal thing to do. False means the board cannot express the arm.
func _seed(duel, cid: int) -> bool:
	match cid:
		3183:
			CustomDuelOps.state(duel).get_or_add("fusion_summoned_tally", {})["3183:0"] = 9
			return _move(duel, 0, 2555, CustomDuelOps.LOC_HAND)      # Avian: a Warrior, race 15
		3263:
			return _move(duel, 0, 3184, CustomDuelOps.LOC_GRAVE)     # Darkbright: an E-HERO Fusion, Level 8
		3230:
			return _move(duel, 0, 3231, CustomDuelOps.LOC_DECK)
		3232:
			return _move(duel, 0, 3230, CustomDuelOps.LOC_DECK)
		3184:
			return _place(duel, 1, PLAIN) >= 0
		3187:
			return _move(duel, 0, 2555, CustomDuelOps.LOC_DECK)
		3269:
			return _move(duel, 0, 2555, CustomDuelOps.LOC_GRAVE) and _move(duel, 0, 2556, CustomDuelOps.LOC_GRAVE) \
					and _move(duel, 0, 2557, CustomDuelOps.LOC_GRAVE) and _move(duel, 0, NORMAL_SPELL, CustomDuelOps.LOC_GRAVE)
		3315:
			return _move(duel, 0, 2555, CustomDuelOps.LOC_GRAVE) and _move(duel, 0, POLY, CustomDuelOps.LOC_GRAVE)
		3633:
			CustomDuelOps.note_battle_destroyed(duel, 0, 3633)
			return _move(duel, 0, 3627, CustomDuelOps.LOC_GRAVE)     # another Destiny HERO in the GY
		3231:
			return _move(duel, 0, 3234, CustomDuelOps.LOC_DECK)
		_:
			return true


func _in_grave_arm(cid: int) -> bool:
	return cid == 3704 or cid == 3627 or cid == 3633 or cid == 3231


func _by_battle(cid: int) -> bool:
	return cid == 3184 or cid == 3269 or cid == 3315


## One arm: build, seed, settle the board into the state the branch expects, then run the hook with the yes hook up and
## report what moved. Named _run_arm, not _run: the harness base declares the virtual _run() -> void, and an override
## whose signature differs is a parse error, so a cell that called this _run never built at all. drain_grant_paths_probe
## uses the same name for the same reason. Returns {"diff": Array, "asks": Array} or null when the board cannot be built.
func _run_arm(data: String, cid: int, with_drain: bool) -> Variant:
	var extras: Array = _seed_ids(cid)
	extras.append(cid)
	var opp_extra: Array = [] if cid != 3184 else [PLAIN]
	var duel: Variant = _board(data, with_drain, extras, opp_extra)
	if duel == null:
		print("  PRINT _run_arm: %d (drain=%s) has no board: _board refused it (Skill Drain not face up, or another blanket gate is on the field)" % [cid, str(with_drain)])
		return null
	if _in_grave_arm(cid):
		if not _move(duel, 0, cid, CustomDuelOps.LOC_GRAVE):
			print("  PRINT _run_arm: %d could not be moved into the Graveyard" % cid)
			return null
	else:
		var z: int = _place(duel, 0, cid)
		if z < 0:
			print("  PRINT _run_arm: %d could not be placed (see the _place line above for the pile it was in)" % cid)
			return null
		# The branch runs on the far side of the destruction: put the card in the Graveyard first, so the arm measures
		# the trigger and not the destroy that produced it.
		if CustomDuelOps.destroy_zone(duel, 0, z, _by_battle(cid)) == false:
			print("  PRINT _run_arm: %d was placed in zone %d and destroy_zone refused to destroy it (by_battle=%s)" % [cid, z, str(_by_battle(cid))])
			return null
		duel.run_until_idle(SETTLE)
		if CustomDuelOps.zone_idx(duel, 0, z) != 0:
			print("  PRINT _run_arm: %d was destroyed but zone %d is not empty afterwards" % [cid, z])
			return null
	if not _seed(duel, cid):
		print("  PRINT _run_arm: %d is placed but its seed could not be laid (the cards its branch needs are not where _seed puts them)" % cid)
		return null
	duel.run_until_idle(SETTLE)
	var before: Dictionary = _snapshot(duel)
	# net_role answers "" unless the duel is in network mode, and with "" ask_optional goes to the UI, which headless
	# declines. The hook is only consulted on the network path, so the mode is switched for the hook call alone and
	# restored after it: the board itself was built and destroyed as an offline duel.
	var mode: int = int(duel.game_mode)
	duel.game_mode = DuelBase.GAME_NETWORK
	_yes_hook()
	match cid:
		3704, 3627, 3633:
			CustomEffectsMonsters2.on_standby_tick(duel, 0)
		3231:
			CustomEffectsMonsters2.on_left_field(duel, 0, 3231)
		_:
			CustomCardEffects.on_destroyed(duel, 0, cid, _by_battle(cid), false)
	duel.run_until_idle(SETTLE)
	var seen: Array = asks.duplicate()
	_hook_off()
	duel.game_mode = mode
	return {"diff": _diff(before, _snapshot(duel)), "asks": seen}


## Arm 15: Ojama Blue 3252, destroyed by battle, two Ojama cards in the Deck. Returns {"diff", "asks"} or null.
func _ojama_arm(data: String, with_drain: bool) -> Variant:
	var duel: Variant = _board(data, with_drain, [OJAMA_BLUE, OJAMA_A, OJAMA_B], [])
	if duel == null:
		return null
	var z: int = _place(duel, 0, OJAMA_BLUE)
	if z < 0:
		return null
	if CustomDuelOps.destroy_zone(duel, 0, z, true) == false:
		return null
	duel.run_until_idle(SETTLE)
	if CustomDuelOps.zone_idx(duel, 0, z) != 0:
		return null
	var before: Dictionary = _snapshot(duel)
	var mode: int = int(duel.game_mode)
	duel.game_mode = DuelBase.GAME_NETWORK
	_yes_hook()
	CustomOjama.on_destroyed(duel, 0, OJAMA_BLUE, true)
	duel.run_until_idle(SETTLE)
	var seen: Array = asks.duplicate()
	_hook_off()
	duel.game_mode = mode
	return {"diff": _diff(before, _snapshot(duel)), "asks": seen}


## Arm 16: Timaeus the Knight of Destiny 3512, destroyed by battle, the three Legendary Knights seeded. Returns the same
## shape or null.
func _knight_arm(data: String, with_drain: bool) -> Variant:
	var extra: Array = [KNIGHT_OF_DESTINY]
	for k in KNIGHTS:
		extra.append(int(k))
	var duel: Variant = _board(data, with_drain, extra, [])
	if duel == null:
		return null
	var z: int = _place(duel, 0, KNIGHT_OF_DESTINY)
	if z < 0:
		return null
	if CustomDuelOps.destroy_zone(duel, 0, z, true) == false:
		return null
	duel.run_until_idle(SETTLE)
	if CustomDuelOps.zone_idx(duel, 0, z) != 0:
		return null
	var before: Dictionary = _snapshot(duel)
	var mode: int = int(duel.game_mode)
	duel.game_mode = DuelBase.GAME_NETWORK
	_yes_hook()
	CustomLegendary.on_knight_of_destiny_destroyed(duel, 0, true)
	duel.run_until_idle(SETTLE)
	var seen: Array = asks.duplicate()
	_hook_off()
	duel.game_mode = mode
	return {"diff": _diff(before, _snapshot(duel)), "asks": seen}


## Arm 13: 2633 Sengenjin Wakes, whose protection is a face-up monster's continuous effect. Under Skill Drain it must be
## destroyed. Returns [destroyed, survived_without_drain] or null.
func _guard(data: String, with_drain: bool) -> Variant:
	var duel: Variant = _board(data, with_drain, [2633], [])
	if duel == null:
		return null
	var z: int = _place(duel, 0, 2633)
	if z < 0:
		return null
	CustomCardEffects.on_continuous_enforce(duel)
	duel.run_until_idle(SETTLE)
	var st: Dictionary = CustomDuelOps.state(duel)
	st["effect_source"] = "monster"
	st["effect_source_p"] = 1
	st["effect_targeted"] = false
	st["native_src"] = {"p": 1, "type": 0x01, "cid": 0}
	var destroyed: bool = CustomDuelOps.destroy_zone(duel, 0, z, false)
	duel.run_until_idle(SETTLE)
	return destroyed and CustomDuelOps.zone_idx(duel, 0, z) == 0


## Arm 14: the cell's own no-op control. A card that is not one of the twelve, the same hook, Skill Drain up.
func _noop(data: String) -> Variant:
	var duel: Variant = _board(data, true, [PLAIN], [])
	if duel == null:
		return null
	var z: int = _place(duel, 0, PLAIN)
	if z < 0:
		return null
	if CustomDuelOps.destroy_zone(duel, 0, z, false) == false:
		return null
	duel.run_until_idle(SETTLE)
	var before: Dictionary = _snapshot(duel)
	var mode: int = int(duel.game_mode)
	duel.game_mode = DuelBase.GAME_NETWORK
	_yes_hook()
	CustomCardEffects.on_destroyed(duel, 0, PLAIN, false, false)
	duel.run_until_idle(SETTLE)
	var seen: Array = asks.duplicate()
	_hook_off()
	duel.game_mode = mode
	return {"diff": _diff(before, _snapshot(duel)), "asks": seen}


func _ready() -> void:
	var data := ""
	for a in OS.get_cmdline_user_args():
		if str(a).begins_with("--data="):
			data = str(a).substr(7)
	if data == "":
		_bail("no --data=<pack> on the command line")
		print("== DRAIN OFF-FIELD TRIGGER UNVERIFIED")
		get_tree().quit(2)
		return
	print("== Skill Drain vs triggers that resolve after the card has left the field")

	var arms := [
		[3183, "Wake Up Your Elemental HERO: SS a Warrior from hand"],
		[3263, "Elemental HERO Core: SS a Level<=8 E-HERO Fusion from GY"],
		[3230, "Yubel: SS 3231 from Deck"],
		[3232, "Spirit of Yubel: SS a Yubel from Deck"],
		[3184, "Elemental HERO Darkbright: destroy an opponent's monster"],
		[3187, "Elemental HERO Shadow Mist: add a HERO from Deck"],
		[3269, "Elemental HERO Flash: banish itself and 3 names, add a Spell"],
		[3315, "Wroughtweiler: add a HERO and Polymerization"],
		[3704, "Destiny HERO - Double Dude: two tokens"],
		[3627, "Destiny HERO - Departed: SS to the opponent's field"],
		[3633, "Destiny HERO - Fear Monger: SS another Destiny HERO"],
		[3231, "Yubel - Terror Incarnate: SS 3234"],
	]
	for i in arms.size():
		var cid: int = int(arms[i][0])
		var label: String = str(arms[i][1])
		var control: Variant = _run_arm(data, cid, false)
		if control == null:
			_bail("the no-drain control board for arm %d (%s) could not be built" % [i + 1, label])
			continue
		print("  PRINT arm%d control drain=false moved=%s asks=%s" % [i + 1, str(control["diff"]), str(control["asks"])])
		var c_moved: bool = not (control["diff"] as Array).is_empty()
		var c_asked: bool = not (control["asks"] as Array).is_empty()
		if not c_moved and not c_asked:
			_bail("arm %d (%s) neither moves nor asks anything with no Skill Drain, so its drain arm would measure nothing" % [i + 1, label])
			continue
		# TWO OBSERVABLES, because two shapes of clause. A clause that resolves without asking moves a pile or a zone;
		# a clause whose payoff is the player's pick (3187's add, 3315's two adds) opens a window, and a headless direct
		# call has nobody to answer it, so the pile does not move even with the gate gone. The window IS the evidence the
		# gate controls: with the gate the branch never runs and never asks. Measured 2026-12-10 on the first run: arms 6
		# and 8 moved nothing with no Skill Drain and were reported as unverified, which was the fixture reading its own
		# picker rather than the gate.
		_check("arm %d control: %s runs with no Skill Drain" % [i + 1, label], true,
				"moved %d asks %d" % [(control["diff"] as Array).size(), (control["asks"] as Array).size()])
		var test: Variant = _run_arm(data, cid, true)
		if test == null:
			_bail("the Skill Drain board for arm %d (%s) could not be built" % [i + 1, label])
			continue
		print("  PRINT arm%d drain=true moved=%s asks=%s" % [i + 1, str(test["diff"]), str(test["asks"])])
		var t_moved: bool = not (test["diff"] as Array).is_empty()
		var t_asked: bool = not (test["asks"] as Array).is_empty()
		if c_moved:
			_check("arm %d: %s still fires under Skill Drain" % [i + 1, label], t_moved,
					"moved %d" % (test["diff"] as Array).size())
		else:
			_check("arm %d: %s still ASKS under Skill Drain" % [i + 1, label], t_asked,
					"asks %d" % (test["asks"] as Array).size())

	# Arms 15 and 16: the two C2 sites this file did not carry. Control first, same discipline as the twelve above.
	var c2 := [[15, "Ojama Blue 3252: add 2 Ojama cards from the Deck", Callable(self, "_ojama_arm")],
			[16, "Timaeus the Knight of Destiny 3512: SS 3 Legendary Knights", Callable(self, "_knight_arm")]]
	for spec in c2:
		var num: int = int(spec[0])
		var label: String = str(spec[1])
		var fn: Callable = spec[2]
		var ctl: Variant = fn.call(data, false)
		if ctl == null:
			_bail("the no-drain control board for arm %d (%s) could not be built" % [num, label])
			continue
		print("  PRINT arm%d control drain=false moved=%s asks=%s" % [num, str(ctl["diff"]), str(ctl["asks"])])
		if (ctl["diff"] as Array).is_empty():
			_bail("arm %d (%s) moves nothing even with no Skill Drain, so its drain arm would measure nothing" % [num, label])
			continue
		_check("arm %d control: %s fires with no Skill Drain" % [num, label], true, "moved %d" % (ctl["diff"] as Array).size())
		var tst: Variant = fn.call(data, true)
		if tst == null:
			_bail("the Skill Drain board for arm %d (%s) could not be built" % [num, label])
			continue
		print("  PRINT arm%d drain=true moved=%s asks=%s" % [num, str(tst["diff"]), str(tst["asks"])])
		_check("arm %d: %s still fires under Skill Drain" % [num, label], not (tst["diff"] as Array).is_empty(),
				"moved %d" % (tst["diff"] as Array).size())

	# Arm 13, the guard.
	var guard_control: Variant = _guard(data, false)
	if guard_control == null:
		_bail("the guard control board (2633, no Skill Drain) could not be built")
	else:
		# 2633 prints "Cannot be destroyed by monster effects" and that is a face-up monster's continuous effect, so
		# with no Skill Drain it SURVIVES: the assertion is `not destroyed`, and _guard returns destroyed. Measured
		# 2026-12-10: the board was right and the assertion was inverted, which read as a broken control.
		_check("arm 13 control: 2633 survives with no Skill Drain", not bool(guard_control), "destroyed=%s" % str(guard_control))
		var guard_test: Variant = _guard(data, true)
		if guard_test == null:
			_bail("the guard board (2633 under Skill Drain) could not be built")
		else:
			print("  PRINT arm13 guard drain=true destroyed=%s" % str(guard_test))
			_check("arm 13 guard: 2633 IS destroyed under Skill Drain", bool(guard_test), "destroyed=%s" % str(guard_test))

	# Arm 14, the no-op control.
	var noop: Variant = _noop(data)
	if noop == null:
		_bail("the no-op control board (2686 under Skill Drain) could not be built")
	else:
		print("  PRINT arm14 noop drain=true moved=%s asks=%s" % [str(noop["diff"]), str(noop["asks"])])
		_check("arm 14: on_destroyed for a card outside the twelve moves nothing", (noop["diff"] as Array).is_empty(),
				"moved %d" % (noop["diff"] as Array).size())

	if unverified:
		print("== DRAIN OFF-FIELD TRIGGER UNVERIFIED (a board could not be built; this is not a verdict)")
		get_tree().quit(2)
		return
	print("== DRAIN OFF-FIELD TRIGGER %s" % ("PASS" if failed == 0 else "FAIL"))
	get_tree().quit(0 if failed == 0 else 1)
