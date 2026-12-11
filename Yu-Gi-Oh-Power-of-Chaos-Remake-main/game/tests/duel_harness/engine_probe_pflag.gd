## Engine capability probe for the "pflag" reader (see _probe_capabilities in duel_harness.gd).
##
## pP.pflag.NAME reads CustomDuelOps.pflags(duel, P)[NAME], the per-player custom-flag dictionary every
## once-per-turn limit in this port is written to (set_pflag_net). The accessor takes the flag name as a plain
## string, so ANY flag can be read by name - there is no hard-coded allow-list here on purpose.
##
## The call lives in this file, not in duel_harness.gd, because a static call to a function the engine tree does
## not have is a parse error: this file then fails to load and the capability is reported ABSENT
## (BLOCKED-BY-ENGINE) instead of taking the whole harness down on a tree without the helper. A tree with the
## helper needs no change.
extends RefCounted


## {"known": bool, "value": Variant}. known=false means the flag has never been written this duel, which is a real
## state (a once-per-turn flag before its action) and is NOT the same as an unreadable reader - that is the probe
## failing to load, which _probe_capabilities reports as the absent capability.
static func ask(duel, p: int, key: String) -> Dictionary:
	var pf: Dictionary = CustomDuelOps.pflags(duel, p)
	return {"known": pf.has(key), "value": pf.get(key, 0)}
