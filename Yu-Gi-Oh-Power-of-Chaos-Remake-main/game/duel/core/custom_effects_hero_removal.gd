class_name CustomEffectsHeroRemoval
extends RefCounted
## HERO batch (hero97 plan), removal and damage slice, ids 3664-3682.
## Batch 1: 3666 Evil HERO Lightning Golem (destroy 1 monster on the field, once per turn) and
## 3675 Treacherous Trap Hole (no Trap in your GY: destroy 2 monsters on the field).

const IDS: Array[int] = [3666, 3670, 3675]


static func handles(cid: int) -> bool:
	return cid in IDS


## 3675: "If you have no Trap Cards in your Graveyard" reads the GY piles of its controller.
static func _traps_in_gy(duel, p: int) -> int:
	var n: int = 0
	var count: int = CustomDuelOps.pile_count(duel, p, CustomDuelOps.LOC_GRAVE)
	for i in count:
		var idx: int = CustomDuelOps.pile_idx(duel, p, CustomDuelOps.LOC_GRAVE, i)
		if idx != 0 and CustomDuelOps.is_trap(duel, idx):
			n += 1
	return n


static func can_activate(duel, p: int, cid: int, loc: int, z: int, _ctx: Dictionary) -> bool:
	p &= 1
	match cid:
		3666:
			# Once per turn: "target 1 monster on the field", either side.
			return CustomDuelOps.can_opt(duel, p, cid, z) and CustomDuelOps.count_total_monsters_on_field(duel) > 0
		3675:
			return loc == CustomDuelOps.LOC_FIELD_ST and _traps_in_gy(duel, p) == 0 \
					and CustomDuelOps.count_total_monsters_on_field(duel) >= 2
	return false


static func resolve(duel, p: int, cid: int, loc: int, z: int, _ctx: Dictionary) -> void:
	p &= 1
	match cid:
		3666:
			CustomDuelOps.mark_opt(duel, p, cid, z)
			CustomDuelOps.choose_zone_then(duel, p, func(d, pl, zz, idx) -> bool:
				return zz < 5 and idx != 0 and CustomDuelOps.is_face_up(d, pl, zz), false, false, func(pick: Dictionary) -> void:
					CustomDuelOps.destroy_zone(duel, int(pick["p"]), int(pick["z"])),
				CustomDuelOps.lang_text("غولم البرق: اختر الوحش الذي تدمّره", "Golem de Rayo: elige el monstruo que destruyes", "Lightning Golem: choose the monster to destroy"))
		3675:
			CustomDuelOps.choose_zone_then(duel, p, func(d, pl, zz, idx) -> bool:
				return zz < 5 and idx != 0 and CustomDuelOps.is_face_up(d, pl, zz), false, false, func(first: Dictionary) -> void:
					var fp: int = int(first["p"])
					var fz: int = int(first["z"])
					CustomDuelOps.destroy_zone(duel, fp, fz)
					CustomDuelOps.choose_zone_then(duel, p, func(d2, pl2, zz2, idx2) -> bool:
						return zz2 < 5 and idx2 != 0 and CustomDuelOps.is_face_up(d2, pl2, zz2) and not (pl2 == fp and zz2 == fz), false, false, func(second: Dictionary) -> void:
							CustomDuelOps.destroy_zone(duel, int(second["p"]), int(second["z"])),
						CustomDuelOps.lang_text("حفرة الفخ: اختر الهدف الثاني", "Foso Trampa: elige el segundo objetivo", "Treacherous Trap Hole: choose the second monster")),
				CustomDuelOps.lang_text("حفرة الفخ: اختر الهدف الأول", "Foso Trampa: elige el primer objetivo", "Treacherous Trap Hole: choose the first monster"))


## 3670: "If this card attacks a Defense Position monster your opponent controls, before damage calculation:
## You can destroy that monster." The hook fires at the damage-calculation window, when the attack is already
## committed: the defender leaves the field before the damage is worked out, so the battle damage that would
## have followed never lands. Only this card as the attacker, only the opponent's side, only Defense Position.
static func on_damage_calc(duel, atk_p: int, atk_z: int, def_p: int, def_z: int) -> void:
	atk_p &= 1
	def_p &= 1
	if atk_z < 0 or atk_z >= 5 or def_z < 0 or def_z >= 5:
		return
	if CustomDuelOps.zone_id(duel, atk_p, atk_z) != 3670:
		return
	if def_p == atk_p:
		return
	if CustomDuelOps.is_atk_pos(duel, def_p, def_z):
		return
	# "You can destroy that monster": an optional effect, so the player is asked and Cancel is a real decline.
	var dz: int = def_z
	var dp: int = def_p
	CustomDuelOps.ask_optional(duel, atk_p, CustomDuelOps.lang_text(
			"الحارس الليلي: دمّر الوحش المدافع؟",
			"Guardián Nocturno: ¿destruir el monstruo en Defensa?",
			"Night Watchman: destroy the Defense Position monster?"),
			func() -> void: CustomDuelOps.destroy_zone(duel, dp, dz), Callable(), {})
