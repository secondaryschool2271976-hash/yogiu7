class_name CustomCardEffects
extends RefCounted
## Unified entry-point facade coordinating all 589 custom YGOJSON cards (2500..3129)
## across CustomEffectsTraps (97), CustomEffectsSpells (146), CustomEffectsMonsters1 (184),
## CustomEffectsMonsters2 (162), and CustomDuelOps across both Core and Joey engines.


static func all_registered_ids() -> Array[int]:
	var out: Array[int] = []
	for cid in CustomEffectsTraps.IDS:
		out.append(cid)
	for cid in CustomEffectsSpells.IDS:
		out.append(cid)
	for cid in CustomEffectsMonsters1.IDS:
		out.append(cid)
	for cid in CustomEffectsMonsters2.IDS:
		out.append(cid)
	for cid in CustomEffectsHorus.IDS:
		out.append(cid)
	for cid in CustomDuelOps.staples().IDS:
		out.append(cid)
	return out


## Cartas del juego original (id < 2500) cuyo efecto nativo no funciona y se sustituye por uno
## personalizado: los dos motores las tratan como cartas sin fila nativa (ver f59dbe0 / f56e540).
## Native cards (id < 2500) whose effect the port implements in GDScript: the engine's dispatch only reaches
## the custom hook for these ids. 1048 The Stern Mystic and 1521 Tornado Bird had no flip effect at all.
## 729 Dark-Eyes Illusionist and 1337 Bombardment Beetle added 2026-12-16: both have a custom FLIP arm and no working
## engine row, so they were the same shape as the five above EXCEPT that they were never overridden - and that showed up
## on one route only. A flip raised by a CARD EFFECT goes through CustomDuelOps.change_position, which dispatches the
## custom arm only when handles() answers true (custom_duel_ops.gd:5527, the same gate f54d420 uses), so a base-pack row
## was posted instead of the arm and 2830 Book of Taiyou flipped both cards into nothing: 729's designation never
## happened (p0.canatk stayed true) and 1337's Beetle never flipped or destroyed the opponent's set monster. Measured
## RED before this line and GREEN after it on tests/duel_harness/zz_flip_effect_route.json; the flip-summon and battle
## routes dispatch unconditionally and were already green (flip_nofixture.json, fl2_1.json) and stay green.
## Base-pack cards whose effect this layer replaces (all ids are below 2500). The equip-to-the-opponent arm
## landed for three of them when the native path was measured offering the activation and then linking
## nothing: Snatch Steal takes a face-up monster the OPPONENT controls, Germ Infection the same shape on a
## non-Machine, and Relinquished the same move as its own MONSTER effect onto itself. The custom shape they
## copy is CustomDuelOps.link_equip, which Millennium-Eyes Illusionist, Millennium-Eyes Restrict and
## Destiny HERO - Plasma already use. Ids only on the array line: the test that reads this list scans the
## whole initialiser for numbers, so prose inside it registers phantom overrides.
const NATIVE_OVERRIDES: Array[int] = [1532, 489, 540, 729, 1048, 1330, 1337, 1521,
	1068, 1046, 730, 1017, 1029, 1081, 1023]



static func overrides(cid: int) -> bool:
	return cid in NATIVE_OVERRIDES


## A RITUAL SPELL THAT CANNOT RESOLVE IS NOT OFFERED. Measured 2026-12-08: 720 Dark Magic Ritual and 669 Black
## Luster Ritual were both offered, activated and spent with no monster of the name in hand, because the ritual
## state machine is the only place that checks the required monster (duel_port_l.gd f56b5f0 state 0x80 ->
## f56ac80) and by then the Spell is already paid for. This answers the same question at the OFFER instead.
## Spell-keyed on purpose: f56ac20 syncs the ritual table for this card and returns its row, or -1 when the card
## is not a Ritual Spell at all, so every non-ritual card returns false and is untouched.
static func ritual_offer_refused(duel, p: int, idx: int) -> bool:
	if idx <= 0 or not CustomDuelOps.is_spell(duel, idx):
		return false
	var row: int = duel.f56ac20(idx)
	if row < 0:
		return false
	var req: int = duel.m.u32(0x5aa9f0 + row * 4) & 0x1fff
	if req == 0:
		return false
	return duel.f56ac80(p & 1, row) == 0


## A COPIER IS HANDLED even when no module claims its id. The 17 gates that call this function run BEFORE
## can_activate, so a copier that is not in an IDS list never reaches the redirect there and its copy silently does
## nothing: 3502 Hermos works today only by accident of its hooks. CustomLegendary.handles has existed all along
## without ever being called from here, and COPY_BINDINGS.has(cid) is the same guarantee for the next copier, so
## nobody has to remember a rule written in a comment.
static func handles(cid: int) -> bool:
	if cid < 2500:
		return overrides(cid)
	return (
		CustomEffectsTraps.handles(cid)
		or CustomEffectsSpells.handles(cid)
		or CustomEffectsMonsters1.handles(cid)
		or CustomEffectsMonsters2.handles(cid)
		or CustomEffectsHorus.handles(cid)
		or CustomEffectsHeroRemoval.handles(cid)
		or CustomLegendary.handles(cid)
		or CustomDuelOps.staples().handles(cid)
		or CustomDuelOps.COPY_BINDINGS.has(cid)
	)


## Chain-card categories read by the negate/redirect cards (their official conditions look at the chain link's
## operation info: "would destroy a monster", "would destroy a Spell/Trap", "could make them discard"). Spell/Trap
## activations only, curated from the official scripts (ygopro-scripts): ids are the game's internal card ids.
const CHAIN_DESTROYS_MONSTER_IDS := [335, 336, 660, 684, 939, 1001, 1005, 1022, 1023, 1037, 1056, 1067, 1097, 1157, 1211, 1213, 1301, 1322, 1425, 1451, 1536, 1548, 2521, 2598, 2647, 2748, 2773, 2787, 2802, 2828, 2829, 2867, 2978, 3012, 3073, 3106, 3165, 3168, 3172, 655, 1135]
const CHAIN_DESTROYS_ST_IDS := [671, 1004, 1009, 1061, 1062, 1067, 1079, 1094, 1134, 1135, 1158, 1545, 2704, 2719, 2775, 2787, 2802, 2916, 2921, 3118]
const CHAIN_HANDES_SELF_IDS := [590, 968, 1025, 1221]


static func map_core_event(reason: int, other: int) -> String:
	if other != 0:
		return "chain_negate"
	match reason:
		5:
			return "normal_summon"
		6, 7:
			return "summon"
		13, 14, 15:
			return "effect_damage_incoming"
		16:
			return "attack_declare"
		17:
			return "damage_step"
		18:
			return "destroyed_battle_gy"
		19:
			return "damage_calc"
		20, 21, 27, 30:
			return "destroyed_set"
		25, 26, 29:
			return "draw"
	return "free"


static func map_joey_event(ev_code: int, target: int) -> String:
	if target != 0:
		return "chain_negate"
	match ev_code:
		5:
			return "normal_summon"
		6, 7:
			return "summon"
		13, 14, 19, 20, 21:
			return "damage_step"
		16:
			return "effect_damage_incoming"
		18:
			return "attack_declare"
		22:
			return "draw"
		28:
			return "destroyed_battle_gy"
	return "free"


## The FIELD MENU has no chain entry to build a ctx from, so a set custom card used to be asked
## can_activate(..., {}) - every event and ctx read took its default and a card whose gate is an event
## (Blast Held by a Tribute 3073: "when an opponent's monster that was Tribute Summoned declares an attack")
## was never offered. This builds what the engine's own validator would have built for the live battle
## record, so the menu asks the same question the validator asks.
static func build_menu_ctx(duel) -> Dictionary:
	var ctx: Dictionary = {"event": "free", "other": 0, "hand": 0, "target_link": -1, "target_card_id": 0}
	var bflags: int = duel.m.u32(0xa114c0)
	var ap: int = bflags & 1
	var az: int = (bflags >> 8) & 7
	var dp: int = (bflags >> 1) & 1
	var dz: int = (bflags >> 11) & 7
	ctx["atk_p"] = ap
	ctx["atk_z"] = az
	ctx["def_p"] = dp
	ctx["def_z"] = dz
	# A live battle record is one whose attacking zone actually holds a monster: the record is stale once the
	# attack is over, and offering an "on attack" card then would be a worse bug than not offering it.
	if az >= 0 and az < 5 and CustomDuelOps.zone_idx(duel, ap, az) != 0:
		ctx["event"] = "attack_declare"
		ctx["tribute_summoned"] = bool(CustomDuelOps.zflags(duel, ap, az).get("tribute_summoned", false))
		ctx["amount"] = CustomDuelOps.battle_damage_to(duel, 1 - ap, ap, az, dp, -1 if (bflags & 4) != 0 else dz)
	return ctx


## What playing this card is worth on the board the duel is in, for the CPU's choice among several
## legal custom Spells. Default 0 for EVERY card: a card that has not been given a value keeps the
## ported answer (the first legal card in hand order wins), so this term changes nothing until a card
## opts in with its own line, and a card nobody has characterised is never ranked by a guess.
## What a card is worth spending NOW, for the CPU's custom hand Spell block. Six category bars, no card ids:
## a rule that needs a card named in it is a rule that goes stale the next time a card is added. Target
## existence is NOT answered here - the card's own legality probe (f551a40) has already answered it.
static func cpu_value(duel, p: int, raw_id: int, loc: int, _ctx: Dictionary) -> int:
	if loc != CustomDuelOps.LOC_HAND:
		return 1
	var index: int = duel.f401ad0(raw_id)
	var sub: int = (duel.f401a20(index) >> 17) & 7
	# TWO branches, not six. An equip bar and a field bar were written and then dropped: on every board that
	# could be built the CPU casts neither a custom Equip nor a custom Field Spell even with the block unchanged
	# (four of each driven in hand, 300 frames, gy=[] and all still in hand on the pre-change tree), so both bars
	# governed a behaviour that does not occur and neither could be witnessed. Unwitnessed branches are worse than
	# absent ones - a later reader trusts them.
	if sub == 5: # quick-play: worth it only with something to respond to, or on the opponent's turn
		# THE OPPONENT'S-TURN HALF IS GONE (2026-12-14). It returned 1 whenever the turn player was not the
		# card's owner, which is true on EVERY opponent turn whether or not anything has happened, and that is how
		# the CPU came to cast Book of Moon into a quiet board on the human's turn.
		# THREE THINGS THIS CHANGE DOES AND DOES NOT DO, all measured:
		#  (1) It removes the quiet-board cast. Cell QP A asserts the cast happens: GREEN on the unpatched tree,
		#      RED with this line. That is the fix working.
		#  (2) The CPU still does not answer a summon, a set, or a main-phase play with a Quick-Play. Measured
		#      before the change: the summon arm (core_summon then a pressed CPU window) reads RED on the
		#      unpatched tree, so no existing capability is lost - the capability was never there.
		#  (3) NO CELL IN THE CORPUS SHOWS THE CPU CASTING A QUICK-PLAY AT ALL after this line. The chain arm
		#      (a chain built by the human, the CPU holding 2520) reads RED on BOTH trees. Its caveat: that chain
		#      is built on the human's turn and the driver presses the human's phase panel, so the CPU may never
		#      have been given a decision frame there - the red says 'not in this window', not 'never'. A reader
		#      who sees only (1) and (2) will assume a legitimate response is being preserved. It is not shown.
		# 0xa15fc2 is the pending-chain counter: links are appended with it at duel_port_b.gd:214 and it is
		# zeroed when they transfer to the active list at duel_port_f.gd:1089, so nonzero means a response window
		# is open and zero means resolving, where casting is wrong.
		return 1 if int(duel.m.u16(0xa15fc2)) != 0 else 0
	return 1


static func build_core_ctx(duel, e: int, other: int, hand: int) -> Dictionary:
	var flags: int = duel.m.u16(e + 2)
	var p: int = flags & 1
	var reason: int = (flags >> 10) & 0x3f
	var ev: String = map_core_event(reason, other)
	var ctx: Dictionary = {"event": ev, "other": other, "hand": hand, "target_link": -1, "target_card_id": 0,
			"destroyed_id": int(CustomDuelOps.state(duel).get("last_destroyed_id", 0)), "destroyed_p": int(CustomDuelOps.state(duel).get("last_destroyed_p", -1)), "destroyed_battle": bool(CustomDuelOps.state(duel).get("last_destroyed_battle", false))}
	if other != 0:
		var oidx: int = duel.m.u16(other) & 0xfff
		ctx["chain_p"] = duel.m.u8(other + 2) & 1
		ctx["chain_cid"] = duel.cards.id_of(oidx) & 0xffff
		ctx["target_card_id"] = ctx["chain_cid"]
		if other >= 0xa15e80:
			ctx["target_link"] = int((other - 0xa15e80) / 0x14)
			ctx["target_entry"] = ctx["target_link"]
		var ot: int = CustomDuelOps.ctype(duel, oidx)
		ctx["is_spell"] = (ot == 0x16)
		ctx["is_trap"] = (ot == 0x15)
		ctx["is_monster"] = (ot < 0x15)
		var chain_cid_c: int = int(ctx["chain_cid"])
		ctx["destroys_monster"] = chain_cid_c in CHAIN_DESTROYS_MONSTER_IDS
		ctx["destroys_st"] = chain_cid_c in CHAIN_DESTROYS_ST_IDS
		ctx["opp_discards"] = chain_cid_c in CHAIN_HANDES_SELF_IDS
		# Core chain entries keep their card target as (player, zone) bytes at +6/+7 (0 = no target recorded).
		# Engine-native targeting cards (Change of Heart, Ring of Destruction...) record the target after the entry is built:
		# +10 low bits = 1 (single card), +12 player, +13 zone, both in the view of the machine that built the entry. The owner
		# bit (+2) tells whose view that is: an entry owned by the rival (bit 1) was built on the other machine, so flip the
		# player. The copy the receiver makes of such an entry also fills +6 with a flipped 0 (player 1), which is not a target.
		var native_target := false
		var tgt_p: int = 0
		var tgt_z: int = 0
		if other >= 0xa15a48 and (duel.m.u8(other + 10) & 7) == 1:
			native_target = true
			tgt_p = (duel.m.u8(other + 12) & 1) ^ (duel.m.u8(other + 2) & 1)
			tgt_z = duel.m.u8(other + 13)
		if native_target or (other >= 0xa15e80 and duel.m.u16(other + 6) != 0):
			if not native_target:
				tgt_p = duel.m.u8(other + 6)
				tgt_z = duel.m.u8(other + 7)
			if tgt_p <= 1 and tgt_z >= 5 and tgt_z < 10:
				ctx["targets_1_st"] = duel.m.u16(other + 8) == 0
			if tgt_p <= 1 and tgt_z < 5:
				ctx["target_p"] = tgt_p
				ctx["target_z"] = tgt_z
				var tgt_ix: int = CustomDuelOps.zone_idx(duel, tgt_p, tgt_z)
				if tgt_ix != 0 and CustomDuelOps.is_monster(duel, tgt_ix):
					# Exactly one target: the second target slot (+8) is empty.
					var single: bool = duel.m.u16(other + 8) == 0
					ctx["targets_1_monster"] = single
					ctx["targets_single_monster"] = single
					ctx["targets_sarc_or_mentor"] = CustomDuelOps.raw_id(duel, tgt_ix) in CustomDuelOps.SHINING_SARC_IDS
	if ev == "normal_summon" or ev == "summon":
		var sdesc: int = duel.m.u32(0xa15be0)
		var sp: int = sdesc & 1
		var sz: int = (sdesc >> 1) & 31
		ctx["summon_p"] = sp
		ctx["summon_z"] = sz
		ctx["summon_atk"] = CustomDuelOps.eff_atk(duel, sp, sz) if sz < 5 and CustomDuelOps.zone_idx(duel, sp, sz) != 0 else 0
	elif ev == "attack_declare" or ev == "damage_step" or ev == "damage_calc":
		var bflags: int = duel.m.u32(0xa114c0)
		var ap: int = bflags & 1
		var az: int = (bflags >> 8) & 7
		var dp: int = (bflags >> 1) & 1
		var dz: int = (bflags >> 11) & 7
		ctx["atk_p"] = ap
		ctx["atk_z"] = az
		ctx["def_p"] = dp
		ctx["def_z"] = dz
		ctx["recv_p"] = p
		ctx["amount"] = CustomDuelOps.battle_damage_to(duel, p, ap, az, dp, -1 if (bflags & 4) != 0 else dz)
		# Battling monsters seen from the card owner (Bark of Dark Ruler, Fiend-battle traps).
		var direct_atk: bool = (bflags & 4) != 0
		if ap == (p & 1):
			ctx["my_z"] = az
			ctx["opp_z"] = -1 if direct_atk else dz
		else:
			ctx["my_z"] = -1 if direct_atk else dz
			ctx["opp_z"] = az
		if az < 5:
			ctx["tribute_summoned"] = bool(CustomDuelOps.zflags(duel, ap, az).get("tribute_summoned", false))
		if ev == "damage_calc":
			# Core raises this window (reason 0x13) right after battle destroys are recorded and
			# before on_destroyed runs, so read the battle records here for "destroyed by battle" traps.
			var bd_atk_dead: bool = (duel.m.u8(0xa114c4 + ap * 12) & 8) != 0
			var bd_def_dead: bool = (duel.m.u8(0xa114d0 - ap * 12) & 8) != 0 and (bflags & 4) == 0
			var bd_atk_raw: int = duel.cards.id_of(duel.m.u16(0xa114c6 + ap * 12) & 0xfff) & 0xffff
			var bd_def_raw: int = duel.cards.id_of(duel.m.u16(0xa114d2 - ap * 12) & 0xfff) & 0xffff
			if bd_atk_dead and ap == (p & 1) and bd_atk_raw > 0:
				ctx["battle_destroyed_now"] = true
				ctx["owner_p"] = p & 1
				ctx["destroyed_p"] = p & 1
				ctx["destroyed_id"] = bd_atk_raw
				ctx["destroyed_battle"] = true
			elif bd_def_dead and dp == (p & 1) and bd_def_raw > 0:
				ctx["battle_destroyed_now"] = true
				ctx["owner_p"] = p & 1
				ctx["destroyed_p"] = p & 1
				ctx["destroyed_id"] = bd_def_raw
				ctx["destroyed_battle"] = true
	elif ev == "draw":
		ctx["draw_p"] = CustomDuelOps.turn_player(duel)
	elif ev == "effect_damage_incoming":
		ctx["recv_p"] = p
	elif ev == "destroyed_battle_gy":
		ctx["owner_p"] = p
	return ctx


static func build_joey_ctx(duel, effect: int, target: int, flag: int) -> Dictionary:
	var bits: int = duel.m.u16(effect + 2)
	var p: int = ((bits >> 14) & 1) ^ (bits & 1)
	var ev_code: int = (bits >> 6) & 0x3f
	var ev: String = map_joey_event(ev_code, target)
	var jb_st: Dictionary = CustomDuelOps.state(duel)
	# Joey never raises code 28 on a battle kill. Event 0x15 (21) fires when the killed card reaches the GY
	# (after on_destroyed(by_battle=true)), so treat it as "destroyed by battle" while that flag is still set.
	var jb_now: bool = ev_code == 21 and target == 0 and bool(jb_st.get("last_destroyed_battle", false)) and int(jb_st.get("last_destroyed_turn", -1)) == CustomDuelOps.turn_number(duel) and int(jb_st.get("last_destroyed_p", -1)) == p
	var ctx: Dictionary = {"event": ev, "other": target, "hand": flag, "target_link": -1, "target_card_id": 0, "battle_destroyed_now": jb_now, "owner_p": p if jb_now else -1,
			"destroyed_id": int(CustomDuelOps.state(duel).get("last_destroyed_id", 0)), "destroyed_p": int(CustomDuelOps.state(duel).get("last_destroyed_p", -1)), "destroyed_battle": bool(CustomDuelOps.state(duel).get("last_destroyed_battle", false))}
	if target != 0:
		var tidx: int = duel.m.u16(target) & 0xfff
		var tbits: int = duel.m.u16(target + 2)
		ctx["chain_p"] = ((tbits >> 14) & 1) ^ (tbits & 1)
		ctx["chain_cid"] = duel.cards.id_of(tidx) & 0xffff
		ctx["target_card_id"] = ctx["chain_cid"]
		if target >= 0xa55b40:
			ctx["target_link"] = int((target - 0xa55b40) / 20)
			ctx["target_entry"] = ctx["target_link"]
		var tt: int = CustomDuelOps.ctype(duel, tidx)
		ctx["is_spell"] = (tt == 0x16)
		ctx["is_trap"] = (tt == 0x15)
		ctx["is_monster"] = (tt < 0x15)
		var chain_cid_j: int = int(ctx["chain_cid"])
		ctx["destroys_monster"] = chain_cid_j in CHAIN_DESTROYS_MONSTER_IDS
		ctx["destroys_st"] = chain_cid_j in CHAIN_DESTROYS_ST_IDS
		ctx["opp_discards"] = chain_cid_j in CHAIN_HANDES_SELF_IDS
		_joey_chain_trace(duel, ev, target, int(ctx["chain_cid"]))
		# Joey chain entries keep their card targets as u16 refs at +6 + slot*2 (f583470/f592a50): bit 0 = engine player,
		# bits 4-7 = zone, count in the top 3 bits of the u16 at +4. Engine-absolute, same keys as the Core builder.
		if target >= 0xa55b40:
			var jt_n: int = duel.m.u16(target + 4) >> 13
			if jt_n >= 1 and jt_n <= 7:
				# Only refs that are field-card refs count (low nibble = plain player, zone card identity matches, as f583470 checks):
				# a real Monster Reborn entry (cid 1008) holds count 2 with refs 0x163c / 0x0d00 that are not field cards.
				var jt_slot: int = -1
				for jt_s in jt_n:
					var jt_r: int = duel.m.u16(target + 6 + jt_s * 2)
					if (jt_r & 0xf) <= 1 and ((jt_r & 0xff) >> 4) < 10 and int(duel.f583470(target, jt_s, 0)) != 0:
						jt_slot = jt_s
						break
				if jt_slot >= 0:
					var jt_ref: int = duel.m.u16(target + 6 + jt_slot * 2)
					var jt_p: int = jt_ref & 1
					var jt_z: int = (jt_ref & 0xff) >> 4
					var jt_single: bool = jt_n == 1
					if jt_z >= 5:
						ctx["targets_1_st"] = jt_single
					else:
						ctx["target_p"] = jt_p
						ctx["target_z"] = jt_z
						var jt_ix: int = CustomDuelOps.zone_idx(duel, jt_p, jt_z)
						if jt_ix != 0 and CustomDuelOps.is_monster(duel, jt_ix):
							ctx["targets_1_monster"] = jt_single
							ctx["targets_single_monster"] = jt_single
							ctx["targets_sarc_or_mentor"] = CustomDuelOps.raw_id(duel, jt_ix) in CustomDuelOps.SHINING_SARC_IDS
	if ev == "normal_summon" or ev == "summon":
		var sdesc: int = duel.m.u32(0xa55080)
		var sp: int = sdesc & 1
		var sz: int = (sdesc >> 1) & 0x1f
		ctx["summon_p"] = sp
		ctx["summon_z"] = sz
		ctx["summon_atk"] = CustomDuelOps.eff_atk(duel, sp, sz) if sz < 5 and CustomDuelOps.zone_idx(duel, sp, sz) != 0 else 0
	elif ev == "attack_declare" or ev == "damage_step" or ev == "damage_calc":
		var bflags: int = duel.m.u32(0xa57840)
		var ap: int = bflags & 1
		var az: int = (bflags >> 8) & 7
		var dp: int = (bflags >> 1) & 1
		var dz: int = (bflags >> 11) & 7
		ctx["atk_p"] = ap
		ctx["atk_z"] = az
		ctx["def_p"] = dp
		ctx["def_z"] = dz
		ctx["recv_p"] = p
		ctx["amount"] = CustomDuelOps.battle_damage_to(duel, p, ap, az, dp, -1 if (bflags & 4) != 0 else dz)
		# Battling monsters seen from the card owner (Bark of Dark Ruler, Fiend-battle traps).
		var direct_atk: bool = (bflags & 4) != 0
		if ap == (p & 1):
			ctx["my_z"] = az
			ctx["opp_z"] = -1 if direct_atk else dz
		else:
			ctx["my_z"] = -1 if direct_atk else dz
			ctx["opp_z"] = az
		if az < 5:
			ctx["tribute_summoned"] = bool(CustomDuelOps.zflags(duel, ap, az).get("tribute_summoned", false))
	elif ev == "draw":
		ctx["draw_p"] = CustomDuelOps.turn_player(duel)
	elif ev == "effect_damage_incoming":
		ctx["recv_p"] = p
	elif ev == "destroyed_battle_gy":
		ctx["owner_p"] = p
	return ctx


static func on_duel_reset(duel) -> void:
	# A seed marker is keyed by a queue ordinal: a reset throws the queue away, so the marker must go with it.
	CustomDuelOps.state(duel).erase("shadow_mist_gy_seeds")
	CustomDuelOps.reset_duel(duel)


## Continuous / Field Spells with no effect to activate once they are face-up: their effect is a hook elsewhere (stat
## changes, protection, triggers). Offering "Activate" for them again replayed the activation animation and did nothing.
## THE LAST SEVEN were added 2026-12-12, after a read of each one's printed text (the census of the 30 ids that reach
## CustomEffectsSpells.can_activate's `return true` with no arm of their own). Each hook is named, so the next reader
## checks the claim instead of re-deriving it:
##  2597 Level Limit - Area B: "Change all face-up Level 4 or higher monsters to Defense Position." - a continuous rule
##       applied by _apply_level_limit_b, nothing to activate.
##  2604 Marshmallon Glasses: "While "Marshmallon" is in your Monster Zone, your opponent cannot target monsters other
##       than "Marshmallon" for attacks." - continuous, read by the attack-target rule.
##  2788 Spiritual Energy Settle Machine: "all Spirit monsters remain face-up on the field and do not return to their
##       owners' hands during the End Phase", and its "Discard 1 card from your hand during each of your End Phases" is
##       the maintenance in on_end_phase, not an activation.
##  2838 Mirage of Nightmare: "Once per turn, during your opponent's Standby Phase: Draw until you have 4 cards in your
##       hand." - a mandatory trigger in on_standby_tick.
##  2845 Dark Snake Syndrome: "During each of your Standby Phases: Inflict damage to both players." - a mandatory
##       trigger in on_standby_tick.
##  2948 Senri Eye: "Once per turn, during each of your Standby Phases, you can pay 100 Life Points to look at 1 card on
##       the top of your opponent's Deck and return it to its original position." - the window IS your Standby Phase and
##       on_standby_tick already asks it there, so an Activate offered in any other phase is an activation the text does
##       not allow.
##  3292 Neo Space: the ATK gain and "do not have to activate their effects during the End Phase that shuffle them into
##       the Extra Deck" are both continuous.
const PASSIVE_FACEUP_IDS: Array[int] = [2619, 2645, 2697, 2698, 2726, 2753, 2784, 2807, 2846, 2880, 2930, 2949, 2956,
		3004, 3051, 3076, 3078, 3091, 3119, 3120,
		2597, 2604, 2788, 2838, 2845, 2948, 3292]
# Monster cards whose effect really can be activated in response to a summon (none yet: no custom monster has one).
const SUMMON_RESPONSE_MONSTER_IDS: Array = []


static func can_activate(duel, p: int, cid: int, loc: int, z: int, ctx := {}) -> bool:
	cid = CustomLegendary.copied_effect_cid(duel, p, cid, loc, z)
	# 2622 Obliterate!!! Blaze: "also you cannot activate other cards' effects for the rest of this turn". 2622 is
	# exempt because the effect it grants to the Exodia monster IS this card's effect and the printed restriction is on
	# OTHER cards. This sits above every family dispatch so it covers monsters, Spells, Traps, hand and GY effects alike;
	# the S/T-only flag locked_st_until_ep that the same resolve writes is still read by the two S/T gates, so nothing
	# that already relied on it changes.
	if cid != 2622 and CustomDuelOps.other_effects_locked(duel, p):
		return false
	# Called by the Grave and Crossout Designator lock a card NAME for a turn. One reader, called here so every custom
	# card is covered on both engines; the two port validators carry the same line for the base-set cards.
	if CustomDuelOps.staples().name_lock_refuses(duel, cid):
		return false
	# A monster whose effects are negated (Effect Veiler, Infinite Impermanence) cannot activate them. Same reader the
	# two port validators consult for the base-set cards, so one question is answered in one place.
	if loc == CustomDuelOps.LOC_FIELD_MONSTER and z >= 0 and z < 5 and CustomDuelOps.staples().effects_negated_at(duel, p, z):
		return false
	if CustomDuelOps.staples().handles(cid):
		return CustomDuelOps.staples().can_activate(duel, p, cid, loc, z, ctx)
	if (loc == CustomDuelOps.LOC_FIELD_ST or loc == CustomDuelOps.LOC_FIELD_SPELL) and z >= 5 and z <= 10 \
			and CustomDuelOps.is_face_up(duel, p, z):
		if cid in PASSIVE_FACEUP_IDS:
			return false
		# Array of Revealing Light: the Type is declared once, on activation.
		if cid == 2760 and CustomDuelOps.zflags(duel, p, z).has("declared_race"):
			return false
		# Fallen Paradise / of the Sacred Beasts: the face-up effect is "draw 2", once per turn, with a monster condition.
		if cid == 2576 or cid == 2577:
			var fp_ids: Array = CustomDuelOps.FALLEN_PARADISE_IDS if cid == 2576 else CustomDuelOps.SACRED_BEAST_IDS
			# 2577 also carries the send-3-then-Special-Summon effect, which has its own three slots and no Level
			# condition. Gating the whole card on the draw condition hid that effect entirely, so the card is offered
			# when either effect is legal.
			if cid == 2577 and CustomEffectsSpells.send3_available(duel, p, z):
				return true
			if not CustomDuelOps.can_opt(duel, p, cid, z):
				return false
			var fp_found := false
			for fz in 5:
				if CustomDuelOps.zone_idx(duel, p, fz) != 0 and CustomDuelOps.is_face_up(duel, p, fz) and CustomDuelOps.zone_id(duel, p, fz) in fp_ids:
					fp_found = true
			if not fp_found:
				return false
	if (CustomDuelOps.activation_locked(duel, p) or CustomDuelOps.response_locked(duel, p)) and not CustomDuelOps.is_divine_beast_cid(duel, cid):
		return false  # Soul Crossing: 1 activacion por turno (los Divine-Beast no cuentan)
	# Goblin of Greed (2986): neither player can activate an effect by discarding from the hand
	if cid in CustomDuelOps.DISCARD_COST_IDS and (CustomDuelOps.has_faceup_id(duel, 0, 2986) or CustomDuelOps.has_faceup_id(duel, 1, 2986)) \
			and not CustomDuelOps.is_skill_drain_active(duel):
		return false
	if CustomEffectsHorus.handles(cid):
		return CustomEffectsHorus.can_activate(duel, p, cid, loc, z, ctx)
	if CustomEffectsHeroRemoval.handles(cid):
		return CustomEffectsHeroRemoval.can_activate(duel, p, cid, loc, z, ctx)
	if CustomEffectsTraps.handles(cid):
		return CustomEffectsTraps.can_activate(duel, p, cid, loc, z, ctx)
	if CustomEffectsSpells.handles(cid):
		return CustomEffectsSpells.can_activate(duel, p, cid, loc, z, ctx)
	var m1: bool = CustomEffectsMonsters1.handles(cid)
	var m2: bool = (not m1) and CustomEffectsMonsters2.handles(cid)
	# Summon windows (events 5/6/7): a monster effect is only a legal response when the card is listed as a summon
	# responder. The monster can_activate tables ignore ctx.event (ignition effects check only location/LP/targets), so
	# without this gate every ignition monster on the field (Ra 2501, Obelisk 2500, ...) counted as a responder and
	# opened a pointless prompt in each Normal/Special Summon window.
	if (m1 or m2) and loc == CustomDuelOps.LOC_FIELD_MONSTER and str(ctx.get("event", "free")) in ["normal_summon", "summon"] and not (cid in SUMMON_RESPONSE_MONSTER_IDS):
		return false
	if m1:
		return CustomEffectsMonsters1.can_activate(duel, p, cid, loc, z, ctx)
	if m2:
		return CustomEffectsMonsters2.can_activate(duel, p, cid, loc, z, ctx)
	return false


## Gate A: does this machine resolve the link as its owner (so its ATK/DEF changes are replicated)? ctx["resolve_for_remote"] is a LOCAL
## decision by the calling effect code (this machine resolves a link whose owner is the remote player). ctx is only ever built by local
## call sites, never from a packet, and strip_local_ctx removes the key before the inner resolver sees it.
static func resolve_gate(duel, p: int, ctx: Dictionary) -> bool:
	return not CustomDuelOps.net_remote_owner(duel, p) or bool(ctx.get("resolve_for_remote", false))


static func strip_local_ctx(ctx: Dictionary) -> Dictionary:
	if not ctx.has("resolve_for_remote"):
		return ctx
	var out: Dictionary = ctx.duplicate()
	out.erase("resolve_for_remote")
	return out


static func resolve_chain_link(duel, p: int, cid: int, loc: int, z: int, ctx := {}) -> bool:
	cid = CustomLegendary.copied_effect_cid(duel, p, cid, loc, z)
	# Un eslabon lo resuelve solo la maquina de su dueno: los cambios de ATK/DEF que haga se replican (0xf0c2, op 5).
	var st_own = CustomDuelOps.state(duel)
	var own: bool = resolve_gate(duel, p, ctx)
	ctx = strip_local_ctx(ctx)
	if own:
		st_own["owner_resolve"] = int(st_own.get("owner_resolve", 0)) + 1
	var res: bool = _resolve_chain_link_inner(duel, p, cid, loc, z, ctx)
	if own:
		st_own["owner_resolve"] = maxi(0, int(st_own.get("owner_resolve", 0)) - 1)
	return res


static func _resolve_chain_link_inner(duel, p: int, cid: int, loc: int, z: int, ctx := {}) -> bool:
	p &= 1
	# Efecto que mira la mano del rival (en red): primero se pide su mano real, luego se resuelve.
	if cid in CustomDuelOps.HAND_REVEAL_IDS and not bool(ctx.get("_hand_synced", false)) and CustomDuelOps.net_remote_owner(duel, 1 - p):
		var ctx_h: Dictionary = ctx.duplicate()
		ctx_h["_hand_synced"] = true
		CustomDuelOps.net_sync_hand(duel, 1 - p, func() -> void: resolve_chain_link(duel, p, cid, loc, z, ctx_h))
		return true
	if z >= 0 and z <= 10:
		# loc/c, not only zone: the client's card_effect arm reads loc and c (duel_presentation.gd:895 ->
		# duel_basic_effects.gd:132), and its loc defaults to 11, the HAND. A custom activation presented with
		# "zone" alone was therefore looked for in the hand, not found, and drawn as the large panel at the
		# hardcoded (525,300) for 33 frames with the zone's own sprite still drawn underneath - the phantom
		# activation reported on 10 Dec and again on 13 Dec. Same expression the client uses for its own
		# sub-events (duel_presentation.gd:937): loc is the zone group, c the slot inside it.
		var _aloc: int = 0 if z < 5 else (5 if z < 10 else 10)
		CustomDuelOps._present(duel, "card_effect", {"p": p, "zone": z, "card": cid, "flags": 2, "loc": _aloc, "c": z - _aloc if _aloc < 10 else 0})
	var handled = false
	# Etiqueta de origen: destroy_zone la lee para las inmunidades a Magia/Trampa.
	var st_src = CustomDuelOps.state(duel)
	# Nueva resolucion: reinicia el disparo unico de Mirror Force Dragon (2616).
	st_src["resolution_seq"] = int(st_src.get("resolution_seq", 0)) + 1
	st_src["resolve_serial"] = int(st_src.get("resolve_serial", 0)) + 1
	# Quien resuelve: destroy_zone lo lee para las inmunidades "del rival".
	st_src["effect_source_p"] = p
	# QUE carta resuelve: lo lee ss_lock_refuses para las excepciones "excepto por el efecto de esta carta"
	# (3406 Disciplo de Ra). Se pone y se borra junto al par de arriba, nunca por separado.
	st_src["effect_source_id"] = cid
	# Eslabon de la cadena que se esta resolviendo (indice, -1 si la resolucion no viene de la cadena).
	# Nada lo consume todavia: lo usara la negacion de tirada de los Archfiend para anular este eslabon.
	st_src["resolving_entry"] = CustomDuelOps.resolving_chain_entry(duel)
	# Eslabon que este efecto toma como objetivo (lo usa la negacion de los Archfiend): ctx lo trae ya resuelto
	# a indice o a direccion de entrada; -1 cuando el efecto no apunta a un eslabon.
	st_src["resolving_target_entry"] = int(ctx.get("target_entry", ctx.get("target_link", -1)))
	# Carta que resuelve este eslabon (jugador, id y sitio). La necesita la negacion de los Archfiend para
	# destruir la carta del rival cuando el motor no le da la entrada de la cadena.
	st_src["resolving_card"] = {"p": p, "cid": cid, "loc": loc, "z": z}
	# Resoluciones en la Damage Step (p.ej. Bark of Dark Ruler 2737): Brain Controller (2523)
	# no se dispara por los LP pagados en ellas.
	var ds_ev: bool = str(ctx.get("event", "")) in ["damage_step", "damage_calc"]
	var prev_ds: bool = bool(st_src.get("in_damage_step", false))
	if ds_ev:
		st_src["in_damage_step"] = true
	if CustomDuelOps.staples().handles(cid):
		# The three Spells are real Spell activations, so the spell-immunity paths read them like any other Spell.
		st_src["effect_source"] = "spell" if CustomDuelOps.staples().is_spell_card(cid) else ""
		handled = CustomDuelOps.staples().resolve(duel, p, cid, loc, z, ctx)
		st_src["effect_source"] = ""
	if CustomEffectsHeroRemoval.handles(cid):
		if cid == 3675:
			st_src["effect_source"] = "trap"
			st_src["effect_targeted"] = false
			st_src["effect_src_trap"] = [p, z, cid]
		CustomEffectsHeroRemoval.resolve(duel, p, cid, loc, z, ctx)
		st_src["effect_source"] = ""
		st_src["effect_src_trap"] = []
		handled = true
	if CustomEffectsTraps.handles(cid):
		st_src["effect_source"] = "trap"
		st_src["effect_targeted"] = false
		st_src["effect_src_trap"] = [p, z, cid]
		handled = CustomEffectsTraps.resolve(duel, p, cid, loc, z, ctx)
		st_src["effect_source"] = ""
		st_src["effect_src_trap"] = []
	elif CustomEffectsSpells.handles(cid):
		st_src["effect_source"] = "spell"
		st_src["effect_targeted"] = false
		# Timidity (2834): su resolucion solo deja la marca que consulta destroy_zone.
		if cid == 2834:
			CustomDuelOps.set_timidity(duel)
		handled = CustomEffectsSpells.resolve(duel, p, cid, loc, z, ctx)
		st_src["effect_source"] = ""
		if handled:
			CustomEffectsMonsters2.on_spell_resolved(duel, p)
	elif CustomEffectsMonsters1.handles(cid):
		CustomEffectsMonsters1.resolve(duel, p, cid, loc, z, ctx)
		handled = true
	elif CustomEffectsMonsters2.handles(cid):
		CustomEffectsMonsters2.resolve(duel, p, cid, loc, z, ctx)
		handled = true
	elif CustomEffectsHorus.handles(cid):
		handled = CustomEffectsHorus.resolve(duel, p, cid, loc, z, ctx)
	# Heart of the Blue-Eyes (3408): its GY trigger needs a Duel in which "Millennium Ankh" (2608) was activated.
	if cid == 2608 and handled:
		CustomDuelOps.set_pflag_net(duel, p, "ankh_activated_duel", true)
	if handled:
		on_continuous_enforce(duel)
		check_and_apply_win(duel)
		CustomDuelOps.sync_visuals(duel)
	if ds_ev:
		st_src["in_damage_step"] = prev_ds
	st_src["effect_source_p"] = -1
	st_src["effect_source_id"] = -1
	return handled


## Lo llaman los motores al anadir un eslabon a la cadena (Core: f53b960 lista 1; Joey: f5ba310
## lista 0). Winged Kuriboh LV9 (2684): con 2+ eslabones, el jugador que responde puede
## Invocarla de Modo Especial desde la mano (Eslabon de Cadena 3 o mayor).
static func on_chain_link_added(duel) -> void:
	# THE CHAIN-LINK POST FIRES HERE, at the one call site both engines already use for "a link was added"
	# (Core f53b960, Joey f5ba310). It used to be polled from the per-frame phase tick, and the first run of its own
	# witness proved that wrong: a link that is added and resolved inside one call - which is what the harness's
	# activate op does - never survives into a frame, so the poll saw depth 0 and the post reported nothing. The event
	# is not a state to poll; it is this call.
	CustomDuelOps.chain_notify_new_link(duel)
	if CustomDuelOps.chain_depth(duel) < 1:
		return
	var last_p := CustomDuelOps.chain_last_player(duel)
	if last_p < 0:
		return
	_core_link_trace(duel, last_p)
	CustomEffectsMonsters1.on_millennium_chain(duel, last_p)
	if CustomDuelOps.chain_depth(duel) < 2:
		return
	var rp := 1 - last_p
	if CustomDuelOps.find_zone_of_id(duel, rp, 2684, true) >= 0:
		return
	if CustomDuelOps.free_monster_zone(duel, rp) < 0:
		return
	if CustomDuelOps.find_pile_index_by_id(duel, rp, CustomDuelOps.LOC_HAND, 2684) < 0:
		return
	CustomDuelOps.optional_effect(duel, rp, 2684, func():
		var hi := CustomDuelOps.find_pile_index_by_id(duel, rp, CustomDuelOps.LOC_HAND, 2684)
		if hi >= 0 and CustomDuelOps.free_monster_zone(duel, rp) >= 0:
			CustomDuelOps.special_summon_from_pile(duel, rp, CustomDuelOps.LOC_HAND, hi, rp))


## The four Toon monsters whose printed text is "This card cannot be summoned unless Toon World is on the field"
## (726 Manga Ryu-Ran, 727 Toon Mermaid, 728 Toon Summoned Skull, 766 Blue-Eyes Toon Dragon). This is a CONDITIONAL
## restriction, not an exclusive-Summon one: the answer depends on the board at the moment of the summon, which is why
## it is asked here, per summon, and not recorded on the card.
const TOON_WORLD_SUMMON_IDS: Array[int] = [726, 727, 728, 766]


## Native cards that cannot use either normal hand action. This rule is independent of effect ownership.
static func native_normal_summon_refused(cid: int) -> bool:
	# Red-Eyes Black Metal Dragon can only be Special Summoned from the Deck via Metalmorph.
	return cid == 741


static func can_normal_summon(duel, p: int, cid: int, is_set := false) -> bool:
	if native_normal_summon_refused(cid):
		return false
	# Custom Ritual monsters (and custom Fusion monsters) can only be Special Summoned: the Joey native hand menu
	# offered Normal Summon / Set for them because only the Core engine rejects non-effect kinds natively.
	if cid in ExtraCardEffects.EXTRA_RITUAL_MONSTERS or ExtraCardEffects.EXTRA_FUSION_RECIPES.has(cid):
		return false
	# Toon World condition (measured 2026-12-12: 727 Toon Mermaid Normal Summoned with no Toon World on the field and
	# landed). "On the field" is has_toon_world(duel, p): a FACE-UP Toon World (954) on the summoning player's own
	# side. Face-down does not count - has_faceup_id is the same predicate the existing Toon Special Summon arm reads
	# (custom_effects_monsters_1.gd:289), so both arms answer the condition the same way.
	if cid in TOON_WORLD_SUMMON_IDS and not CustomDuelOps.has_toon_world(duel, p):
		return false
	# The fan gods (3990/3991/3992) are in neither effect module - their clauses live in extra_card_effects.gd - so
	# both handles() gates below answer for neither and the modules' own summon rules never run for them. Their
	# printed "cannot be Normal Set" is asked here, before those gates. Deliberately not a widening of
	# EGYPTIAN_GOD_IDS: that list drives ten other god behaviours and these rows are not the official ones.
	if cid in CustomDuelOps.FAN_GOD_IDS and is_set:
		return false
	if CustomEffectsMonsters1.handles(cid):
		return CustomEffectsMonsters1.can_normal_summon(duel, p, cid, is_set)
	if CustomEffectsMonsters2.handles(cid):
		return CustomEffectsMonsters2.can_normal_summon(duel, p, cid, is_set)
	return true


## Elemental HERO Necroshade (3175): index of an unused Necroshade in the player's GY, or -1.
static func _necroshade_gy(duel, p: int) -> int:
	var used: Dictionary = CustomDuelOps.state(duel).get_or_add("necroshade_used", {})
	for i in CustomDuelOps.pile_count(duel, p & 1, CustomDuelOps.LOC_GRAVE):
		var gidx: int = CustomDuelOps.pile_idx(duel, p & 1, CustomDuelOps.LOC_GRAVE, i)
		if CustomDuelOps.raw_id(duel, gidx) == 3175 and not used.has(gidx):
			return gidx
	return -1


## True if a Level 5+ Elemental HERO in hand (card index `idx`) can be Normal Summoned without Tributes
## thanks to Necroshade in the GY (Core summon menu and summon flow).
static func necroshade_free(duel, p: int, idx: int) -> bool:
	if CustomDuelOps.is_skill_drain_active(duel):
		return false
	if not CustomDuelOps.is_monster(duel, idx) or CustomDuelOps.is_extra_deck_monster(duel, idx):
		return false
	if not CustomDuelOps.raw_id(duel, idx) in CustomDuelOps.ELEMENTAL_HERO_IDS or CustomDuelOps.monster_level(duel, idx) < 5:
		return false
	return _necroshade_gy(duel, p) >= 0


static func necroshade_consume(duel, p: int) -> void:
	var gidx: int = _necroshade_gy(duel, p)
	if gidx >= 0:
		CustomDuelOps.state(duel).get_or_add("necroshade_used", {})[gidx] = true


## Egyptian God Slime (2554, c42166000): "can be treated as 1 or 3 Tributes". For the cards that need 3 Tributes
## (normal_tribute_requirement == 3) one face-up God Slime on the controller's field is enough.
static func is_god_slime_zone(duel, p: int, z: int) -> bool:
	return z >= 0 and z < 5 and CustomDuelOps.zone_idx(duel, p & 1, z) != 0 and CustomDuelOps.is_face_up(duel, p & 1, z) and CustomDuelOps.zone_id(duel, p & 1, z) == 2554 and not CustomDuelOps.is_skill_drain_active(duel)


static func has_god_slime(duel, p: int) -> bool:
	for z in 5:
		if is_god_slime_zone(duel, p, z):
			return true
	return false


## Tribute count the card's own Normal Summon rule asks for, or -1 when its rule is not a count of the
## player's monsters. Used to tell "this card is short of Tributes" apart from "this card can never be
## Normal Summoned", so the refusal can name the right reason.
static func normal_summon_tribute_count(cid: int) -> int:
	if CustomEffectsMonsters1.handles(cid):
		return CustomEffectsMonsters1.normal_summon_tribute_count(cid)
	return -1


static func normal_tribute_requirement(cid: int) -> int:
	# Same reason as can_normal_summon above: the fan gods are not in monsters_1, so the handles() gate would answer
	# -1 and every summon path would fall back to the Level. Their "Requires 3 Tributes" is the module's own answer.
	if cid in CustomDuelOps.FAN_GOD_IDS:
		return CustomEffectsMonsters1.normal_tribute_requirement(cid)
	if CustomEffectsMonsters1.handles(cid):
		return CustomEffectsMonsters1.normal_tribute_requirement(cid)
	return -1


## Evil HERO Malicious Edge (3654, c58554959): "If your opponent controls a monster, you can Tribute Summon this card
## face-up with 1 Tribute." That count is a fact about the board, not about the card, so it cannot sit in the card
## table beside the Gods' 3 and Exodia's 5. Every engine path that decides what a Normal Summon costs asks this one
## question: the card-specific rule is behind the card check, and every other card gets the unchanged answer.
static func normal_tribute_requirement_state(duel, p: int, cid: int) -> int:
	if cid == 3654 and CustomDuelOps.count_monsters(duel, 1 - (p & 1)) > 0:
		return 1
	return normal_tribute_requirement(cid)

## Cards whose own printed Tribute-Summon rule lets the controller Tribute monsters from either side of the
## field. This list is the only thing that stops an ordinary Tribute Summon from reaching across: the menu's
## hand mask (duel_port_n.gd f57a490) and the Tribute selection mask (duel_port_l.gd _l_tribute_mask) both
## ask it, and a card that is not listed keeps the summoning player's own monsters.
const TRIBUTE_ANY_SIDE_IDS: Array[int] = [
	2503, # The Winged Dragon of Ra - Sphere Mode: "Requires 3 Tributes from either side of the field"
]

static func tribute_any_side(_duel, p: int, cid: int) -> bool:
	return cid in TRIBUTE_ANY_SIDE_IDS


## Double Summon (3144): "1 additional Normal Summon/Set this turn". The engine has one flag per player for "already
## Normal Summoned/Set this turn" and no count, so the extra summon is a GRANT the turn owns - see
## CustomDuelOps.grant_normal_summon and normal_summon_slot_open, which is the one place that answers "may this
## player summon now" for both engines. This function used to clear the engine's flag as the hand menu was built,
## which spent the extra summon whether or not the player used it; the grant is spent at the summon instead.
## Kept as the named entry point the Spell's resolve calls, so the card never touches the mechanism itself.
static func double_summon_grant(duel, p: int) -> void:
	CustomDuelOps.grant_normal_summon(duel, p & 1, 1)


## True si el jugador `p` no puede Invocar de Modo Normal ni Colocar monstruos ahora mismo: la propia
## Lava Golem (solo el turno que se la Invoca de Modo Especial), Millennium Ankh y Non Aggression Area
## (ver custom-cards-unsupported.md). Los menus de mano de los dos motores lo consultan para ocultar la
## opcion.
static func normal_locked(duel, p: int) -> bool:
	var pf: Dictionary = CustomDuelOps.pflags(duel, p & 1)
	var t: int = CustomDuelOps.turn_number(duel)
	return int(pf.get("cannot_summon_until_turn", -1)) == t or int(pf.get("cannot_normal_summon_turn", -1)) == t


## Millennium Ankh / Non Aggression Area tambien impiden Invocar de Modo Especial desde la mano.
static func special_locked(duel, p: int) -> bool:
	return int(CustomDuelOps.pflags(duel, p & 1).get("cannot_summon_until_turn", -1)) == CustomDuelOps.turn_number(duel) \
			or CustomDuelOps.colosseum_blocks(duel, p) or CustomEffectsHorus.ss_locked(duel, p)


static func can_special_summon(duel, p: int, cid: int, loc: int, slot: int) -> bool:
	if special_locked(duel, p):
		return false
	# PER-CARD SUMMON LOCKS ARE ASKED HERE, NOT ONLY IN THE PRIMITIVE (2026-12-25). special_summon_from_pile asks
	# ss_lock_refuses, but it asks it after the caller has already paid: for a Contact Fusion the materials are spun
	# into the Deck and the Deck shuffled first, so the player lost three monsters for a monster that could not arrive
	# (Unchained Soul of Sharvara 4003 against Nebula Neos 3268, measured on hero_3268_cost_break.json). The Extra Deck
	# menu asks this gate per pile card (duel_port_f.gd:118), so the monster this activation would produce is known
	# here: the card is simply never offered. _cf_finish keeps the same check as the backstop for the routes that do
	# not come through this gate.
	if CustomDuelOps.ss_lock_refuses(duel, p & 1, cid):
		return false
	# The Seal of Orichalcos (3915): "You cannot Special Summon monsters from your Extra Deck." The Extra Deck is the
	# fusion pile (LOC_FUSION) in this engine, which is the pile every Extra Deck summon comes from.
	if loc == CustomDuelOps.LOC_FUSION and CustomDuelOps.has_faceup_id(duel, p & 1, CustomDuelOps.ORICHALCOS_ID):
		return false
	# PARTIAL Extra Deck locks (Joker's Straight 4018, Masked HERO Furnace 3256): the tree's own predicate, asked here
	# per Extra Deck card so the monster is never OFFERED rather than offered and then refused. It also carries the
	# 3915 Seal lock refused just above; asking both is deliberate, cheap, and keeps one predicate per question.
	if loc == CustomDuelOps.LOC_FUSION and CustomDuelOps.extra_deck_lock_refuses(duel, p & 1, cid):
		return false
	if CustomEffectsMonsters1.handles(cid):
		return CustomEffectsMonsters1.can_special_summon(duel, p, cid, loc, slot)
	if CustomEffectsMonsters2.handles(cid):
		return CustomEffectsMonsters2.can_special_summon(duel, p, cid, loc, slot)
	return false


static func special_summon(duel, p: int, cid: int, loc: int, slot: int) -> int:
	var st_ss = CustomDuelOps.state(duel)
	st_ss["resolve_serial"] = int(st_ss.get("resolve_serial", 0)) + 1
	var z = -1
	# Core full field: if the cost Tributes and the summon has to wait for the engine to clear the zone (see
	# CustomDuelOps.special_summon_from_pile), this runs the post-summon bookkeeping when it finally lands.
	# It does NOT dispatch the summon trigger: the pile route does that itself now, at the point the card lands,
	# so keeping it here fired the trigger twice on the full-field path (the branch that used to be the only one
	# that worked, and the one most likely to end up armed twice).
	duel.set_meta("ss_defer_hook", func(dz: int) -> void:
		on_continuous_enforce(duel)
		check_and_apply_win(duel)
		CustomDuelOps.sync_visuals(duel))
	if CustomEffectsMonsters1.handles(cid):
		z = CustomEffectsMonsters1.special_summon(duel, p, cid, loc, slot)
	elif CustomEffectsMonsters2.handles(cid):
		z = CustomEffectsMonsters2.special_summon(duel, p, cid, loc, slot)
	duel.remove_meta("ss_defer_hook")
	if z >= 0:
		on_continuous_enforce(duel)
		check_and_apply_win(duel)
		CustomDuelOps.sync_visuals(duel)
	return z


## Flip monsters whose effect only moves cards (move_pile_card, special_summon, change_control...), which replicate.
## Not listed: 2814 (stat mod, runs on both), 2898 (counters, local), 2882 (token flag is local; needs its own port).
# Summon-triggered effects (normal/tribute/special) whose effect only moves cards through replicated ops (0xf0c2):
# same treatment as the flips above, so the other machine neither prompts nor moves the card a second time.
const NET_OWNER_ONLY_SUMMONS: Array[int] = [2702, 2855, 2675, 2693, 2699, 2732, 2738, 3088, 3159, 3174, 2523, 2532, 3179, 3180]
const NET_OWNER_ONLY_FLIPS: Array[int] = [2818, 2819, 2820, 2833, 2900, 2923, 2967, 3059, 3065, 3069, 2805, 2728, 2754, 2800, 2882, 3098, 2675, 2732, 2738, 3088, 3128]


## Is this card a Flip Effect monster? Asked of the card DB through the scene root, with every guard the
## other node-lookup call sites in game/duel use (custom_duel_ops.gd:1426-1429): no autoload name in this
## directory, no crash when the DB is absent, and a false answer rather than an error.
static func _card_is_flip_monster(cid: int) -> bool:
	if Engine.get_main_loop() == null:
		return false
	var root = Engine.get_main_loop().get("root") as Node
	var db = root.get_node_or_null("CardDB") if root != null else null
	if db == null or not db.has_method("by_id") or not db.has_method("is_flip_monster"):
		return false
	var row: Dictionary = db.by_id(cid)
	if row.is_empty():
		return false
	return bool(db.call("is_flip_monster", row))


## SETUP vs ACT summon-hook counter (2026-12-28). HARNESS INSTRUMENTATION, INERT IN A REAL DUEL.
## Placing a monster at setup performs a summon and the engine's own summon path calls this function, so the
## trigger fires before a fixture's first step - a green produced by that firing was produced by an event the
## cell never intended. The harness turns soc_enabled on once and resets the two counters per cell; with the flag
## FALSE the entire cost of this counter is one boolean test per landing - no allocation, no string work, and no
## branch on the summon itself. Printed by the harness on its per-cell line as soc_setup=/soc_act=.
static var soc_enabled := false
static var soc_in_act := false
static var soc_setup := 0
static var soc_act := 0

static func on_summon_or_flip(duel, p: int, z: int, cid: int, kind: String, hand_synced := false) -> void:
	if soc_enabled:
		if soc_in_act: soc_act += 1
		else: soc_setup += 1
	# BASE-PACK TRAP WINDOW (2026-12-09): the engine asks the custom layer for a trap only when the card has no
	# engine effect row (duel_port_h.gd f551a40, `row < 0`), so a base-pack trap that responds to a summon never
	# reaches CustomEffectsTraps from the engine's own window. Opened here, at the one choke point every landing
	# goes through, and restricted to the explicit id list so no extra-pool trap is offered twice.
	if kind in ["normal", "special", "tribute"] and z >= 0 and z < 5:
		CustomEffectsTraps.open_base_summon_window(duel, p & 1, z)
	if cid in CustomDuelOps.HAND_REVEAL_IDS and not hand_synced and CustomDuelOps.net_remote_owner(duel, 1 - p):
		CustomDuelOps.net_sync_hand(duel, 1 - p, func() -> void: on_summon_or_flip(duel, p, z, cid, kind, true))
		return
	# One dispatch per landing. The pile route (CustomDuelOps.special_summon_from_pile) dispatches the summon
	# trigger itself; this drops a second call for the same card in the same zone, which is what a call site that
	# still dispatches by hand would otherwise do. A double fire is silent and worse than a dead trigger.
	if str(CustomDuelOps.state(duel).get("sof_done", "")) == CustomDuelOps.sof_key(p, z, cid, kind):
		return
	# Claim this landing for the CURRENT summon event. Any other call site that dispatches the same
	# (player, zone, card, kind) inside the same event is dropped by the guard above; the event boundary is
	# the clear at the top of duel_port_n.f57c440 and the pile route's own clear, so a genuine second summon
	# (bounce to hand, summon again) is a new event and still fires.
	CustomDuelOps.state(duel)["sof_done"] = CustomDuelOps.sof_key(p, z, cid, kind)
	# Los disparados por Invocacion/Volteo tambien son efectos que resuelven: marcan el origen
	# para que Mirror Force Dragon (2616) vea los objetivos elegidos por el rival.
	var st_sof = CustomDuelOps.state(duel)
	var prev_src: int = int(st_sof.get("effect_source_p", -1))
	st_sof["effect_source_p"] = p & 1
	# El disparado por Invocacion es un efecto de ESTA carta: ss_lock_refuses lo necesita para que 3406 pueda
	# invocar con su propio efecto bajo su propia restriccion, y se restaura al salir como el jugador.
	var prev_src_id: int = int(st_sof.get("effect_source_id", -1))
	st_sof["effect_source_id"] = cid
	st_sof["resolution_seq"] = int(st_sof.get("resolution_seq", 0)) + 1
	var norm_kind: String = "flip_summon" if kind == "flip" else kind
	if norm_kind == "tribute" and z >= 0 and z < 5:
		CustomDuelOps.set_zflag_net(duel, p & 1, z, "tribute_summoned", true)
	if norm_kind == "special" and z >= 0 and z < 5:
		# Records that this zone's monster arrived by Special Summon. Nothing in the engine recorded the fact before,
		# and The Seal of Orichalcos (3915) destroys the Special Summoned monsters its controller has when it is
		# activated. The zone's own idx is stored with it, so a flag left behind by an earlier card in the same zone
		# cannot be read as this card's.
		CustomDuelOps.set_zflag_net(duel, p & 1, z, "ss_idx", CustomDuelOps.zone_idx(duel, p & 1, z))
		# Dark City at Midnight (3798), clause 1: "Each time you Special Summon a Level 8 or higher "Destiny HERO"
		# monster(s): Warrior monsters you control gain 300 ATK." Fired here, at the one landing choke point every
		# Special Summon route goes through, and below the sof claim above, so one landing boosts exactly once even
		# when a second call site dispatches the same summon.
		CustomEffectsSpells.dark_city_boost(duel, p & 1, z, cid)
		# Mature Chronicle (3953): "Each time a monster(s) is Special Summoned that is a Yubel monster or mentions
		# Yubel, place 1 Chronicle Counter on this card." Same choke point, below the sof claim, so one landing is
		# one counter even when a second call site dispatches the same summon.
		CustomEffectsSpells.mature_chronicle_counter(duel, p & 1, z, cid)
	# Fiend Skull Dragon (2757): Flip Effect monsters have their effects negated while it is face-up.
	# "Is a Flip Effect monster" is the card DB's own flag, read through the scene root rather than a direct
	# autoload reference: game/duel may not name CardDB (tools/tests/test_ygojson_and_extra_effects.py:317-321,
	# the rule that reverted 47c1e39c at 7c8405ee), and custom_duel_ops.gd:1426-1429 reaches it the same way.
	# The hand list this replaced (FLIP_EFFECT_IDS, 22 ids) could not cover a flip card that is not in
	# extra_cards.json, and 1521 Tornado Bird is base-pack, so its flip effect resolved under 2757 until now.
	var fsd_neg: bool = norm_kind in ["flip_summon", "flipped"] \
			and (CustomDuelOps.has_faceup_id(duel, 0, 2757) or CustomDuelOps.has_faceup_id(duel, 1, 2757)) \
			and _card_is_flip_monster(cid)
	if fsd_neg:
		duel.set_meta("negate_effects_now", true)
	# Flip effects that only move cards (0xf0c2) run on the owner's machine; the other machine receives the moves.
	# Without this both machines move the cards and the prompts go to the wrong screen.
	var flip_remote_skip: bool = (norm_kind in ["flip_summon", "flipped"] and cid in NET_OWNER_ONLY_FLIPS and CustomDuelOps.net_remote_owner(duel, p)) \
			or (norm_kind in ["normal", "tribute", "special"] and cid in NET_OWNER_ONLY_SUMMONS and CustomDuelOps.net_remote_owner(duel, p))
	# Rigras Leever (1256) has NO custom handler, on purpose. Printed text: "FLIP: Each player discards 1 card."
	# The engine's own effect already resolves BOTH halves: f578da0 raises the type-8 hand window ("Discard from
	# your hand", msg 0xeb) so p0 discards a card p0 chooses, and CPU-picks the other player's card. Measured on
	# 71dd4b4b with tests/duel_harness/oc_1256_flipsummon.json: with this handler gone the native row alone leaves
	# exactly one card in each player's GY. The handler that used to sit here added a SECOND, random discard from
	# the controller's hand on the flip_summon and flipped paths, so a flip summoned 1256 cost its controller two
	# cards and its opponent one. Do not re-add one: any custom discard here is a third card.
	# The comment it replaces was written from the Spanish/Arabic table wording ("cada jugador elige 1 carta de
	# la mano del otro"), which is not the English print; a comment written from a mistranslation is how a
	# duplicate implementation gets justified in the first place.
	# NOT fixed here: in hot seat p1's own discard is still CPU-picked by the engine (f578da0 only prompts when
	# p == 0). The custom layer never fixed that either, it discarded from the controller's hand instead.
	# Fusion summon signal: a flag BESIDE kind, never instead of it. 2560 Infernal Rage gates on kind == "special"
	# and a native fusion raises the hook with exactly that kind, so changing the kind here would silence a card
	# that works today. Cards that print "When/If this card is Fusion Summoned" are dispatched from this flag.
	# KNOWN-WRONG READ, RECORDED 2026-12-09 (engine is right, this reader is not; no cell can go red for it yet).
	# is_fusion_summon answers "was this a Fusion Summon" from zone bit 14. Bit 14 is NOT a summon-type record: it is
	# the engine's "this monster was properly summoned" record, read by duel_port_e.gd f56b9e0 to decide revive
	# legality (bit set -> the card may come back from the GY, clear -> it may not). Its only two writers are op 0x92
	# (duel_port_d.gd f54afa0, generic flags, b&1) and custom_duel_ops.gd:3214-3219, which stamps it for ANY card
	# summoned from the Fusion pile - including the ten non-fusion routes through special_summon_from_pile (2600
	# Magical Scientist, 2607 Metamorphosis, 2608 Millennium Ankh, 2548 Dimension Fusion Destruction, 2560 Infernal
	# Rage, 2790 Lava Golem, 2655 The Eye of Timaeus, 2656 The Fang of Critias, 3290 Miracle Contact, 3295 Neos
	# Fusion) and 3687's printed tribute Special Summon, measured (log pin8_3687b_w2.log: "stamp loc=FUSION p=0 z=1
	# cid=3687 before=0x7eb"). The write is deliberate: taking it away would break revive legality for all of them.
	#
	# NO REACTOR IS REACHABLE TODAY, so nothing is broken right now: 3250, 3267 and 3266 print "Must be Fusion
	# Summoned and cannot be Special Summoned by other ways" and the engine refuses every non-fusion route
	# (measured: can_special_summon=false, pin8_3250_red.log); 3233 has no such line but no route in the tree
	# summons it without materials, and its trigger needs a material count that a non-fusion summon clears to 0.
	#
	# THIS BECOMES URGENT THE DAY a card that reacts to a Fusion Summon WITHOUT a "must be Fusion Summoned" line is
	# added AND a non-fusion route above can reach it: that card will fire its Fusion-Summon clause for a Special
	# Summon. The fix is a real marker written on BOTH fusion routes (the native Polymerization path and
	# _note_fusion_materials) and read HERE instead of bit 14. Key the marker by card instance, or by zone AND clear
	# it on leave in the same change - fused_ids is zone-keyed and never erased, and a fusion leaving while another
	# monster arrives in the zone is already an open row; do not build that bug twice.
	# The two fixtures that would have shown it (a board that cannot occur) are uncommitted in a scratch worktree,
	# deliberately not in this tree.
	var fusion_summoned: bool = z >= 0 and z < 5 and CustomDuelOps.is_fusion_summon(duel, p & 1, z, cid)
	if fusion_summoned:
		CustomDuelOps.set_zflag_net(duel, p & 1, z, "fusion_summoned", true)
		# The materials of THIS fusion, recorded once for every route: _note_fusion_materials is called below for
		# every fusion_summoned, and it takes its record from CustomDuelOps.take_fusion_check, which the engine's own
		# Polymerization route fills. Measured 2026-12-11: that hook runs TWICE on the engine route and the second
		# call is the one that must not overwrite (see the guard in _note_fusion_materials). So state["fused_ids"] is
		# populated for a native Polymerization fusion too, and its readers (3215 Grandmerge's combined-Levels ATK,
		# 3183 Wake Up's per-material bonus) get real materials. This note used to say the native route records
		# nothing; stale, corrected 2026-12-11 on dd07cbe7. is_fusion_summon above is true for both
		# fusion routes (the engine sets zone bit 14; the custom path leaves a fusion check), and it is ALSO true
		# for at least one summon that is not a fusion: measured on the 3687 tribute Special Summon, zone bit 14 is
		# set with an empty fusion check, so this hook records an EMPTY list for a summon that fused nothing.
		# Readers count materials, so empty and absent read the same and no clause changes; the empty entry is not
		# a material record. That mis-marking is a defect of its own, filed separately, not fixed here.
		# No guard here any more. It existed to stop a second call from resetting the custom path's own write, but
		# the store it guarded was keyed by the card's row index, which every copy of a card shares: the guard then
		# refused the SECOND COPY's write, so a correctly Fusion Summoned copy read the first copy's materials
		# (measured 2026-12-10, 1800 where 3000 was correct). The store is keyed by the zone now and
		# clear_zone_state erases it when the card leaves, so the write is idempotent and always this copy's own.
		CustomEffectsMonsters1._note_fusion_materials(duel, p & 1, z, cid)
	if not flip_remote_skip:
		CustomEffectsMonsters1.on_summon_or_flip(duel, p, z, cid, norm_kind)
		CustomEffectsMonsters2.on_summon_or_flip(duel, p, z, cid, norm_kind)
		# A card ON THE FIELD that reacts to any landing (3992 زعيم السماء: the arriving monster loses 2000 ATK).
		# It is called here, beside the two module hooks, so there is still exactly one landing path.
		ExtraCardEffects.on_any_summon(duel, p & 1, z, cid, norm_kind)
		if fusion_summoned:
			CustomEffectsMonsters2.on_fusion_summon(duel, p, z, cid)
		CustomEffectsHorus.on_summon_or_flip(duel, p, z, cid, norm_kind)
		CustomEffectsHorus.on_opponent_summon(duel, p, z, cid, norm_kind)
	st_sof.erase("ss_src_loc")  # only valid for the hook of the summon that set it
	duel.set_meta("negate_effects_now", false)
	if not fsd_neg and norm_kind in ["flip_summon", "flipped"] and cid in [2713, 2716, 2739, 2751, 2765, 2788, 2819, 2823, 2832, 2850, 2982, 3107, 3120]:
		CustomDuelOps.note_activation(duel, p, cid)
		resolve_chain_link(duel, p, cid, CustomDuelOps.LOC_FIELD_MONSTER, z, {"event": norm_kind})
	# Stumbling (3119): cualquier monstruo que sea Invocado pasa a Posicion de Defensa boca arriba.
	if z >= 0 and z < 5 and norm_kind in ["normal", "special", "tribute", "flip_summon"] \
			and (CustomDuelOps.has_faceup_id(duel, 0, 3119) or CustomDuelOps.has_faceup_id(duel, 1, 3119)):
		CustomDuelOps.change_position(duel, p & 1, z, 1, 1)
	on_continuous_enforce(duel)
	check_and_apply_win(duel)
	if handles(cid):
		CustomDuelOps.sync_visuals(duel)
	st_sof["effect_source_p"] = prev_src
	st_sof["effect_source_id"] = prev_src_id


## Los efectos de fase (Standby, End Phase...) corren en las dos maquinas. Las preguntas del rival que salen de ahi no se
## envian como peticion 0xf0c4 (no hay quien las espere en la otra maquina): net_role devuelve "none" para el rival, como antes.
## The consumer surface for the chain-link post (CustomDuelOps.chain_notify_new_link). It fires once per chain link,
## with the activating player, the card and the link index, for native and custom cards alike. Canopic Protector
## (1490690) is the first card that needs it; until that card lands this is a seam that does nothing, which costs
## nothing and changes nothing.
static func on_chain_link(_duel, _p: int, _cid: int, _link: int) -> void:
	pass


static func on_phase_tick(duel, turn_p: int, ph: int) -> void:
	if duel == null:
		return
	var st_hook = CustomDuelOps.state(duel)
	st_hook["phase_hook"] = int(st_hook.get("phase_hook", 0)) + 1
	_on_phase_tick_inner(duel, turn_p, ph)
	st_hook["phase_hook"] = int(st_hook.get("phase_hook", 0)) - 1


static func _on_phase_tick_inner(duel, turn_p: int, ph: int) -> void:
	# The chain post is NOT polled here any more: see on_chain_link_added, which is called by both engines at the
	# moment a link is added. A poll cannot see a link that is added and resolved inside one call.
	CustomDuelOps.run_grave_wait(duel)
	CustomDuelOps.run_after_queue(duel)
	CustomDuelOps.run_core_battle_grave_callbacks(duel)
	CustomDuelOps.process_pending_gy_banish(duel)
	var st = CustomDuelOps.state(duel)
	var t = CustomDuelOps.turn_number(duel)
	var prev_t := int(st.get("last_turn_seen", -1))
	var prev_ph := int(st.get("last_phase_seen", -1))
	if prev_t != t or prev_ph != ph:
		st["last_turn_seen"] = t
		st["last_phase_seen"] = ph
		CustomDuelOps.reseed_custom_rand(duel, t, ph)
		if prev_t != t:
			st["summoned_this_turn"] = {0: [], 1: []}
			st["destroyed_this_turn"] = {0: [], 1: []}
			st["sent_gy_this_turn"] = {0: [], 1: []}
			CustomDuelOps.snapshot_graves(duel)
			st["sent_gy_field_this_turn"] = {0: [], 1: []}
			st["trib_log"] = []
			st["battled_this_turn"] = []
		# THE PHASE ARMS FIRE ON A PHASE TRANSITION, NOT ON A COUNTER DELTA. The turn counter and the phase
		# register are two separate words (custom_duel_ops.gd:392-397 vs :757-761) and five of the six counter
		# writes leave the phase untouched (duel_port_n.gd:152, duel_port_f.gd:864, custom_duel_ops.gd:3042/3044/
		# 7804). 2791 Pyro Clock of Destiny is the in-play route: custom_effects_traps.gd:1310-1311 reaches
		# advance_turn_counter_net, the bare increment, and the card is not phase-gated, so activating it in your
		# own Standby stepped the counter while 0xa133f2 still read SP. The old gate then re-ran the whole phase
		# arm on the SAME physical Standby: four families of on_standby_tick, so every payer hanging off it paid
		# twice. MEASURED on 2639 Silent Swordsman (+500 ATK per Standby pass, custom_effects_monsters_1.gd:3143):
		# SP pass, counter 1 -> 2 with SP held, SP pass again read 2500 before this change and 2000 after, where
		# one pass plus the setup pass is 2000 (zz_pc2791_gate.json). A REAL next turn still pays, because it
		# arrives as SP -> DP -> SP and both moves are phase transitions: same file, 2500 before and after.
		# The counter delta still updates last_turn_seen, still runs the per-turn resets above, and still runs
		# _run_delayed_tasks below: a task scheduled for turn N has to fire when the count passes N, which is
		# what Pyro Clock of Destiny is for.
		# LIMIT: this assumes every physical phase, including a new turn's Standby, arrives as a phase-register
		# transition. If a handover can reach SP without the register moving, that Standby stops paying here and
		# the defect is at the handover, not at this gate.
		if prev_ph != ph:
			if ph > CustomDuelOps.PHASE_BP:
				CustomEffectsMonsters2.apply_bp_end_positions(duel)
			# "At the end of your Battle Phase" (3910 Mischief of the Time Goddess): the transition OUT of the Battle Phase is
			# the only tick that can witness it - an End Phase hook cannot see a Battle Phase that the turn left before the End
			# Phase began, and this tree's engine never reaches the End Phase under the frame pump. prev_t == t keeps a phase
			# left over from the previous turn's End Phase from reading as a Battle Phase that ended on this turn.
			if prev_t == t and prev_ph == CustomDuelOps.PHASE_BP and ph > CustomDuelOps.PHASE_BP:
				CustomEffectsSpells.on_battle_phase_end(duel, turn_p)
			if ph == CustomDuelOps.PHASE_DP:
				_prepare_draw_phase(duel, turn_p, t)
			elif ph == CustomDuelOps.PHASE_SP:
				_reconcile_skipped_draw(duel, turn_p)
				CustomEffectsTraps.on_standby_tick(duel, turn_p)
				CustomEffectsSpells.on_standby_tick(duel, turn_p)
				CustomEffectsMonsters1.on_standby_tick(duel, turn_p)
				CustomEffectsMonsters2.on_standby_tick(duel, turn_p)
			elif ph == CustomDuelOps.PHASE_EP:
				CustomEffectsTraps.on_end_phase(duel, turn_p)
				CustomEffectsSpells.on_end_phase(duel, turn_p)
				CustomEffectsMonsters1.on_end_phase(duel, turn_p)
				CustomEffectsMonsters2.on_end_phase(duel, turn_p)
				_expire_temp_stats(st, t)
				_clear_turn_level_flags(st)
				_destroy_battled_monsters(duel, t)
		_run_delayed_tasks(duel, t, ph, turn_p)
	# Effect Veiler's timing is "during your opponent's Main Phase" and a quiet Main Phase opens no chain, so the
	# window is opened here - once per phase per player, and only when the card is in that player's hand.
	CustomDuelOps.staples().on_main_phase(duel, turn_p, ph)
	on_continuous_enforce(duel)
	check_and_apply_win(duel)


## After the Struggle (2716): every monster that battled this turn is destroyed at the End Phase.
static func _destroy_battled_monsters(duel, t: int) -> void:
	var st = CustomDuelOps.state(duel)
	var keys: Array = st.get("battled_this_turn", [])
	if keys.is_empty():
		return
	var armed := false
	for p in 2:
		var pf: Dictionary = CustomDuelOps.pflags(duel, p)
		if int(pf.get("destroy_battled_ep", -1)) == t:
			pf.erase("destroy_battled_ep")
			armed = true
	if not armed:
		return
	for key in keys:
		var parts: PackedStringArray = str(key).split(":")
		if parts.size() != 2:
			continue
		var bp: int = int(parts[0])
		var bz: int = int(parts[1])
		if bz < 0 or bz >= 5:
			continue
		if CustomDuelOps.zone_idx(duel, bp, bz) != 0:
			CustomDuelOps.destroy_zone(duel, bp, bz)


## Cyber Dragon Drei makes Cyber Dragons Level 5 only until the end of the turn.
static func _clear_turn_level_flags(st: Dictionary) -> void:
	var zf_all: Dictionary = st.get("zone_flags", {})
	for key in zf_all.keys():
		var zf: Dictionary = zf_all[key]
		if zf.has("set_level_5"):
			zf.erase("set_level_5")


static func on_continuous_enforce(duel) -> void:
	CustomDuelOps.refresh_field_terrain(duel)
	CustomDuelOps.sweep_empty_zone_state(duel)
	CustomDuelOps.process_pending_gy_banish(duel)
	CustomEffectsTraps.on_continuous_enforce(duel)
	CustomEffectsSpells.on_continuous_enforce(duel)
	CustomEffectsMonsters1.on_continuous_enforce(duel)
	CustomEffectsMonsters2.on_continuous_enforce(duel)


## A face-down Set Spell/Trap was destroyed (Dark Coffin 2792, Statue of the Wicked 2859): their effect triggers.
static func on_set_card_destroyed(duel, p: int, cid: int, z: int) -> void:
	# 3984 Abomination's Prison joins the same trigger (2026-12-19): its second clause is "If this Set card is
	# destroyed by card effect: You can Special Summon 1 'Unchained' monster from your Deck", and without this id the
	# arms added in custom_effects_spells.gd are UNREACHABLE.
	if cid == 2792 or cid == 2859 or cid == 3690 or cid == 3984: # 3690 Hero Medal and 3984 Abomination's Prison join the same Set-destroyed trigger
		CustomDuelOps.note_activation(duel, p, cid)
		resolve_chain_link(duel, p, cid, CustomDuelOps.LOC_FIELD_ST, z, {"event": "destroyed_set"})


static func on_attack_declare(duel, atk_p: int, atk_z: int, def_p: int, def_z: int) -> bool:
	CustomDuelOps.process_pending_gy_banish(duel)
	var cid = CustomDuelOps.zone_id(duel, atk_p, atk_z)
	var bn_a: Dictionary = CustomDuelOps.battle_side_flags(duel, atk_p, atk_z)
	var bn_d: Dictionary = CustomDuelOps.battle_side_flags(duel, def_p, def_z)
	CustomDuelOps.state(duel)["battle_now"] = {"ap": atk_p & 1, "az": atk_z, "dp": def_p & 1, "dz": def_z, "a_fiend": bn_a["fiend"], "a_baou": bn_a["baou"], "d_fiend": bn_d["fiend"], "d_baou": bn_d["baou"], "turn": CustomDuelOps.turn_number(duel)}
	# Marshmallon (2603): remember whether it was face-down when attacked (before the flip).
	if def_z >= 0 and def_z < 5 and CustomDuelOps.zone_id(duel, def_p & 1, def_z) == 2603:
		if not CustomDuelOps.is_face_up(duel, def_p & 1, def_z):
			CustomDuelOps.set_zflag_net(duel, def_p & 1, def_z, "was_fd_before_ds", true)
	if not can_attack(duel, atk_p, atk_z, cid):
		return false
	var pf_decl: Dictionary = CustomDuelOps.pflags(duel, atk_p & 1)
	var t_decl: int = CustomDuelOps.turn_number(duel)
	if int(pf_decl.get("max_attackers_turn", -1)) == t_decl and int(pf_decl.get("first_attacker_turn", -1)) != t_decl:
		pf_decl["first_attacker_turn"] = t_decl
		pf_decl["first_attacker_idx"] = CustomDuelOps.zone_idx(duel, atk_p & 1, atk_z)
	if not CustomEffectsMonsters1.on_attack_declare(duel, atk_p, atk_z, def_p, def_z):
		return false
	if not CustomEffectsMonsters2.on_attack_declare(duel, atk_p, atk_z, def_p, def_z):
		return false
	# Blaze Cannon (2517): el Ra que recibio sus efectos ese turno puede ofrendar los otros
	# monstruos que no declararon ataque para ganar su ATK original combinado hasta el final del turno.
	if atk_z >= 0 and atk_z < 5 and CustomDuelOps.zone_idx(duel, atk_p & 1, atk_z) != 0:
		var bzf: Dictionary = CustomDuelOps.zflags(duel, atk_p & 1, atk_z)
		if int(bzf.get("blaze_cannon_turn", -1)) == CustomDuelOps.turn_number(duel) \
				and int(bzf.get("blaze_cannon_gain_used", -1)) != CustomDuelOps.turn_number(duel):
			bzf["blaze_cannon_gain_used"] = CustomDuelOps.turn_number(duel)
			var battled_now: Array = CustomDuelOps.state(duel).get("battled_this_turn", [])
			var tribute_zs: Array = []
			var gain_total := 0
			for zz in 5:
				if zz == atk_z or CustomDuelOps.zone_idx(duel, atk_p & 1, zz) == 0:
					continue
				if ("%d:%d" % [atk_p & 1, zz]) in battled_now:
					continue
				tribute_zs.append(zz)
				gain_total += CustomDuelOps.base_atk(duel, CustomDuelOps.zone_idx(duel, atk_p & 1, zz))
			if tribute_zs.size() > 0 and gain_total > 0:
				var blaze_gain := func() -> void:
					for zz in tribute_zs:
						if CustomDuelOps.zone_idx(duel, atk_p & 1, zz) != 0:
							CustomDuelOps.tribute_zone(duel, atk_p & 1, zz)
					if CustomDuelOps.zone_idx(duel, atk_p & 1, atk_z) != 0:
						CustomDuelOps.add_stat_mod(duel, atk_p & 1, atk_z, gain_total, 0, false)
				CustomDuelOps.ask_optional(duel, atk_p & 1, CustomDuelOps.lang_text(
					"مدفع اللهب: هل تريد التضحية بباقي الوحوش التي لم تهجم لزيادة هجوم رع؟",
					"Blaze Cannon: ¿Sacrificar los otros monstruos que no atacaron para subir el ATK de Ra?",
					"Blaze Cannon: Tribute the other monsters that did not attack to boost Ra's ATK?"), blaze_gain)
	# Winged Kuriboh LV6 (2683): "When an opponent's monster declares an attack ... You can Tribute this card; destroy
	# that monster, and if you do, inflict damage equal to its original ATK." ASKED HERE because the priority window
	# (duel_port_l.gd:1022 f5697e0) enumerates the S/T zones and the turn player's hand ONLY and never walks monster
	# zones 0-4, so a face-up monster's optional effect has no route into it. The gate is the card's own can_activate
	# branch (custom_effects_monsters_1.gd:1035-1039) verbatim: face-up, atk_p == opp, atk_z naming a face-up attacker.
	# The Tribute is the COST, so the question is asked before anything moves, and the resolve below is the card's own
	# resolve (:1740-1745) - tribute the zone, destroy the named attacker, burn its PRINTED ATK.
	if atk_z >= 0 and atk_z < 5 and CustomDuelOps.is_face_up(duel, atk_p & 1, atk_z):
		for wk6_z in 5:
			if CustomDuelOps.zone_id(duel, def_p & 1, wk6_z) == 2683 \
					and CustomDuelOps.is_face_up(duel, def_p & 1, wk6_z) \
					and CustomDuelOps.can_hopt(duel, def_p & 1, 2683):
				var wk6_do := func() -> void:
					var wk6_tidx: int = CustomDuelOps.zone_idx(duel, atk_p & 1, atk_z)
					var wk6_atk: int = CustomDuelOps.base_atk(duel, wk6_tidx) if wk6_tidx != 0 else 0
					if wk6_tidx != 0 and CustomDuelOps.tribute_zone(duel, def_p & 1, wk6_z):
						if CustomDuelOps.destroy_zone(duel, atk_p & 1, atk_z):
							CustomDuelOps.damage(duel, atk_p & 1, wk6_atk, false)
				CustomDuelOps.ask_optional(duel, def_p & 1, CustomDuelOps.lang_text(
					"كرايبو المجنح LV6: هل تضحي به لتحطيم الوحش المهاجم وإلحاق ضرر بهجومه الأصلي؟",
					"Winged Kuriboh LV6: ¿Sacrificarlo para destruir el monstruo atacante y hacer daño igual a su ATK original?",
					"Winged Kuriboh LV6: Tribute it to destroy the attacking monster and burn its original ATK?"), wk6_do)
				break
	# King's Sarcophagus (3400): at the start of the Damage Step a "Horus" monster that battles an opponent's monster may
	# send that monster to the GY. Same window as Blaze Cannon above: the question is asked HERE, at attack declare, by
	# the ask_optional in CustomEffectsHorus.on_battle_start (custom_effects_horus.gd:415). The Damage Step opens no
	# prompt of its own: on_damage_calc (custom_card_effects.gd:981) and on_battle_damage (custom_card_effects.gd:1041)
	# contain no ask_optional, which is why the printed "start of the Damage Step" timing lands in this window.
	if atk_z >= 0 and atk_z < 5 and def_z >= 0 and def_z < 5:
		CustomEffectsHorus.on_battle_start(duel, atk_p, atk_z, def_p, def_z)
	# Dark Sanctuary (3610): when an opponent's monster declares an attack, toss a coin; on heads negate the attack and
	# inflict damage to that opponent equal to half the current ATK of the attacking monster.
	if atk_z >= 0 and atk_z < 5 and CustomDuelOps.zone_idx(duel, atk_p & 1, atk_z) != 0 and CustomDuelOps.sanct_active(duel, 1 - (atk_p & 1)):
		var ds_q: int = 1 - (atk_p & 1)
		var ds_ap: int = atk_p & 1
		var ds_half: int = CustomDuelOps.eff_atk(duel, atk_p & 1, atk_z) / 2
		# coin_toss_then, not coin_toss: Second Coin Toss (2726) may offer a re-roll, and the toss that counts is the one
		# the player's answer leaves behind, so the negation below happens inside the callback.
		CustomDuelOps.coin_toss_then(duel, ds_q, func(ds_coin: int) -> void:
			if ds_coin == 1:
				if CustomDuelOps.negate_attack(duel, ds_q, ds_ap, atk_z):
					CustomDuelOps.damage(duel, ds_ap, ds_half, false))
	# Also check opponent attack-trigger traps automatically if needed
	return true


static func on_damage_calc(duel, atk_p: int, atk_z: int, def_p: int, def_z: int, _is_direct := false) -> void:
	# Marca de Damage Step: Brain Controller (2523) no se dispara por LP pagados aqui dentro.
	var st_ds: Dictionary = CustomDuelOps.state(duel)
	var prev_ds: bool = bool(st_ds.get("in_damage_step", false))
	st_ds["in_damage_step"] = true
	# Dark Scorpion Combination (3006): esos monstruos hacen exactamente 400 de dano de batalla
	# cuando atacan directamente ese turno.
	var fbd = CustomDuelOps.zflags(duel, atk_p & 1, atk_z).get("fixed_battle_dmg_turn", [])
	if fbd is Array and fbd.size() == 2 and int(fbd[0]) == CustomDuelOps.turn_number(duel):
		CustomDuelOps.set_stat_val(duel, atk_p & 1, atk_z, int(fbd[1]), -1, true)
	# "During damage calculation only" ATK bonuses (not permanent stat changes): Skyscraper (2645), Buster Rancher (2879).
	if atk_z >= 0 and atk_z < 5 and def_z >= 0 and def_z < 5:
		var dc_atk_id: int = CustomDuelOps.zone_id(duel, atk_p & 1, atk_z)
		var dc_a: int = CustomDuelOps.eff_atk(duel, atk_p & 1, atk_z)
		var dc_d: int = CustomDuelOps.eff_atk(duel, def_p & 1, def_z)
		# Skyscraper: an Elemental HERO attacks a monster with higher ATK, the attacker gains 1000 ATK.
		# Skyscraper is the attacker's own Field Spell, and a Field Spell is a Spell: a monster unaffected by Spell
		# effects does not get the 1000. No E-HERO carries the flag today, so this guard has no red cell yet.
		if dc_atk_id in CustomDuelOps.ELEMENTAL_HERO_IDS and CustomDuelOps.has_faceup_id(duel, atk_p & 1, 2645) and dc_d > dc_a \
				and not CustomDuelOps.spell_stat_blocked(duel, atk_p & 1, atk_z, atk_p & 1):
			CustomDuelOps.add_battle_atk(duel, atk_p & 1, atk_z, 1000)
		# Buster Rancher: the equipped monster gains 2500 ATK if the monster it battles is in Attack Position with 2500+ ATK,
		# or in Defense Position with 2500+ DEF.
		for br_side in [[atk_p & 1, atk_z, def_p & 1, def_z], [def_p & 1, def_z, atk_p & 1, atk_z]]:
			# Buster Rancher is an Equip Spell whose +2500 lives here, not in the equip loop: the loop's guard never saw it.
			if CustomDuelOps.equipped_with(duel, br_side[0], br_side[1], 2879) \
					and not CustomDuelOps.equip_spell_blocked_id(duel, br_side[0], br_side[1], 2879):
				var br_atkpos: bool = CustomDuelOps.is_atk_pos(duel, br_side[2], br_side[3])
				var br_stat: int = CustomDuelOps.eff_atk(duel, br_side[2], br_side[3]) if br_atkpos else CustomDuelOps.eff_def(duel, br_side[2], br_side[3])
				if br_stat >= 2500:
					CustomDuelOps.add_battle_atk(duel, br_side[0], br_side[1], 2500)
	# Yubel (3230) and Yubel - Terror Incarnate (3231): "Before damage calculation, when this face-up Attack Position
	# card is attacked by an opponent's monster: Inflict damage to your opponent equal to that monster's ATK." The
	# defender is the Yubel, so the damage lands on the attacker's controller.
	if atk_z >= 0 and atk_z < 5 and def_z >= 0 and def_z < 5 \
			and CustomDuelOps.zone_idx(duel, atk_p & 1, atk_z) != 0 \
			and CustomDuelOps.zone_id(duel, def_p & 1, def_z) in [3230, 3231] \
			and CustomDuelOps.is_face_up(duel, def_p & 1, def_z) \
			and CustomDuelOps.is_atk_pos(duel, def_p & 1, def_z):
		CustomDuelOps.damage(duel, atk_p & 1, CustomDuelOps.eff_atk(duel, atk_p & 1, atk_z), false)
	CustomEffectsMonsters1.on_damage_calc(duel, atk_p, atk_z, def_p, def_z)
	CustomEffectsMonsters2.on_damage_calc(duel, atk_p, atk_z, def_p, def_z)
	CustomEffectsHeroRemoval.on_damage_calc(duel, atk_p, atk_z, def_p, def_z)
	# Kishido Spirit (2949): a monster you control is not destroyed in battle against a monster with the
	# same ATK. Both stats are only in scope here, so the protection is decided now.
	if atk_z >= 0 and atk_z < 5 and def_z >= 0 and def_z < 5 \
			and (CustomDuelOps.has_faceup_id(duel, 0, 2949) or CustomDuelOps.has_faceup_id(duel, 1, 2949)):
		if CustomDuelOps.eff_atk(duel, atk_p & 1, atk_z) == CustomDuelOps.eff_atk(duel, def_p & 1, def_z):
			# A turn number (not `true`): the End Phase cleanup erases non-bool values. `true` stayed on the monster for good.
			# The stamp goes through stamp_indest_battle() so the "is it already protected?" question is asked with the same
			# rule every other reader uses: a marker from an earlier turn is not protection, so it gets stamped again.
			# bool(value) here read that stale marker as "already protected", skipped the stamp, and left the monster
			# unprotected for this battle.
			if CustomDuelOps.has_faceup_id(duel, atk_p & 1, 2949):
				CustomDuelOps.stamp_indest_battle(duel, atk_p & 1, atk_z)
			if CustomDuelOps.has_faceup_id(duel, def_p & 1, 2949):
				CustomDuelOps.stamp_indest_battle(duel, def_p & 1, def_z)
	st_ds["in_damage_step"] = prev_ds


## ONE announcement for damage taken, of any kind. The tree had on_battle_damage (battle only, dispatched by the
## ports) and an "effect_damage_incoming" event a trap gate could read, but nothing that tells a card "this player
## just took damage" whatever the source - which is what 3708 Thousand Blades' GY clause needs, and what its own
## gap note named as the missing mechanism. Called from the three routes this hook covers: CustomDuelOps.damage
## (custom effect damage), CustomDuelOps.battle_damage (the port's battle route) and on_battle_damage below (the
## engine's own battle route, where the taker is opp_p). IT DOES NOT COVER EVERY ROUTE. 39 sites subtract LP
## directly through f54ef90 in duel_port_l.gd, duel_port_m.gd and duel_port_j.gd, and that is native effect damage:
## none of them announce here yet, so a card hanging on this hook does not see it. Measured 2026-12-11 at 84b25952
## (39 call sites outside custom_duel_ops.gd), and the 3708 cell drives the custom damage op, which is a route this
## hook does cover.
static func on_damage_taken(duel, p: int, amount: int, is_battle: bool) -> void:
	if duel == null or amount <= 0:
		return
	CustomEffectsMonsters2.on_damage_taken(duel, p & 1, amount, is_battle)


static func on_battle_damage(duel, dmg_p: int, dmg_z: int, opp_p: int, amount: int, is_direct := false) -> void:
	# Se recuerda el dano de batalla para los Union que reaccionan a el (2947, 2975).
	if amount > 0:
		CustomDuelOps.state(duel)["union_battle_dmg"] = [dmg_p & 1, amount]
	# The Secret of the Bandit (2789): el monstruo elegido hace descartar al rival cada vez que le
	# hace dano de batalla ese turno.
	# dmg_p/dmg_z is the monster that INFLICTS the damage and opp_p the player who takes it (Core and Joey call it that way).
	# The printed clause is damage to YOUR OPPONENT, and the target may be either player's monster: bandit_owner carries
	# the activator, so a designated monster that damages the activator itself does not trigger it (and the activator
	# does not discard for it). A flag with no owner never fires, which is the safe reading for an old flag.
	if amount > 0 and dmg_z >= 0 and dmg_z < 5 and (dmg_p & 1) != (opp_p & 1) \
			and int(CustomDuelOps.zflags(duel, dmg_p & 1, dmg_z).get("bandit_discard_turn", -1)) == CustomDuelOps.turn_number(duel) \
			and int(CustomDuelOps.zflags(duel, dmg_p & 1, dmg_z).get("bandit_owner", -1)) == (1 - (opp_p & 1)):
		CustomDuelOps.discard_random(duel, opp_p & 1, 1)
	# Begone, Knave! (3103): el monstruo que hace dano de batalla vuelve a la mano al terminar la batalla.
	if amount > 0 and (CustomDuelOps.has_faceup_id(duel, 0, 3103) or CustomDuelOps.has_faceup_id(duel, 1, 3103)):
		CustomDuelOps.state(duel)["knave_bounce"] = [dmg_p & 1, dmg_z]
	# Cestus of Dagla (3011): "Equip only to a Fairy monster. It gains 500 ATK. If it inflicts battle damage to
	# your opponent: Gain LP equal to the damage inflicted." The second sentence had no code at all: the card was
	# only the +500 ATK (extra_card_effects) and its equip target, so the equip never healed. amount is the damage
	# already settled by battle_damage_final, so the gain matches what the opponent actually loses (3079 included).
	if amount > 0 and dmg_z >= 0 and dmg_z < 5 and (dmg_p & 1) != (opp_p & 1) \
			and CustomDuelOps.equipped_with(duel, dmg_p & 1, dmg_z, 3011) \
			and not CustomDuelOps.net_remote_owner(duel, dmg_p & 1):
		CustomDuelOps.heal(duel, dmg_p & 1, amount)
	CustomEffectsMonsters1.on_battle_damage(duel, dmg_p, dmg_z, opp_p, amount, is_direct)
	CustomEffectsMonsters2.on_battle_damage(duel, dmg_p, dmg_z, opp_p, amount, is_direct)
	if amount > 0:
		on_damage_taken(duel, opp_p, amount, true)
	CustomDuelOps.sync_visuals(duel)


static func on_battle_end(duel, atk_p: int, atk_z: int, def_p: int, def_z: int, atk_destroyed: bool, def_destroyed: bool) -> void:
	CustomDuelOps.end_battle_atk(duel)
	CustomDuelOps.process_pending_gy_banish(duel)
	# Cards destroyed by battle and sent to the GY (Skyscraper 2 - Hero City, c47596607). Needs battle_rec (the zone is already cleared).
	var bd_rec: Dictionary = CustomDuelOps.state(duel).get("battle_rec", {})
	if not bd_rec.is_empty():
		if atk_destroyed and int(bd_rec.get("atk_idx", 0)) != 0:
			CustomDuelOps.note_battle_destroyed(duel, atk_p & 1, CustomDuelOps.raw_id(duel, int(bd_rec["atk_idx"])))
		if def_destroyed and int(bd_rec.get("def_idx", 0)) != 0:
			CustomDuelOps.note_battle_destroyed(duel, def_p & 1, CustomDuelOps.raw_id(duel, int(bd_rec["def_idx"])))
		if atk_destroyed and int(bd_rec.get("atk_idx", 0)) != 0:
			CustomDuelOps.wedju_battle_place(duel, atk_p & 1, CustomDuelOps.raw_id(duel, int(bd_rec["atk_idx"])), bd_rec.get("atk_grave", {}))
		if def_destroyed and int(bd_rec.get("def_idx", 0)) != 0:
			CustomDuelOps.wedju_battle_place(duel, def_p & 1, CustomDuelOps.raw_id(duel, int(bd_rec["def_idx"])), bd_rec.get("def_grave", {}))
	# Mound of the Bound Creator (2619): "If a Level 10 or higher monster destroys a monster by battle and sends it to
	# the GY: The player who controlled the destroyed monster takes 1000 damage." Only one side can have destroyed the
	# other; if both were destroyed the battle was a tie and nobody destroyed anybody, so no damage.
	if atk_destroyed != def_destroyed and (CustomDuelOps.has_faceup_id(duel, 0, 2619) or CustomDuelOps.has_faceup_id(duel, 1, 2619)):
		var mound_destroyer_p: int = (def_p & 1) if atk_destroyed else (atk_p & 1)
		var mound_destroyer_z: int = def_z if atk_destroyed else atk_z
		var mound_loser_p: int = (atk_p & 1) if atk_destroyed else (def_p & 1)
		var mound_idx: int = CustomDuelOps.zone_idx(duel, mound_destroyer_p, mound_destroyer_z)
		if mound_idx != 0 and CustomDuelOps.monster_level(duel, mound_idx) >= 10:
			CustomDuelOps.damage(duel, mound_loser_p, 1000)
	# Begone, Knave! (3103): devuelve a la mano el monstruo que hizo dano de batalla.
	var knave = CustomDuelOps.state(duel).get("knave_bounce", null)
	if knave != null:
		CustomDuelOps.state(duel).erase("knave_bounce")
		if knave is Array and knave.size() >= 2:
			CustomDuelOps.bounce_zone(duel, int(knave[0]), int(knave[1]))
	var st_battle = CustomDuelOps.state(duel)
	var battled: Array = st_battle.get("battled_this_turn", [])
	battled.append("%d:%d" % [atk_p & 1, atk_z])
	if def_z >= 0 and def_z < 5:
		battled.append("%d:%d" % [def_p & 1, def_z])
	st_battle["battled_this_turn"] = battled
	CustomEffectsMonsters1.on_battle_end(duel, atk_p, atk_z, def_p, def_z, atk_destroyed, def_destroyed)
	CustomEffectsMonsters2.on_battle_end(duel, atk_p, atk_z, def_p, def_z, atk_destroyed, def_destroyed)
	# Un atacante con dos ataques recupera la accion una vez por turno, despues de la batalla y de
	# sus efectos de batalla (BLS Envoy concede su segundo ataque ahi, al destruir un monstruo).
	if atk_z >= 0 and atk_z < 5 and CustomDuelOps.zone_idx(duel, atk_p & 1, atk_z) != 0:
		var acid: int = CustomDuelOps.zone_id(duel, atk_p & 1, atk_z)
		if max_attacks(duel, atk_p & 1, atk_z, acid) > 1:
			var azf: Dictionary = CustomDuelOps.zflags(duel, atk_p & 1, atk_z)
			var a_turn: int = CustomDuelOps.turn_number(duel)
			if int(azf.get("extra_atk_turn", -1)) != a_turn:
				azf["extra_atk_turn"] = a_turn
				azf["extra_atk_n"] = 0
				azf["extra_atk_tgts"] = []
			var a_tgts: Array = azf["extra_atk_tgts"]
			if def_z >= 0 and def_z < 5 and not a_tgts.has(def_z):
				a_tgts.append(def_z)
			var a_more: bool = int(azf["extra_atk_n"]) < max_attacks(duel, atk_p & 1, atk_z, acid) - 1
			if a_more and acid in [3070, 3150]:
				# "Attacks each monster your opponent controls once each": only while an unattacked one remains.
				a_more = false
				for oz in 5:
					if CustomDuelOps.zone_idx(duel, 1 - (atk_p & 1), oz) != 0 and not a_tgts.has(oz):
						a_more = true
			if a_more:
				azf["extra_atk_n"] = int(azf["extra_atk_n"]) + 1
				CustomDuelOps.clear_attacked(duel, atk_p & 1, atk_z)
	# Union monsters equipped to the attacker: Des Dendle (2914) makes a Wicked Plant Token when the
	# equipped monster destroys a monster in battle; Burning Beast (2947) destroys a face-up Spell/Trap
	# and Freezing Beast (2975) a face-down one when the equipped monster inflicts battle damage.
	if atk_z >= 0 and atk_z < 5 and CustomDuelOps.zone_idx(duel, atk_p & 1, atk_z) != 0:
		if def_destroyed and CustomDuelOps.union_equipped_to(duel, atk_p & 1, atk_z, 2914):
			CustomDuelOps.spawn_token(duel, atk_p & 1, 0, false, 800, 800)
		if def_destroyed and CustomDuelOps.union_equipped_to(duel, atk_p & 1, atk_z, 2941): # Zombie Tiger
			CustomDuelOps.discard_random(duel, 1 - (atk_p & 1), 1)
		var udmg = CustomDuelOps.state(duel).get("union_battle_dmg", null)
		if udmg is Array and udmg.size() >= 2 and int(udmg[0]) == (1 - (atk_p & 1)) and int(udmg[1]) > 0:
			var up: int = atk_p & 1
			if CustomDuelOps.union_equipped_to(duel, up, atk_z, 2947):
				var face_up_st = func(d, pl, zz, idx): return zz >= 5 and zz <= 9 and CustomDuelOps.zone_idx(d, pl, zz) != 0 and CustomDuelOps.is_face_up(d, pl, zz)
				var pick_st = CustomDuelOps.choose_zone(duel, up, func(d, pl, zz, idx): return pl == (1 - up) and face_up_st.call(d, pl, zz, idx))
				# La segunda busqueda no nombra lado: para la CPU se cierra, porque caeria sobre su propia carta. El
				# humano conserva la caida (su carta propia) tal como estaba.
				if pick_st.is_empty() and CustomDuelOps.seat_is_human(duel, up):
					pick_st = CustomDuelOps.choose_zone(duel, up, face_up_st)
				if not pick_st.is_empty():
					CustomDuelOps.destroy_zone(duel, int(pick_st["p"]), int(pick_st["z"]))
			if CustomDuelOps.union_equipped_to(duel, up, atk_z, 2975):
				var down_st = func(d, pl, zz, idx): return zz >= 5 and zz <= 9 and CustomDuelOps.zone_idx(d, pl, zz) != 0 and not CustomDuelOps.is_face_up(d, pl, zz)
				var pick_dn = CustomDuelOps.choose_zone(duel, up, func(d, pl, zz, idx): return pl == (1 - up) and down_st.call(d, pl, zz, idx))
				if pick_dn.is_empty() and CustomDuelOps.seat_is_human(duel, up):
					pick_dn = CustomDuelOps.choose_zone(duel, up, down_st)
				if not pick_dn.is_empty():
					CustomDuelOps.destroy_zone(duel, int(pick_dn["p"]), int(pick_dn["z"]))
		CustomDuelOps.state(duel).erase("union_battle_dmg")
	# Continuous Destruction Punch (2956): the attacking monster is destroyed if it attacked a Defense
	# Position monster you control whose DEF is higher than its ATK.
	if def_z >= 0 and def_z < 5 and not def_destroyed and atk_z >= 0 and atk_z < 5 \
			and CustomDuelOps.zone_idx(duel, atk_p & 1, atk_z) != 0 \
			and CustomDuelOps.zone_idx(duel, def_p & 1, def_z) != 0 \
			and CustomDuelOps.has_faceup_id(duel, def_p & 1, 2956) \
			and not CustomDuelOps.is_atk_pos(duel, def_p & 1, def_z) \
			and CustomDuelOps.eff_def(duel, def_p & 1, def_z) > CustomDuelOps.eff_atk(duel, atk_p & 1, atk_z):
		CustomDuelOps.destroy_zone(duel, atk_p & 1, atk_z, true)
	# Blaze Cannon (2517): despues del calculo de dano, si ese Ra ataco, puede mandar al Cementerio
	# todos los monstruos que controla el rival.
	if atk_z >= 0 and atk_z < 5 and CustomDuelOps.zone_idx(duel, atk_p & 1, atk_z) != 0:
		var bzf2: Dictionary = CustomDuelOps.zflags(duel, atk_p & 1, atk_z)
		if int(bzf2.get("blaze_cannon_turn", -1)) == CustomDuelOps.turn_number(duel) \
				and not bool(bzf2.get("blaze_cannon_wipe_used", false)):
			bzf2["blaze_cannon_wipe_used"] = true
			if CustomDuelOps.count_monsters(duel, 1 - (atk_p & 1), false) > 0:
				var blaze_wipe := func() -> void:
					for zz in 5:
						if CustomDuelOps.zone_idx(duel, 1 - (atk_p & 1), zz) != 0:
							CustomDuelOps.send_zone_to_gy(duel, 1 - (atk_p & 1), zz)
				CustomDuelOps.ask_optional(duel, atk_p & 1, CustomDuelOps.lang_text(
					"مدفع اللهب: هل تريد إرسال كل وحوش الخصم إلى المقبرة؟",
					"Blaze Cannon: ¿Mandar al Cementerio todos los monstruos del rival?",
					"Blaze Cannon: Send all monsters your opponent controls to the GY?"), blaze_wipe)
	# Yubel - The Ultimate Nightmare (3234): "At the end of the Damage Step, if this face-up Attack Position card
	# battles an opponent's monster: Inflict damage equal to that monster's ATK to your opponent, also destroy that
	# monster." Either side can be the one carrying 3234.
	for yb_side in [[atk_p & 1, atk_z, def_p & 1, def_z], [def_p & 1, def_z, atk_p & 1, atk_z]]:
		var yb_p: int = int(yb_side[0])
		var yb_z: int = int(yb_side[1])
		var yb_op: int = int(yb_side[2])
		var yb_oz: int = int(yb_side[3])
		if yb_z < 0 or yb_z >= 5 or yb_oz < 0 or yb_oz >= 5:
			continue
		if CustomDuelOps.zone_id(duel, yb_p, yb_z) != 3234 or not CustomDuelOps.is_face_up(duel, yb_p, yb_z) \
				or not CustomDuelOps.is_atk_pos(duel, yb_p, yb_z):
			continue
		if CustomDuelOps.zone_idx(duel, yb_op, yb_oz) == 0:
			continue
		var yb_dmg: int = CustomDuelOps.eff_atk(duel, yb_op, yb_oz)
		CustomDuelOps.damage(duel, yb_op, yb_dmg, false)
		CustomDuelOps.destroy_zone(duel, yb_op, yb_oz)
	check_and_apply_win(duel)
	CustomDuelOps.sync_visuals(duel)


## True when the equip card `cid` of player p was itself destroyed while its equipped monster is still on the field (not when it fell
## off because the monster left): the equip link still exists and the link's target zone is occupied.
static func _equip_destroyed_while_target_stays(duel, p: int, cid: int) -> bool:
	var links: Dictionary = CustomDuelOps.state(duel).get("equip_links", {})
	for ek in links.keys():
		var lk: Dictionary = links[ek]
		var parts: PackedStringArray = str(ek).split(":")
		if int(lk.get("card_id", 0)) != cid or parts.size() < 2 or (int(parts[0]) & 1) != (p & 1):
			continue
		var dmz: Array = CustomDuelOps.state(duel).get("destroying_monster_zone", [])
		if dmz.size() == 2 and int(dmz[0]) == int(lk.get("target_p", -1)) and int(dmz[1]) == int(lk.get("target_z", -1)):
			continue
		if CustomDuelOps.zone_idx(duel, int(lk.get("target_p", 0)), int(lk.get("target_z", 0))) != 0:
			return true
	return false


## Fires when a card is actually written to the banish pile, from the one primitive every banish route ends in
## (duel_prims.gd f5443a0: the engine's field removal f543610, the banish-on-leave diversion, and the custom
## pile-move path all call it). NOTIFY ONLY: a card with no branch here costs nothing and changes nothing.
## The asymmetry to know about: CustomDuelOps.note_banished fills state["banished_rec"] from the custom
## pile-move route ONLY, so was_banished_this_turn carries one route's worth of history. This hook is the
## route-independent notification; the record is not, and 3090 D.D. Scout Plane reads the record - its own row.
static func on_banished(duel, p: int, cid: int, turn: int) -> void:
	# 2533 Cyber Dragon Drei: "If this card is banished: You can target 1 'Cyber Dragon' you control; it cannot be
	# destroyed by battle or card effects this turn." Optional and targeted, so it asks and then picks. Both halves
	# of the grant are stamped with the turn number and expire by themselves - indest_battle_holds compares the int
	# against turn_number, and destroy_zone's unaffected_until_turn check does the same - so no cleanup pass exists
	# that could leave the grant behind.
	# ROUTE-INDEPENDENT RECORD: CustomDuelOps.note_banished is called by CustomDuelOps.banish_zone (the custom route)
	# and by move_pile_card, but NOT by the engine's own field removal (f54e340 -> f5443a0), so a card banished off the
	# field by an engine effect was never recorded as banished this turn. 3090 D.D. Scout Plane's End Phase hook reads
	# exactly that record (custom_effects_monsters_2.gd:4363), so it never returned. Measured 2026-12-09: engine route
	# red, custom route green, same board. Guarded so the custom route is not recorded twice for one banish.
	if not CustomDuelOps.was_banished_this_turn(duel, p, cid):
		CustomDuelOps.note_banished(duel, p, cid)
	if cid != 2533:
		return
	var dre_run: Callable = func() -> void:
		CustomDuelOps.choose_zone_then(duel, p, func(d, pl, zz, idx) -> bool:
			# EXACT printed name, not name_matches: that helper answers an ARCHETYPE question ("is this a Cyber
			# Dragon card", CYBER_DRAGON_IDS 2531-2537 + 2623 + 2668), and this clause says 1 "Cyber Dragon" you
			# control. Measured 2026-12-09: with name_matches the candidate list offered Cyber Dragon Drei itself
			# (ATK 1800) beside Cyber Dragon (ATK 2100), so the player could pick a card that was leaving the field.
			return pl == p and zz < 5 and idx != 0 and CustomDuelOps.is_face_up(d, pl, zz) \
				and CustomDuelOps.card_name(d, CustomDuelOps.raw_id(d, idx)).to_lower() == "cyber dragon", true, true, func(pick: Dictionary) -> void:
			var gz: int = int(pick["z"])
			CustomDuelOps.set_zflag_net(duel, p, gz, "indest_battle", turn)
			CustomDuelOps.set_zflag_net(duel, p, gz, "unaffected_until_turn", turn))
	CustomDuelOps.ask_optional(duel, p, CustomDuelOps.effect_prompt(duel, 2533), dre_run)


## via_command: this call is the OWNER's machine re-running the destroyed hook because the 0xf0c4 command told it to
## (see CustomDuelOps._net_run_destroy_cmd). The EVENT-level hooks below already ran on the machine that resolved the
## destruction, and the ones that mutate state replicate themselves (set_lp -> _net_send_lp), so running them again here
## charges twice: Fatal Abacus 2769 and Coffin Seller 2860 would burn 1000 instead of 500. The command exists so the owner
## can make its own choice, so on this path only the card's own clause dispatchers run.
static func on_destroyed(duel, p: int, cid: int, by_battle: bool, opp_effect := false, was_tributed_for_p := -1, z := -1, destruction: Dictionary = {}, via_command := false) -> void:
	if cid == 2787 and not by_battle and not CustomDuelOps.net_remote_owner(duel, p):
		CustomEffectsTraps.blast_with_chain_destroyed(duel, p, z)
	# Field Spell destruction: one dispatcher, hung on the zone this hook was handed, so a Field Spell with a
	# "if this card is destroyed" clause does not need a destruction path of its own. z is -1 for every caller
	# that does not pass a zone, and a Field Spell can only be destroyed from the Field Zone, so nothing else
	# reaches the branch. The battle call sites leave it at -1: a Field Spell is never battle-destroyed.
	if z == CustomDuelOps.LOC_FIELD_SPELL:
		CustomEffectsSpells.on_field_spell_destroyed(duel, p, cid, by_battle, opp_effect)
	# Reverse of Neos (3311) triggers off a monster destruction, so the Spell layer gets the same event the monster
	# tables do. Its own body decides whether the destroyed card is a "Neos" Fusion Monster.
	CustomEffectsSpells.on_monster_destroyed(duel, p, cid)
	# Ojama Trio (3015): "each time 1 is destroyed, its controller takes 300 damage". A Token destroyed in battle (Core) or by a native effect (Joey) reaches this hook with its
	# zone already empty (destroy_zone, which charges its own destruction and sets destroying_monster_zone, is not on that path): the Token's flag is still in the zone state
	# until the sweep below, so charge one flagged empty zone here and drop its state so a second Token dying in the same battle is its own hit.
	# Joey's native destroy primitive (f576960) only emits the transfer command before this hook runs, so the flagged zone still holds the Token
	# when the hook fires: charge that zone too (empty flagged zone OR flagged zone holding this Token), then drop its state either way.
	if cid >= 0x780 and cid <= 0x784 and (CustomDuelOps.state(duel).get("destroying_monster_zone", []) as Array).is_empty():
		for ot_z in 5:
			var ot_zc: int = CustomDuelOps.zone_idx(duel, p, ot_z)
			if (ot_zc == 0 or CustomDuelOps.raw_id(duel, ot_zc) == cid) and bool(CustomDuelOps.zflags(duel, p, ot_z).get("ojama_token", false)):
				CustomDuelOps.clear_zone_state(duel, p, ot_z)
				CustomDuelOps.damage(duel, p, 300, false)
				break
	# Batalla: la zona ya esta vacia al llegar aqui; el estado por zona no debe heredarlo la siguiente carta.
	CustomDuelOps.sweep_empty_zone_state(duel)
	# Ultima carta destruida: la usan las Trampas que reaccionan a una destruccion (Rope of Life).
	var ld_st: Dictionary = CustomDuelOps.state(duel)
	var ld_turn: int = CustomDuelOps.turn_number(duel)
	# Joey fires a generic destroy hook (by_battle=false) after the battle hook for the same card:
	# keep the battle flag when this is the same card, same owner, same turn.
	var ld_keep: bool = not by_battle and bool(ld_st.get("last_destroyed_battle", false)) and int(ld_st.get("last_destroyed_id", 0)) == cid and int(ld_st.get("last_destroyed_p", -1)) == (p & 1) and int(ld_st.get("last_destroyed_turn", -1)) == ld_turn and int(ld_st.get("last_destroyed_calls", 0)) < 2
	ld_st["last_destroyed_calls"] = (int(ld_st.get("last_destroyed_calls", 0)) + 1) if ld_keep else 1
	ld_st["last_destroyed_id"] = cid
	ld_st["last_destroyed_p"] = p & 1
	ld_st["last_destroyed_turn"] = ld_turn
	ld_st["last_destroyed_battle"] = by_battle or ld_keep
	# Fatal Abacus (2769) / Coffin Seller (2860): "each time a monster is sent from the field to the GY"
	# also covers battle destruction. Core's battle path reaches only this hook (the effect-destruction
	# path dispatches on_sent_to_gy separately), so the trap hook is called here for battle deaths.
	# Joey already dispatches on_sent_to_gy for its battle deaths, so this stays Core-only.
	if by_battle and not CustomDuelOps.is_joey(duel) and not via_command:
		CustomEffectsTraps.on_monster_sent_to_gy(duel, p, cid, true)
	# Dark Ruler Ha Des (2744): un monstruo destruido en batalla por un Demonio del rival ve su
	# efecto anulado, asi que no se dispara.
	if by_battle and (CustomDuelOps.ha_des_negates(duel, p, cid) or CustomDuelOps.obedient_fiend_negates(duel, p) or CustomDuelOps.baou_negates(duel, p)):
		check_and_apply_win(duel)
		return
	CustomEffectsMonsters1.on_destroyed(duel, p, cid, by_battle, opp_effect, was_tributed_for_p)
	CustomEffectsMonsters2.on_destroyed(duel, p, cid, by_battle, opp_effect, was_tributed_for_p, destruction)
	# Yubel - Terror Incarnate (3231): "When this face-up card leaves the field" - every destroy, battle or effect.
	CustomEffectsMonsters2.on_left_field(duel, p, cid)
	CustomOjama.on_destroyed(duel, p, cid, by_battle)  # Ojama Blue (3252): battle destruction only
	# 3137 Return of the Dragon Lords ON THE BATTLE ROUTE. The "you can" asks live in CustomDuelOps.after_destroy_asks,
	# which had two callers - destroy_zone and f54de00 (the native effect route) - and neither is the battle route: a
	# battle destroys through the engine's own 0x7a (duel_port_a.gd f4054b0 moves the card), so destroy_zone never runs.
	# Measured 2026-12-12: 379 destroyed a Dragon with 3137 in the GY and nothing asked. The eligibility was stamped by
	# battle_indestructible while the card was still on the field (the zone is empty here); the EXISTING
	# after_destroy_asks_deferred flag keeps a battle that did come through destroy_zone from asking a second time.
	if by_battle and not CustomDuelOps.is_joey(duel) and not via_command and not bool(CustomDuelOps.state(duel).get("after_destroy_asks_deferred", false)):
		var bdl: Dictionary = CustomDuelOps.state(duel).get_or_add("battle_dl_elig", {})
		for _bdl_k in bdl.keys():
			var _bdl_parts: PackedStringArray = str(_bdl_k).split(":")
			if _bdl_parts.size() != 2 or int(_bdl_parts[0]) != (p & 1):
				continue
			var _bdl_cid: int = int(bdl[_bdl_k])
			var _bdl_z: int = int(_bdl_parts[1])
			bdl.erase(_bdl_k)
			if _bdl_cid == cid:
				# QUEUED, not called here: at this moment the engine has cleared the zone but has NOT yet landed the
				# card in the Graveyard (measured 2026-12-12: find_pile_index_by_id is -1 for the destroyed card
				# here, while the asks look the Dragon up in the Graveyard by id and return early when it is absent).
				# process_pending_gy_banish drains this once the card has landed, the same way it drains the Crystal
				# Beast placement for the same reason on the effect route.
				CustomDuelOps.state(duel).get_or_add("pending_battle_asks", []).append([p & 1, _bdl_z, cid, CustomDuelOps.turn_number(duel)])
	# Horus (3401..3404): the engine calls this hook for its own (native) destructions too, with opp_effect already
	# worked out by the port, so a native card effect removing a Horus card fires the leave-field trigger.
	if not by_battle:
		# One owner per destruction. destroy_zone already calls on_left_field with the zone it took the card out of
		# (custom_duel_ops.gd:2816) and holds destroying_monster_zone while the engine dispatches this hook, so the
		# hook stays quiet on that path instead of opening the same trigger a second time. Every other path (the
		# engine's own destroy primitive, banish_zone, bounce_zone) does not call it, so this hook owns those and
		# takes the zone from the zone that still reads the card.
		var hz_dm: Array = CustomDuelOps.state(duel).get("destroying_monster_zone", [])
		var hz_owned: bool = hz_dm.size() == 2 and int(hz_dm[0]) == (p & 1) and CustomDuelOps.zone_id(duel, p, int(hz_dm[1])) == cid
		if not hz_owned:
			CustomEffectsHorus.on_left_field(duel, p, cid, opp_effect, CustomDuelOps.find_zone_of_id(duel, p, cid, true))
			# 3941 Nightmare Throne clause 2, on the engine's own destroy route. The zone is already empty here, so the
			# leaving card's face-up state is not knowable and -1 says so (named gap in the hook's header).
			CustomEffectsSpells.on_yubel_left_by_effect(duel, p, cid, CustomDuelOps.find_zone_of_id(duel, p, cid, true), -1)
	# Mound of the Bound Creator (2619): "When this card on the field is destroyed by card effect and sent to the GY:
	# you can add 1 DIVINE monster from your Deck to your hand".
	if cid == 2619 and not by_battle and not CustomDuelOps.net_remote_owner(duel, p):
		resolve_chain_link(duel, p, 2619, CustomDuelOps.LOC_GRAVE, -1, {"sent_to_gy_destroyed": true})
	# Butterfly Dagger - Elma (3054): "When this card is destroyed and sent to the GY while equipped: you can return this card to your hand".
	# Smoke Grenade of the Thief (2755): "When this card is destroyed by a card effect while equipped to a monster: look at your
	# opponent's hand and discard 1 card".
	if cid == 2755 and not by_battle and not CustomDuelOps.net_remote_owner(duel, p) and _equip_destroyed_while_target_stays(duel, p, 2755):
		resolve_chain_link(duel, p, 2755, CustomDuelOps.LOC_GRAVE, -1, {"sent_to_gy_destroyed": true})
	if cid == 3054 and not CustomDuelOps.net_remote_owner(duel, p) and _equip_destroyed_while_target_stays(duel, p, 3054):
		resolve_chain_link(duel, p, 3054, CustomDuelOps.LOC_GRAVE, -1, {"sent_to_gy_destroyed": true})
	check_and_apply_win(duel)
	if handles(cid):
		CustomDuelOps.sync_visuals(duel)


static func on_sent_to_gy(duel, p: int, cid: int, from_loc: int, opp_effect := false) -> void:
	CustomEffectsTraps.on_monster_sent_to_gy(duel, p, cid, from_loc < 11)
	CustomEffectsMonsters1.on_sent_to_gy(duel, p, cid, from_loc, opp_effect)
	CustomEffectsMonsters2.on_sent_to_gy(duel, p, cid, from_loc, opp_effect)
	# Obliterate!!! (2621): "If this card is sent from the Spell & Trap Zone to the GY: add 1 Forbidden One / Exodia from
	# your GY to your hand" (once per turn, shared with its other effect).
	if cid == 2621 and from_loc == CustomDuelOps.LOC_FIELD_ST and not CustomDuelOps.net_remote_owner(duel, p) \
			and CustomDuelOps.can_hopt(duel, p, 2621) and CustomEffectsTraps._find_in_gy(duel, p, CustomDuelOps.EXODIA_IDS) >= 0:
		# "You can": the player is asked, and the once-per-turn mark is taken only inside the resolution (a No takes nothing).
		CustomDuelOps.ask_optional(duel, p, CustomDuelOps.lang_text('امحهم!!!: هل تضيف وحش 1 "المحظور" أو بطاقة "إكسوديا" من مقبرتك إلى يدك؟', "¡¡¡Obliterar!!!: ¿añadir 1 monstruo del Prohibido o 1 carta Exodia de tu Cementerio a tu mano?", "Obliterate!!!: add 1 Forbidden One monster or Exodia card from your GY to your hand?"), func() -> void:
			resolve_chain_link(duel, p, 2621, CustomDuelOps.LOC_GRAVE, -1, {"sent_to_gy": true}))
	# Emissary of the Afterlife (4024): "When this card is sent from the field to the Graveyard: Each player adds 1
	# Level 3 or lower Normal Monster from their Deck to their hand." MANDATORY - no "you can" - so nothing is asked
	# and each player takes the scoring pick for their own Deck. "Normal Monster" is is_normal_monster, which reads
	# the printed kind, so an Effect Monster of the same Level does not qualify. The search happens for BOTH players
	# on the same trigger, and each Deck is shuffled afterwards.
	if cid == 4024 and from_loc == CustomDuelOps.LOC_FIELD_MONSTER and not CustomDuelOps.net_remote_owner(duel, p):
		var em_flt := func(d, idx, _s) -> bool:
			return idx != 0 and CustomDuelOps.is_monster(d, idx) and not CustomDuelOps.is_extra_deck_monster(d, idx) \
				and CustomDuelOps.is_normal_monster(d, idx) and CustomDuelOps.monster_level(d, idx) <= 3
		for em_p in 2:
			var em_i: int = CustomDuelOps.choose_pile_card(duel, em_p, CustomDuelOps.LOC_DECK, em_flt, true)
			if em_i >= 0:
				CustomDuelOps.move_pile_card(duel, em_p, CustomDuelOps.LOC_DECK, em_i, em_p, CustomDuelOps.LOC_HAND)
			CustomDuelOps.shuffle_deck(duel, em_p)
	# Fuhma Shuriken (3096): "When this card is sent from the field to the Graveyard: inflict 700 damage to
	# your opponent." The trigger is mandatory, so the damage is applied without a prompt.
	if cid == 3096 and (from_loc == CustomDuelOps.LOC_FIELD_MONSTER or from_loc == CustomDuelOps.LOC_FIELD_ST) \
			and not CustomDuelOps.net_remote_owner(duel, p):
		CustomDuelOps.damage(duel, 1 - (p & 1), 700, false)
	check_and_apply_win(duel)
	if handles(cid):
		CustomDuelOps.sync_visuals(duel)


## Heart of the Underdog (3120): "si robas un Monstruo Normal en tu Draw Phase, puedes robar 1 carta mas". It is optional,
## so it asks. At on_draw entry the drawn card is still the DECK TOP (measured: the hand holds only what was there before),
## so the top `count` cards are read, not the hand. Once per turn via the hopt mark, set only on Yes; underdog_busy guards
## the extra draw's own on_draw.
static func _heart_of_the_underdog(duel, draw_p: int, count: int) -> void:
	var p: int = draw_p & 1
	if count <= 0 or bool(CustomDuelOps.pflags(duel, p).get("underdog_busy", false)):
		return
	if CustomDuelOps.phase(duel) != CustomDuelOps.PHASE_DP or CustomDuelOps.turn_player(duel) != p:
		return
	if not CustomDuelOps.has_faceup_id(duel, p, 3120) or not CustomDuelOps.can_hopt(duel, p, 3120):
		return
	var drew_normal := false
	for i in mini(count, CustomDuelOps.pile_count(duel, p, CustomDuelOps.LOC_DECK)):
		var didx: int = CustomDuelOps.pile_idx(duel, p, CustomDuelOps.LOC_DECK, i)
		if didx != 0 and CustomDuelOps.is_monster(duel, didx) and CustomDuelOps.is_normal_monster(duel, didx):
			drew_normal = true
	if not drew_normal:
		return
	CustomDuelOps.ask_optional(duel, p, CustomDuelOps.lang_text("قلب المستضعف: هل تسحب بطاقة 1 أخرى؟", "Corazón del Oprimido: ¿robar 1 carta más?", "Heart of the Underdog: draw 1 more card?"), func() -> void:
		CustomDuelOps.mark_hopt(duel, p, 3120)
		CustomDuelOps.set_pflag_net(duel, p, "underdog_busy", true)
		CustomDuelOps.draw(duel, p, 1)
		CustomDuelOps.set_pflag_net(duel, p, "underdog_busy", false))


static func on_draw(duel, draw_p: int, count: int) -> void:
	if _cancel_skipped_draw(duel, draw_p, count):
		return
	_heart_of_the_underdog(duel, draw_p, count)
	CustomEffectsMonsters1.on_draw(duel, draw_p, count)
	# Pharaoh's Treasure (2856): la copia que se barajo boca arriba, al robarla, se manda al
	# Cementerio y se recupera otra carta de alli.
	var tpf: Dictionary = CustomDuelOps.pflags(duel, draw_p & 1)
	if bool(tpf.get("pharaoh_treasure_armed", false)) and count > 0:
		var hc: int = CustomDuelOps.pile_count(duel, draw_p & 1, CustomDuelOps.LOC_HAND)
		for i in range(hc - 1, maxi(hc - 1 - count, -1), -1):
			var tidx: int = CustomDuelOps.pile_idx(duel, draw_p & 1, CustomDuelOps.LOC_HAND, i)
			if tidx != 0 and CustomDuelOps.raw_id(duel, tidx) == 2856:
				tpf.erase("pharaoh_treasure_armed")
				CustomDuelOps.discard_hand_slot(duel, draw_p & 1, i, 1)
				var tp_flt := func(d, ii, _s) -> bool: return CustomDuelOps.raw_id(d, ii) != 2856
				if CustomDuelOps.choose_pile_card(duel, draw_p & 1, CustomDuelOps.LOC_GRAVE, tp_flt, true) >= 0:
					CustomDuelOps.choose_pile_then(duel, draw_p & 1, CustomDuelOps.LOC_GRAVE, tp_flt, true, func(tgi: int) -> void:
						if tgi >= 0:
							CustomDuelOps.add_from_pile_to_hand(duel, draw_p & 1, CustomDuelOps.LOC_GRAVE, tgi))
				break


## Yata-Garasu (2703) and Fenrir (3085) skip the opponent's next Draw Phase and Reckless Greed
## (2827) skips two; Hino-Kagu-Tsuchi (2763) makes the opponent discard their hand there.
## The engine draws on its own, so a skipped draw is undone: the card goes back on top of the
## deck and nothing sees it.
static func _prepare_draw_phase(duel, turn_p: int, t: int) -> void:
	var st = CustomDuelOps.state(duel)
	var p: int = turn_p & 1
	var pf: Dictionary = CustomDuelOps.pflags(duel, p)
	var scry_at: int = int(pf.get("maharaghi_scry_turn", -1))
	if scry_at >= 0 and scry_at <= t:
		pf.erase("maharaghi_scry_turn")
		if CustomDuelOps.pile_count(duel, p, CustomDuelOps.LOC_DECK) > 0:
			var top_cid: int = CustomDuelOps.pile_idx(duel, p, CustomDuelOps.LOC_DECK, 0)
			var top_name: String = CustomDuelOps.card_name(duel, CustomDuelOps.raw_id(duel, top_cid))
			var scry_msg: String = CustomDuelOps.lang_text(
				"مهاجي: البطاقة العليا في مجموعتك هي %s. هل تريد إعادتها إلى أسفل المجموعة؟" % top_name,
				"Maharaghi: la carta superior de tu Deck es %s. ¿Devolverla al fondo del Deck?" % top_name,
				"Maharaghi: the top card of your Deck is %s. Return it to the bottom of the Deck?" % top_name)
			var to_bottom := func() -> void:
				CustomDuelOps.move_pile_card(duel, p, CustomDuelOps.LOC_DECK, 0, p, CustomDuelOps.LOC_DECK, true)
			CustomDuelOps.ask_optional(duel, p, scry_msg, to_bottom)
	var skip := false
	if int(pf.get("skip_dp_turn", -1)) == t:
		pf.erase("skip_dp_turn")
		skip = true
	elif int(pf.get("skip_draw_phases", 0)) > 0:
		pf["skip_draw_phases"] = int(pf["skip_draw_phases"]) - 1
		skip = true
	st["dp_skip_p"] = p if skip else -1
	st["dp_hand_before"] = CustomDuelOps.pile_count(duel, p, CustomDuelOps.LOC_HAND)
	if int(pf.get("discard_all_dp_turn", -1)) == t:
		pf.erase("discard_all_dp_turn")
		var hc: int = CustomDuelOps.pile_count(duel, p, CustomDuelOps.LOC_HAND)
		for i in hc:
			CustomDuelOps.discard_hand_slot(duel, p, 0, 1)


## Si el motor ya habia robado antes de nuestro tick del Draw Phase, se deshace aqui.
static func _reconcile_skipped_draw(duel, turn_p: int) -> void:
	var st = CustomDuelOps.state(duel)
	var p: int = int(st.get("dp_skip_p", -1))
	if p < 0:
		return
	st["dp_skip_p"] = -1
	var before: int = int(st.get("dp_hand_before", -1))
	st["dp_hand_before"] = -1
	if p != (turn_p & 1) or before < 0:
		return
	var now: int = CustomDuelOps.pile_count(duel, p, CustomDuelOps.LOC_HAND)
	if now <= before:
		return
	CustomDuelOps.move_pile_card(duel, p, CustomDuelOps.LOC_HAND, now - 1, p, CustomDuelOps.LOC_DECK, false)


## Cancela el robo del Draw Phase cuando llega antes de que lo deshagamos en el Standby.
static func _cancel_skipped_draw(duel, draw_p: int, count: int) -> bool:
	var st = CustomDuelOps.state(duel)
	if int(st.get("dp_skip_p", -1)) != (draw_p & 1):
		return false
	if CustomDuelOps.phase(duel) != CustomDuelOps.PHASE_DP:
		return false
	if int(st.get("dp_hand_before", -1)) != CustomDuelOps.pile_count(duel, draw_p & 1, CustomDuelOps.LOC_HAND):
		return false
	st["dp_skip_p"] = -1
	st["dp_hand_before"] = -1
	var n: int = count
	while n > 0:
		var hc: int = CustomDuelOps.pile_count(duel, draw_p & 1, CustomDuelOps.LOC_HAND)
		if hc <= 0:
			break
		if CustomDuelOps.move_pile_card(duel, draw_p & 1, CustomDuelOps.LOC_HAND, hc - 1, draw_p & 1, CustomDuelOps.LOC_DECK, false) <= 0:
			break
		n -= 1
	return true


static func can_attack(duel, p: int, z: int, cid := -1) -> bool:
	var id = cid if cid >= 0 else CustomDuelOps.zone_id(duel, p, z)
	# TIER 1: the clause this site enforces is the COPIED card's when the zone holds a binding. Resolve the id
	# this site dispatches on through CustomLegendary.copied_effect_cid before asking anything about it.
	id = CustomLegendary.copied_effect_cid(duel, p & 1, id, CustomDuelOps.LOC_FIELD_MONSTER, z)
	var zf: Dictionary = CustomDuelOps.zflags(duel, p & 1, z)
	if bool(zf.get("cannot_attack", false)):
		return false
	if int(zf.get("cannot_attack_turn", -1)) == CustomDuelOps.turn_number(duel):
		return false
	# Dark-Eyes Illusionist (729): while it stays face-up, the monster it designated cannot attack. Read from
	# 729's own zone, so the restriction ends by itself when 729 leaves the field.
	for de_pl in 2:
		for de_z in 5:
			if CustomDuelOps.zone_id(duel, de_pl, de_z) == 729 and CustomDuelOps.is_face_up(duel, de_pl, de_z):
				var dez: Dictionary = CustomDuelOps.zflags(duel, de_pl, de_z)
				if int(dez.get("designated_p", -1)) == (p & 1) and int(dez.get("designated_z", -1)) == z:
					return false
	# Array of Revealing Light (2760): a monster of the declared Type cannot attack the turn it is Summoned.
	if int(zf.get("summoned_turn", -1)) == CustomDuelOps.turn_number(duel) and CustomDuelOps.zone_idx(duel, p & 1, z) != 0:
		var arl_race: int = CustomDuelOps.monster_race(duel, CustomDuelOps.zone_idx(duel, p & 1, z))
		for arl_pl in 2:
			for arl_z in range(5, 11): # Array of Revealing Light is a Field Spell (zone 10)
				if CustomDuelOps.zone_id(duel, arl_pl, arl_z) == 2760 and CustomDuelOps.is_face_up(duel, arl_pl, arl_z) \
						and int(CustomDuelOps.zflags(duel, arl_pl, arl_z).get("declared_race", -1)) == arl_race:
					return false
	# Thunderforce Attack (2666): "you can only attack with 1 monster this turn".
	var pf_atk: Dictionary = CustomDuelOps.pflags(duel, p & 1)
	var t_atk: int = CustomDuelOps.turn_number(duel)
	if int(pf_atk.get("max_attackers_turn", -1)) == t_atk and int(pf_atk.get("first_attacker_turn", -1)) == t_atk \
			and int(pf_atk.get("first_attacker_idx", 0)) != CustomDuelOps.zone_idx(duel, p & 1, z):
		return false
	# Inferno Fire Blast (3135): "Red-Eyes B. Dragon" cannot attack the turn it was activated.
	if id in CustomDuelOps.NATIVE_RED_EYES and int(CustomDuelOps.pflags(duel, p & 1).get("inferno_fire_blast_turn", -1)) == CustomDuelOps.turn_number(duel):
		return false
	# Diffusion Wave-Motion (2977): solo el monstruo elegido puede atacar ese turno.
	var solo = CustomDuelOps.pflags(duel, p & 1).get("only_attacker_zone_turn", null)
	if solo is Array and solo.size() >= 2 and int(solo[0]) == CustomDuelOps.turn_number(duel) and int(solo[1]) != z:
		return false
	# Heroic Challenger - Knuckle Sword (3703): "you cannot declare an attack for the rest of this turn, except with
	# Xyz Monsters." A player flag holding the turn number, so it expires by itself and needs no cleanup; it is in
	# NET_FLAG_KEYS so the other machine applies it too. is_xyz_monster answers false for everything in this tree,
	# which is the honest reading of the clause here: no Xyz Monster can exist, so no attack is allowed.
	if int(CustomDuelOps.pflags(duel, p & 1).get("only_xyz_attack_turn", -1)) == CustomDuelOps.turn_number(duel) \
			and not CustomDuelOps.is_xyz_monster(duel, p & 1, z):
		return false
	# The True Sun God (3407): a monster cannot attack the turn it was Special Summoned, except "The Winged Dragon of Ra".
	if CustomEffectsHorus.blocks_attack(duel, p, z):
		return false
	return CustomEffectsMonsters1.can_attack(duel, p, z, id) and CustomEffectsMonsters2.can_attack(duel, p, z, id)


## Whether the monster at atk_p/atk_z may attack the monster at def_p/def_z. Called from the
## engines' attack-target checks (human selection, CPU choice, Joey FUN_0056bd80).
## A Feint Plan (2759): nobody can attack face-down monsters this turn.
## Marshmallon Glasses (2604): while its controller has "Marshmallon" (2603) in a Monster Zone,
## only "Marshmallon" can be attacked.
## "Must attack if able": Berserk Gorilla (3125, c39168895) and the monsters hit by Amazoness Archers (2955, c67987611, zone flag
## must_attack_turn). Only these two are ever flagged. The Joey Battle Phase refuses to end while one of them can still attack.
static func must_attack_zone(duel, p: int, z: int) -> bool:
	var idx: int = CustomDuelOps.zone_idx(duel, p & 1, z)
	if z < 0 or z >= 5 or idx == 0 or not CustomDuelOps.is_face_up(duel, p & 1, z):
		return false
	# The one SELF-identity guard among the ten Tier 1 sites: it asks "am I still me", so under a borrowed id it would
	# silently stop applying. Every other zone_id-versus-literal in these functions asks what is in THAT zone and stays
	# correct, which is why this line is the only one re-cut.
	var ma_eff: int = CustomLegendary.copied_effect_cid(duel, p & 1, CustomDuelOps.zone_id(duel, p & 1, z), CustomDuelOps.LOC_FIELD_MONSTER, z)
	if ma_eff == 3125 and not CustomDuelOps.is_skill_drain_active(duel):
		return true
	return int(CustomDuelOps.zflags(duel, p & 1, z).get("must_attack_turn", -1)) == CustomDuelOps.turn_number(duel)


static func can_attack_target(duel, atk_p: int, atk_z: int, def_p: int, def_z: int) -> bool:
	if def_z < 0 or def_z >= 5 or CustomDuelOps.zone_idx(duel, def_p, def_z) == 0:
		return true
	# 2026-12-17 Earthbound Immortals (3997 Aslla piscu, 4000 Ccapac Apu, 4001 Uru): "Your opponent cannot target this
	# card for attacks." Read on the DEFENDER and only when the attacker is the other side - the same direction the
	# Raregold and Nightmare Pain arms below read - and the ids live in one table in the module that owns the cards.
	if (atk_p & 1) != (def_p & 1) and CustomDuelOps.zone_id(duel, def_p, def_z) in CustomEffectsMonsters2.EB_IMMORTAL_IDS \
			and CustomDuelOps.is_face_up(duel, def_p, def_z):
		return false
	# The DEFENDER may be a copier (a zone holding 3243 that copied this clause). Every "except X itself" test below
	# asks whether the target IS the card whose clause is running, which is a self-identity question, so it reads the
	# RESOLVED id. Found by tests/tools/check_copy_binding_identity.py after the first cut of this patch missed all four.
	var tg_eff: int = CustomLegendary.copied_effect_cid(duel, def_p, CustomDuelOps.zone_id(duel, def_p, def_z), CustomDuelOps.LOC_FIELD_MONSTER, def_z)
	var t: int = CustomDuelOps.turn_number(duel)
	if not CustomDuelOps.is_face_up(duel, def_p, def_z):
		if int(CustomDuelOps.pflags(duel, 0).get("cannot_attack_facedown_turn", -1)) == t \
				or int(CustomDuelOps.pflags(duel, 1).get("cannot_attack_facedown_turn", -1)) == t:
			return false
	# Staunch Defender (3075): los monstruos del rival deben atacar al monstruo elegido ese turno.
	var forced = CustomDuelOps.pflags(duel, atk_p & 1).get("must_attack_zone_turn", null)
	if forced is Array and forced.size() >= 2 and int(forced[0]) == t \
			and (def_p & 1) != (atk_p & 1) and int(forced[1]) != def_z:
		return false
	# Raregold Armor (2897): while its controller controls the equipped monster, the opponent can only attack that monster.
	if (atk_p & 1) != (def_p & 1):
		var rg_links: Dictionary = CustomDuelOps.state(duel).get("equip_links", {})
		for rg_k in rg_links.keys():
			var rg_l: Dictionary = rg_links[rg_k]
			if int(rg_l.get("card_id", 0)) == 2897 and int(rg_l.get("target_p", -1)) == (def_p & 1):
				var rg_tz: int = int(rg_l.get("target_z", -1))
				if rg_tz >= 0 and rg_tz < 5 and CustomDuelOps.zone_idx(duel, def_p, rg_tz) != 0 and rg_tz != def_z:
					return false
	# Nightmare Pain (3937) clause 2: "While you control a 'Yubel' monster, your opponent's monsters that can attack
	# must attack 'Yubel' monsters." The fourth instance of the shape the three restrictions around it already use: an
	# attack by the other side on a target that is not a face-up "Yubel" monster is illegal while the target's
	# controller has a face-up Nightmare Pain AND at least one face-up "Yubel" monster. A side with no Yubel monster is
	# not restricted at all, and attacking the Yubel stays legal - the clause names where the attacks must go, not
	# where they may not.
	if (atk_p & 1) != (def_p & 1) and CustomDuelOps.has_faceup_id(duel, def_p & 1, 3937) \
			and CustomEffectsSpells.has_faceup_yubel(duel, def_p & 1):
		var np_tgt: int = CustomDuelOps.zone_idx(duel, def_p, def_z)
		if np_tgt != 0 and not (CustomDuelOps.is_face_up(duel, def_p, def_z) and CustomDuelOps.name_matches(duel, np_tgt, "yubel")):
			return false
	# Amazoness Tiger (2907): the opponent's monsters can't attack "Amazoness" monsters except Tiger itself.
	if (atk_p & 1) != (def_p & 1) and CustomDuelOps.has_effect_id(duel, def_p, 2907) and tg_eff != 2907 \
			and CustomDuelOps.is_face_up(duel, def_p, def_z) and CustomDuelOps.name_matches(duel, CustomDuelOps.zone_idx(duel, def_p, def_z), "amazoness") \
			and not CustomDuelOps.is_skill_drain_active(duel):
		return false
	# Vilepawn Archfiend (3058): the opponent's monsters cannot attack any "Archfiend" monster you control,
	# except Vilepawn itself.
	if (atk_p & 1) != (def_p & 1) and CustomDuelOps.has_effect_id(duel, def_p, 3058) and tg_eff != 3058 \
			and CustomDuelOps.is_face_up(duel, def_p, def_z) and CustomDuelOps.raw_id(duel, CustomDuelOps.zone_idx(duel, def_p, def_z)) in CustomDuelOps.ARCHFIEND_IDS \
			and not CustomDuelOps.is_skill_drain_active(duel):
		return false
	# Elemental HERO Poison Rose (3272): "Your opponent can only target Elemental HERO Poison Rose for attacks."
	# The shape is inverted relative to the entries above - it protects every OTHER monster its controller has, so
	# the opponent is forced onto Poison Rose itself. Same structure and the same Skill Drain gate as 2907/3058.
	if (atk_p & 1) != (def_p & 1) and CustomDuelOps.has_effect_id(duel, def_p, 3272) and tg_eff != 3272 \
			and CustomDuelOps.is_face_up(duel, def_p, def_z) and not CustomDuelOps.is_skill_drain_active(duel):
		return false
	# Spirit Message monster placed by Dark Sanctuary: cannot be targeted for attacks.
	if (atk_p & 1) != (def_p & 1) and CustomDuelOps.is_spirit_monster(duel, def_p, def_z):
		return false
	# The Seal of Orichalcos (3915): while its controller has 2 or more face-up Attack Position monsters, the opponent
	# cannot attack the monster(s) with the lowest ATK. Printed text says ATTACK, not target (the official English
	# says "cannot target ... for attacks"); built to the printed Arabic, and the difference is recorded in the
	# lane notes for this card.
	# The Seal is a Field Spell; Skill Drain still gates the monster clauses below, not this one.
	if (atk_p & 1) != (def_p & 1) and CustomDuelOps.has_faceup_id(duel, def_p, CustomDuelOps.ORICHALCOS_ID):
		var seal_n: int = 0
		var seal_low: int = -1
		for seal_z in 5:
			if CustomDuelOps.zone_idx(duel, def_p, seal_z) == 0 or not CustomDuelOps.is_face_up(duel, def_p, seal_z):
				continue
			if not CustomDuelOps.is_atk_pos(duel, def_p, seal_z):
				continue
			seal_n += 1
			var seal_atk: int = CustomDuelOps.eff_atk(duel, def_p, seal_z)
			if seal_low < 0 or seal_atk < seal_low:
				seal_low = seal_atk
		if seal_n >= 2 and seal_low >= 0 and CustomDuelOps.is_face_up(duel, def_p, def_z) \
				and CustomDuelOps.eff_atk(duel, def_p, def_z) <= seal_low:
			return false
	if (atk_p & 1) != (def_p & 1) and not CustomDuelOps.is_skill_drain_active(duel):
		var tg_idx: int = CustomDuelOps.zone_idx(duel, def_p, def_z)
		var tg_id: int = tg_eff # resolved at the top of this function: the defender may be a copier
		# The Winged Dragon of Ra - Sphere Mode (2503): "Your opponent cannot target this card for attacks or by card effects."
		if tg_id == 2503 and CustomDuelOps.is_face_up(duel, def_p, def_z):
			return false
		# Qebehsenuef (3404): this turn the opponent's monsters cannot target "Horus" monsters for attacks.
		if CustomEffectsHorus.shielded(duel, def_p, def_z):
			return false
		# Guardian Kay'est (2993, c09633505): cannot be targeted for attacks.
		if tg_id == 2993 and CustomDuelOps.is_face_up(duel, def_p, def_z):
			return false
		# Egyptian God Slime (2554): the opponent's monsters cannot target any monster you control for attacks, except God Slime.
		if tg_id != 2554 and CustomDuelOps._god_slime_zone(duel, def_p) >= 0:
			return false
		# Hamon (2589, c32491822): while face-up in Defense Position, the opponent's monsters cannot target other monsters for attacks.
		var hm_z: int = CustomDuelOps.effect_id_zone(duel, def_p, 2589)
		if hm_z >= 0 and hm_z < 5 and hm_z != def_z and not CustomDuelOps.is_atk_pos(duel, def_p, hm_z):
			return false
		# Marauding Captain (2702, c02460565): the opponent's monsters cannot target Warrior monsters for attacks, except the Captain.
		if tg_id != 2702 and CustomDuelOps.is_face_up(duel, def_p, def_z) and CustomDuelOps.monster_race(duel, tg_idx) == 15:
			var mc_z: int = CustomDuelOps.effect_id_zone(duel, def_p, 2702)
			if mc_z >= 0 and mc_z < 5:
				return false
	if (atk_p & 1) != (def_p & 1) and CustomDuelOps.has_faceup_id(duel, def_p, 2604) \
			and tg_eff != 2603:
		for z in 5:
			if CustomDuelOps.zone_idx(duel, def_p, z) != 0 and CustomLegendary.copied_effect_cid(duel, def_p, CustomDuelOps.zone_id(duel, def_p, z), CustomDuelOps.LOC_FIELD_MONSTER, z) == 2603:
				# the Glasses only count as a Spell/Trap in the back row
				for sz in range(5, 10):
					if CustomDuelOps.zone_idx(duel, def_p, sz) != 0 and CustomDuelOps.is_face_up(duel, def_p, sz) \
							and CustomDuelOps.zone_id(duel, def_p, sz) == 2604:
						return false
	return true


## Hieroglyph Lithograph (2808): the hand size limit of that player is 7 instead of 6.
static func hand_limit(duel, p: int) -> int:
	return 7 if bool(CustomDuelOps.pflags(duel, p & 1).get("hand_limit_7", false)) else 6


## Dimension Fusion Destruction (2548): the controller takes no battle damage from attacks
## involving the monster it Special Summoned. True when the monster at p/z carries that mark.
static func battle_damage_blocked(duel, p: int, z: int) -> bool:
	if z < 0 or z >= 5:
		return false
	# TIER 1: a copied protection clause is the copied card's. Yubel (3230) and its two evolutions are the only cards
	# with this sentence, and a copier of one of them is protected by it - the helpers below read the zone's own id.
	var bd_eff: int = CustomLegendary.copied_effect_cid(duel, p & 1, CustomDuelOps.zone_id(duel, p & 1, z), CustomDuelOps.LOC_FIELD_MONSTER, z)
	if bd_eff != CustomDuelOps.zone_id(duel, p & 1, z) and bd_eff in CustomDuelOps.YUBEL_BATTLE_IDS \
			and CustomDuelOps.is_face_up(duel, p & 1, z) and not CustomDuelOps.is_skill_drain_active(duel):
		return true
	if bool(CustomDuelOps.zflags(duel, p & 1, z).get("no_battle_dmg_to_controller", false)):
		return true
	# Bubble Blaster (3275): "If the equipped monster would be destroyed as a result of battle, destroy this card
	# instead, and make the Battle Damage to the controller of the equipped monster 0." The substitution has already
	# put the equip in the Graveyard by now, so this reads the mark it stamped (CustomDuelOps.union_battle_substitute)
	# and spends it: one substitution, one battle with no damage.
	var bb: Dictionary = CustomDuelOps.state(duel).get_or_add("bubble_blaster_zero", {})
	var bbk := "%d:%d" % [p & 1, z]
	if bb.has(bbk):
		bb.erase(bbk)
		return true
	# Destiny HERO - Dreadmaster (3916) clause 2, the damage half: "you take no battle damage from battles
	# involving them". Same predicate as the destruction half; see CustomDuelOps.dreadmaster_protects.
	if CustomDuelOps.dreadmaster_protects(duel, p & 1, z):
		return true
	# Yubel (3230), Spirit of Yubel (3232), Yubel - The Ultimate Nightmare (3234): "you take no Battle Damage from
	# battles involving this card".
	return CustomDuelOps.yubel_battle_protected(duel, p & 1, z)


static func can_direct_attack(duel, p: int, z: int, cid := -1) -> bool:
	var id = cid if cid >= 0 else CustomDuelOps.zone_id(duel, p, z)
	# TIER 1: the clause this site enforces is the COPIED card's when the zone holds a binding. Resolve the id
	# this site dispatches on through CustomLegendary.copied_effect_cid before asking anything about it.
	id = CustomLegendary.copied_effect_cid(duel, p & 1, id, CustomDuelOps.LOC_FIELD_MONSTER, z)
	var zf: Dictionary = CustomDuelOps.zflags(duel, p & 1, z)
	if int(zf.get("cannot_direct_turn", -1)) == CustomDuelOps.turn_number(duel):
		return false
	# 2026-12-17 Earthbound Immortals: "This card can attack your opponent directly." An id arm read AFTER the
	# cannot-direct flag, so an effect that forbids direct attacks still wins over the printed permission.
	if id in CustomEffectsMonsters2.EB_IMMORTAL_IDS:
		return true
	if bool(zf.get("direct_atk", false)) or ExtraCardEffects._union_equipped_to(duel, p, z, 3082): # Shooting Star Bow - Ceal
		return true
	# Nightmare Pain (3937) clause 2, the direct half: while the opponent controls a face-up Nightmare Pain and a
	# face-up "Yubel" monster there IS a monster that must be attacked, so going direct is not a legal declaration.
	# Same shape as Kay'est and Dark Sanctuary below, which both decide direct-attack legality from the opponent's board.
	if CustomDuelOps.has_faceup_id(duel, 1 - (p & 1), 3937) and CustomEffectsSpells.has_faceup_yubel(duel, 1 - (p & 1)):
		return false
	# Guardian Kay'est (2993): "does not prevent your opponent from attacking you directly" (only Kay'est on their side: direct attack allowed).
	var kd_opp: int = 1 - (p & 1)
	var kd_n := 0
	var kd_only := true
	for kd_z in 5:
		if CustomDuelOps.zone_idx(duel, kd_opp, kd_z) != 0:
			kd_n += 1
			if not (CustomDuelOps.zone_id(duel, kd_opp, kd_z) == 2993 and CustomDuelOps.is_face_up(duel, kd_opp, kd_z)):
				kd_only = false
	if kd_n > 0 and kd_only and not CustomDuelOps.is_skill_drain_active(duel):
		return true
	# Dark Sanctuary's Spirit Message monsters do not prevent a direct attack (a Spell effect, so Skill Drain does not apply).
	var sm_n := 0
	var sm_only := true
	for sm_z in 5:
		if CustomDuelOps.zone_idx(duel, kd_opp, sm_z) != 0:
			sm_n += 1
			if not CustomDuelOps.is_spirit_monster(duel, kd_opp, sm_z):
				sm_only = false
	if sm_n > 0 and sm_only:
		return true
	return CustomEffectsMonsters1.can_direct_attack(duel, p, z, id) or CustomEffectsMonsters2.can_direct_attack(duel, p, z, id)


## Defence Position attack permission: the engine's gate (duel_port_e.gd f571810) used to allow it for one
## hardcoded id (0x31c / 796). Same dispatch shape as can_direct_attack above, including the copied-effect
## resolution, so a copied card's clause is the clause this site enforces.
static func can_attack_defense(duel, p: int, z: int, cid := -1) -> bool:
	var id = cid if cid >= 0 else CustomDuelOps.zone_id(duel, p, z)
	id = CustomLegendary.copied_effect_cid(duel, p & 1, id, CustomDuelOps.LOC_FIELD_MONSTER, z)
	return CustomEffectsMonsters1.can_attack_defense(duel, p, z, id) or CustomEffectsMonsters2.can_attack_defense(duel, p, z, id)


static func has_pierce(duel, p: int, z: int, cid := -1) -> bool:
	# Meteorain (2953): los monstruos del jugador perforan durante ese turno.
	if int(CustomDuelOps.pflags(duel, p & 1).get("piercing_turn", -1)) == CustomDuelOps.turn_number(duel):
		return true
	var id = cid if cid >= 0 else CustomDuelOps.zone_id(duel, p, z)
	# TIER 1: the clause this site enforces is the COPIED card's when the zone holds a binding. Resolve the id
	# this site dispatches on through CustomLegendary.copied_effect_cid before asking anything about it.
	id = CustomLegendary.copied_effect_cid(duel, p & 1, id, CustomDuelOps.LOC_FIELD_MONSTER, z)
	# Dragon's Rage (2745): los monstruos Dragon del jugador perforan mientras la trampa siga boca arriba.
	if CustomDuelOps.monster_race(duel, CustomDuelOps.zone_idx(duel, p, z)) == 1 and CustomDuelOps.has_faceup_id(duel, p, 2745):
		return true
	return CustomEffectsMonsters1.has_pierce(duel, p, z, id) or CustomEffectsMonsters2.has_pierce(duel, p, z, id)


static func max_attacks(duel, p: int, z: int, cid := -1) -> int:
	var id = cid if cid >= 0 else CustomDuelOps.zone_id(duel, p, z)
	# TIER 1: the clause this site enforces is the COPIED card's when the zone holds a binding. Resolve the id
	# this site dispatches on through CustomLegendary.copied_effect_cid before asking anything about it.
	id = CustomLegendary.copied_effect_cid(duel, p & 1, id, CustomDuelOps.LOC_FIELD_MONSTER, z)
	var granted: int = int(CustomDuelOps.zflags(duel, p & 1, z).get("max_attacks", 0))
	return maxi(maxi(CustomEffectsMonsters1.max_attacks(duel, p, z, id), CustomEffectsMonsters2.max_attacks(duel, p, z, id)), granted)


static func check_win(duel) -> int:
	var st = CustomDuelOps.state(duel)
	var pending := int(st.get("pending_win", -1))
	if pending >= 0:
		return pending
	var w1 = CustomEffectsMonsters1.check_win(duel)
	if w1 >= 0:
		return w1
	return -1


static func check_and_apply_win(duel) -> int:
	var w = check_win(duel)
	if w == 0 or w == 1:
		CustomDuelOps.declare_win(duel, w)
	return w


## Exodius, Inferno Uria, Legendary Exodia Incarnate, Winged Kuriboh LV9, Maju Garzett, Great Maju
## Garzett, Chaos Necromancer y Gren Maju Da Eiza: ATK/DEF impresos 0 y valor fijado por una cuenta.
const STAT_SET_KEEPS_BONUS := [2575, 2594, 2657, 2684, 2991, 3030, 3086, 3121]


static func modify_post_stats(duel, p: int, z: int, cur_atk: int, cur_def: int) -> Vector2i:
	p &= 1
	var cid = CustomDuelOps.zone_id(duel, p, z)
	var st = CustomDuelOps.state(duel)
	var k = "%d:%d" % [p, z]
	var t = CustomDuelOps.turn_number(duel)
	var atk = cur_atk
	var df = cur_def

	if st["trap_monsters"].has(k):
		var tm: Dictionary = st["trap_monsters"][k]
		atk = int(tm.get("atk", atk))
		df = int(tm.get("def", df))

	var mod = {}
	if CustomEffectsMonsters1.handles(cid) or cid != 0:
		CustomEffectsMonsters1.modify_continuous(duel, p, z, cid, mod)
	# Team-wide continuous bonuses (Sunrise 3182) apply to every monster its controller has face-up, including the
	# base-pool cards no IDS list carries, so this one is not behind handles().
	if cid != 0:
		CustomEffectsMonsters2.team_bonus(duel, p, z, cid, mod)
	if CustomEffectsMonsters2.handles(cid):
		CustomEffectsMonsters2.modify_continuous(duel, p, z, cid, mod)
	if CustomEffectsHorus.handles(cid):
		CustomEffectsHorus.modify_continuous(duel, p, z, cid, mod)

	# Monstruos con ATK/DEF impresos 0 cuyo valor sale de una cuenta: el equipo y demas bonos del
	# motor (cur_atk/cur_def, sin base) se suman encima en vez de perderse (Axe of Despair...).
	var keep_atk: int = cur_atk if cid in STAT_SET_KEEPS_BONUS else 0
	var keep_def: int = cur_def if cid in STAT_SET_KEEPS_BONUS else 0
	if mod.has("atk_set"):
		atk = int(mod["atk_set"]) + keep_atk
	if mod.has("def_set"):
		df = int(mod["def_set"]) + keep_def
	atk += int(mod.get("atk_delta", 0))
	atk += CustomLegendary.atk_bonus(duel, p, z)
	df += int(mod.get("def_delta", 0))
	if bool(mod.get("half", false)):
		atk = int(atk / 2)
		df = int(df / 2)

	# Maju Garzett (2991) y Great Maju Garzett (3030): su ATK sale de los monstruos ofrendados,
	# que pueden llegar al Cementerio despues del aviso de invocacion. Por eso el valor se fija
	# la primera vez que ya estan ahi, y no en el momento de la invocacion.
	if cid == 2991 or cid == 3030:
		# El valor se guarda por instancia de carta (indice de memoria), no por zona: los flags de
		# zona se borran cuando otro monstruo sale del campo, y antes eso hacia que el ATK se
		# recalculara con otro Cementerio y cambiara a mitad del duelo.
		var st_g: Dictionary = CustomDuelOps.state(duel)
		var fixed_g: Dictionary = st_g.get_or_add("garrzett_fixed", {})
		var idx_g: int = CustomDuelOps.zone_idx(duel, p, z)
		var key_g: String = "%d" % idx_g
		# La marca de "pendiente" se guarda tambien por instancia de carta: los flags de zona se borran
		# cuando los monstruos ofrendados salen del campo, justo despues de la invocacion.
		var need_rec: Dictionary = st_g.get_or_add("garrzett_need", {})
		# A packet (op 21) that arrived before this machine had the monster waits in the inbox; take it now.
		if not fixed_g.has(key_g):
			var inbox_g: Array = st_g.get("garrzett_inbox", [])
			for ib in range(inbox_g.size()):
				var ent_g: Dictionary = inbox_g[ib]
				if int(ent_g["p"]) == p and int(ent_g["cid"]) == cid:
					fixed_g[key_g] = {"cid": cid, "atk": int(ent_g["atk"])}
					inbox_g.remove_at(ib)
					break
		if not fixed_g.has(key_g) and not CustomDuelOps.net_remote_owner(duel, p) and (int(CustomDuelOps.zflags(duel, p, z).get("garrzett_pending", 0)) != 0 or int(need_rec.get(key_g, 0)) != 0):
			var need_g: int = 2 if cid == 2991 else 1
			var gy_n: int = CustomDuelOps.pile_count(duel, p, CustomDuelOps.LOC_GRAVE)
			var total_g: int = 0
			var found_g: int = 0
			for i in range(gy_n - 1, -1, -1):
				var idx_pile: int = CustomDuelOps.pile_idx(duel, p, CustomDuelOps.LOC_GRAVE, i)
				if CustomDuelOps.is_monster(duel, idx_pile):
					total_g += CustomDuelOps.base_atk(duel, idx_pile)
					found_g += 1
					if found_g >= need_g:
						break
			if found_g >= need_g and total_g > 0:
				fixed_g[key_g] = {"cid": cid, "atk": total_g * 2 if cid == 3030 else total_g}
		# The owner's machine decides the value and sends it (op 21). Sent up to 3 times, 3 s apart, because a packet sent while
		# another one was being applied, or before the peer had the monster, is lost.
		if fixed_g.has(key_g) and not CustomDuelOps.net_remote_owner(duel, p) and CustomDuelOps.net_rep_active(duel):
			var sent_g: Dictionary = st_g.get_or_add("garrzett_sent", {})
			var srec: Array = sent_g.get(key_g, [0, -100000])
			var now_ms: int = Time.get_ticks_msec()
			if int(srec[0]) < 3 and now_ms - int(srec[1]) >= 3000:
				CustomDuelOps.net_send_fixed_atk(duel, p, z, cid, int(fixed_g[key_g]["atk"]))
				sent_g[key_g] = [int(srec[0]) + 1, now_ms]
		if fixed_g.has(key_g):
			var rec_g: Dictionary = fixed_g[key_g]
			if int(rec_g.get("cid", 0)) == cid:
				atk = int(rec_g.get("atk", atk)) + keep_atk

	if st["set_atk"].has(k):
		var sa: Array = st["set_atk"][k]
		if int(sa[1]) < 0 or int(sa[1]) >= t:
			atk = int(sa[0])
	if st["set_def"].has(k):
		var sd: Array = st["set_def"][k]
		if int(sd[1]) < 0 or int(sd[1]) >= t:
			df = int(sd[0])

	atk += int(st["perm_atk"].get(k, 0))
	df += int(st["perm_def"].get(k, 0))

	if st["temp_atk"].has(k):
		for entry in st["temp_atk"][k]:
			if int(entry[1]) >= t:
				atk += int(entry[0])
	if st["temp_def"].has(k):
		for entry in st["temp_def"][k]:
			if int(entry[1]) >= t:
				df += int(entry[0])

	# Tyrant Wing is an Equip Trap, not a turn modifier. Read each live equip source on both engines and peers.
	# In particular, neither temp_* nor perm_* is changed, and replacing the Trap does not inherit a boost.
	var tw_bonus: int = CustomEffectsTraps.tyrant_wing_equip_bonus(duel, p, z)
	return Vector2i(maxi(0, atk + tw_bonus), maxi(0, df + tw_bonus))


static func _expire_temp_stats(st: Dictionary, t: int) -> void:
	for map_name in ["temp_atk", "temp_def"]:
		var mp: Dictionary = st[map_name]
		for k in mp.keys():
			var kept: Array = []
			for e in mp[k]:
				if int(e[1]) > t:
					kept.append(e)
			if kept.is_empty():
				mp.erase(k)
			else:
				mp[k] = kept
	for map_name2 in ["set_atk", "set_def"]:
		var mp2: Dictionary = st[map_name2]
		for k in mp2.keys():
			var e: Array = mp2[k]
			if int(e[1]) >= 0 and int(e[1]) <= t:
				mp2.erase(k)


static func _run_delayed_tasks(duel, cur_t: int, cur_ph: int, cur_turn_p: int = -1) -> void:
	var st = CustomDuelOps.state(duel)
	var rem: Array = []
	for task in st["delayed"]:
		var tt := int(task.get("turn", 0))
		var tp := int(task.get("phase", 0))
		var own_ok := true
		if task.has("turn_of"):
			# Only a tick of that player's own turn, and not before the task's phase of that turn.
			own_ok = cur_turn_p == int(task["turn_of"]) and cur_ph >= tp
		if own_ok and (cur_t > tt or (cur_t == tt and cur_ph >= tp)):
			_execute_delayed(duel, task)
		else:
			rem.append(task)
	st["delayed"] = rem


static func _execute_delayed(duel, task: Dictionary) -> void:
	var action := str(task.get("action", ""))
	var p := int(task.get("p", 0)) & 1
	var cid := int(task.get("card_id", 0))
	var data: Dictionary = task.get("data", {})
	match action:
		"last_turn_judge":
			# Last Turn (28566710): at the End Phase, the player who is the only one controlling a monster wins; otherwise it is a DRAW
			# (both Life Points to 0 = simultaneous defeat).
			var lt_mine: int = CustomDuelOps.count_monsters(duel, p, false)
			var lt_opp: int = CustomDuelOps.count_monsters(duel, 1 - p, false)
			if lt_mine > 0 and lt_opp == 0:
				CustomDuelOps.declare_win(duel, p)
			elif lt_opp > 0 and lt_mine == 0:
				CustomDuelOps.declare_win(duel, 1 - p)
			else:
				CustomDuelOps.set_lp(duel, 0, 0)
				CustomDuelOps.set_lp(duel, 1, 0)
		"return_control":
			var fz := int(data.get("from_z", -1))
			var fp := int(data.get("from_p", p))
			var orig_p := int(data.get("orig_p", 1 - fp))
			if fz >= 0 and CustomDuelOps.zone_idx(duel, fp, fz) != 0:
				CustomDuelOps.change_control(duel, fp, fz, orig_p, false)
		"return_sphere":
			var sz := int(data.get("z", -1))
			var orig_p := int(data.get("orig_p", 1 - p))
			if sz >= 0 and CustomDuelOps.zone_id(duel, p, sz) == 2503:
				CustomDuelOps.change_control(duel, p, sz, orig_p, false)
		"ep_draw_prodigy":
			# Evil HERO Infernal Prodigy (3696) clause 2: the End Phase draw its Tribute arm scheduled. The once-per-turn
			# was taken where the trigger fired, so this only draws.
			CustomDuelOps.draw(duel, p, 1)
		"revive_drawhand":
			# Destiny HERO - Drawhand clause 2: "You can Special Summon this card from your GY, but banish it when it
			# leaves the field." The summon is optional on resolution, so it is asked; the flag it sets is what the
			# leave-field hook reads to banish the copy instead of sending it wherever it was going.
			if CustomDuelOps.free_monster_zone(duel, p) >= 0:
				var dh_i = CustomDuelOps.find_pile_index_by_id(duel, p, CustomDuelOps.LOC_GRAVE, cid)
				if dh_i >= 0:
					CustomDuelOps.optional_effect(duel, p, cid, func() -> void:
						var dh_z = CustomDuelOps.special_summon_from_pile(duel, p, CustomDuelOps.LOC_GRAVE, dh_i, p, true, false)
						if dh_z >= 0:
							CustomDuelOps.set_pflag_net(duel, p, "drawhand_revived", 1)
							CustomDuelOps.set_pflag_net(duel, p, "drawhand_banish", 1)
							# The rider is armed on this copy's own zone, which is what the engine's 0x79 handler reads
							# (CustomDuelOps.banishes_on_leave -> f543610(p, z, 1) instead of f543740(p, z)).
							CustomDuelOps.arm_banish_on_leave(duel, p, 3709))
		"revive_phoenix", "revive_vampire_lord", "revive_behemoth":
			if CustomDuelOps.free_monster_zone(duel, p) >= 0:
				var gi = CustomDuelOps.find_pile_index_by_id(duel, p, CustomDuelOps.LOC_GRAVE, cid)
				if gi >= 0:
					var nz = CustomDuelOps.special_summon_from_pile(duel, p, CustomDuelOps.LOC_GRAVE, gi, p, true, false)
					if nz >= 0:
						if action == "revive_phoenix" and cid == 2630:
							for pl in 2:
								for zz in range(5, 11):
									if CustomDuelOps.zone_idx(duel, pl, zz) != 0:
										CustomDuelOps.destroy_zone(duel, pl, zz)
						elif action == "revive_behemoth":
							CustomDuelOps.set_stat_val(duel, p, nz, 1000, 1000, false)
		"mucus_boost":
			var mz := int(data.get("z", -1))
			if mz >= 0 and CustomDuelOps.zone_id(duel, p, mz) == 2861 and CustomDuelOps.is_face_up(duel, p, mz):
				CustomDuelOps.add_stat_mod(duel, p, mz, 1000, 0, false)
		"helpoemer_discard":
			if CustomDuelOps.find_pile_index_by_id(duel, p, CustomDuelOps.LOC_GRAVE, 2866) >= 0:
				CustomDuelOps.discard_random(duel, 1 - p, 1)
		"capsule_resolve":
			var cz := int(data.get("z", -1))
			var bcid := int(data.get("card_id", 0))
			if cz >= 0 and bcid > 0 and CustomDuelOps.zone_id(duel, p, cz) == 2809:
				CustomDuelOps.destroy_zone(duel, p, cz)
				var bi := CustomDuelOps.find_pile_index_by_id(duel, p, CustomDuelOps.LOC_BANISH, bcid)
				if bi >= 0:
					CustomDuelOps.move_pile_card(duel, p, CustomDuelOps.LOC_BANISH, bi, p, CustomDuelOps.LOC_HAND)
		"final_countdown_win":
			CustomDuelOps.declare_win(duel, p)
		"banish_zone":
			var bz := int(data.get("z", -1))
			if bz >= 0 and CustomDuelOps.zone_idx(duel, p, bz) != 0:
				CustomDuelOps.banish_zone(duel, p, bz)
		"destroy_zone":
			var dz := int(data.get("z", -1))
			if dz >= 0 and CustomDuelOps.zone_idx(duel, p, dz) != 0:
				CustomDuelOps.destroy_zone(duel, p, dz)
		"return_banished_id":
			var rid := int(data.get("card_id", 0))
			if rid > 0:
				var ri := CustomDuelOps.find_pile_index_by_id(duel, p, CustomDuelOps.LOC_BANISH, rid)
				if ri >= 0:
					CustomDuelOps.special_summon_from_pile(duel, p, CustomDuelOps.LOC_BANISH, ri, p)
	CustomDuelOps.sync_visuals(duel)


static var _jt_count := 0


## Diagnostic only: appends raw Joey chain memory to joey_chain_trace.txt in the storage dir (max 40 dumps).

## TEMPORARY diagnostics (same file as _joey_chain_trace): Core chain link as it is added, and Silent Swordsman LV3/LV5 Standby state.
static func _trace_append(text: String) -> void:
	var path: String = Paths.storage_dir.path_join("joey_chain_trace.txt")
	var f := FileAccess.open(path, FileAccess.READ_WRITE if FileAccess.file_exists(path) else FileAccess.WRITE)
	if f == null:
		return
	f.seek_end()
	f.store_string(text)
	f.close()


static func _core_link_trace(duel, last_p: int) -> void:
	if CustomDuelOps.is_joey(duel) or _jt_count >= 60:
		return
	var n: int = CustomDuelOps.chain_depth(duel)
	if n < 1:
		return
	_jt_count += 1
	var entry: int = 0xa15e80 + (n - 1) * 0x14
	var idx: int = duel.m.u16(entry) & 0xfff
	var hexs := PackedStringArray()
	for i in 0x14:
		hexs.append("%02x" % duel.m.u8(entry + i))
	var zs := PackedStringArray()
	for pl in 2:
		for z in 5:
			if CustomDuelOps.zone_idx(duel, pl, z) != 0:
				zs.append("p%dz%d=%d%s" % [pl, z, CustomDuelOps.zone_id(duel, pl, z), "" if CustomDuelOps.is_face_up(duel, pl, z) else "(fd)"])
	_trace_append("CORE_LINK n=%d last_p=%d cid=%d ctype=0x%x entry=%s field=%s\n" % [n, last_p, duel.cards.id_of(idx) & 0xffff, CustomDuelOps.ctype(duel, idx), " ".join(hexs), " ".join(zs)])


static func silent_sw_trace(duel, turn_p: int) -> void:
	if _jt_count >= 60:
		return
	for pl in 2:
		for z in 5:
			if CustomDuelOps.zone_idx(duel, pl, z) == 0:
				continue
			var cid: int = CustomDuelOps.zone_id(duel, pl, z)
			if cid != 2640 and cid != 2641:
				continue
			_jt_count += 1
			var zf: Dictionary = CustomDuelOps.zflags(duel, pl, z)
			_trace_append("SW_STANDBY joey=%s turn_p=%d t=%d p=%d z=%d cid=%d faceup=%s summoned_turn=%s lv5_direct_turn=%s drain=%s lv5_deck=%d lv5_hand=%d lv7_deck=%d lv7_hand=%d role=%s local=%s\n" % [
				str(CustomDuelOps.is_joey(duel)), turn_p, CustomDuelOps.turn_number(duel), pl, z, cid, str(CustomDuelOps.is_face_up(duel, pl, z)),
				str(zf.get("summoned_turn", "none")), str(zf.get("lv5_direct_turn", "none")), str(CustomDuelOps.is_skill_drain_active(duel)),
				CustomDuelOps.find_pile_index_by_id(duel, pl, CustomDuelOps.LOC_DECK, 2641), CustomDuelOps.find_pile_index_by_id(duel, pl, CustomDuelOps.LOC_HAND, 2641),
				CustomDuelOps.find_pile_index_by_id(duel, pl, CustomDuelOps.LOC_DECK, 2642), CustomDuelOps.find_pile_index_by_id(duel, pl, CustomDuelOps.LOC_HAND, 2642),
				CustomDuelOps.net_role(duel, pl), str(duel.get("net_local_player"))])


static func _joey_chain_trace(duel, ev: String, target: int, cid: int) -> void:
	if _jt_count >= 40 or target < 0xa55b40:
		return
	_jt_count += 1
	var line := "ev=%s cid=%d entry=%d\n" % [ev, cid, int((target - 0xa55b40) / 20)]
	for base in [0xa55b40, 0xa55c00]:
		var hexs := PackedStringArray()
		for i in 0x100:
			hexs.append("%02x" % duel.m.u8(base + i))
		line += "%x: %s\n" % [base, " ".join(hexs)]
	var path: String = Paths.storage_dir.path_join("joey_chain_trace.txt")
	var f := FileAccess.open(path, FileAccess.READ_WRITE if FileAccess.file_exists(path) else FileAccess.WRITE)
	if f == null:
		return
	f.seek_end()
	f.store_string(line)
	f.close()
