## Engine capability probe for the "tribreq" reader (see _probe_capabilities in duel_harness.gd).
##
## pP.tribreq:<card id> asks CustomCardEffects.normal_tribute_requirement_state: the Tribute count the engine will
## demand for a Normal Summon of that card on the current board, which is a fact about the board and not only about
## the card. The call lives here, not in duel_harness.gd, because a static call to a function the engine tree does
## not have is a parse error: this file then fails to load and the capability is reported ABSENT (BLOCKED-BY-ENGINE)
## instead of taking the whole harness down on a tree without the helper.
extends RefCounted


static func ask(duel, p: int, cid: int) -> int:
	return int(CustomCardEffects.normal_tribute_requirement_state(duel, p, cid))
