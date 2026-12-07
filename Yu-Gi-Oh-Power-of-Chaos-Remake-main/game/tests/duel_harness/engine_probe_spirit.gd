## Engine capability probe for the "spirit" reader (see _probe_capabilities in duel_harness.gd).
##
## pP.spirit.Z asks CustomDuelOps.is_spirit_monster: the card in P's Monster Zone Z is a Spirit Message that
## Dark Sanctuary Special Summoned as a Normal Monster. The call lives here, not in duel_harness.gd, because a
## static call to a function the engine tree does not have is a parse error: this file then fails to load and
## the capability is reported ABSENT (BLOCKED-BY-ENGINE), instead of taking the whole harness down on a tree
## without the helper. A tree with the helper needs no change.
extends RefCounted


static func ask(duel, p: int, z: int) -> bool:
	return CustomDuelOps.is_spirit_monster(duel, p, z)
