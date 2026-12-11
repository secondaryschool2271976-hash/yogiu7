## Engine capability probe for the "spirit" reader (see _probe_capabilities in duel_harness.gd).
##
## pP.spirit.Z asks CustomDuelOps.is_spirit_monster: the card in P's Monster Zone Z is a Spirit Message that
## Dark Sanctuary Special Summoned as a Normal Monster. The call lives here, not in duel_harness.gd, because a
## static call to a function the engine tree does not have is a parse error: this file then fails to load and
## the capability is reported ABSENT (BLOCKED-BY-ENGINE), instead of taking the whole harness down on a tree
## without the helper. A tree with the helper needs no change.
extends RefCounted


## The mark alone is not the claim. `sanct` can be armed on a zone that does not hold a Spirit Message: measured
## on a Joey cell that tried four placements in one turn, zones 1-3 kept their filler Traps and still carried the
## mark, so the old reader answered true for a filler. pP.spirit.Z means "this zone holds a Spirit Message that
## Dark Sanctuary summoned as a monster", which is what every cell asserting it means.
const SPIRIT_MESSAGES := [1541, 1542, 1543, 1544]


static func ask(duel, p: int, z: int) -> bool:
	if not CustomDuelOps.is_spirit_monster(duel, p, z):
		return false
	return CustomDuelOps.zone_id(duel, p, z) in SPIRIT_MESSAGES
