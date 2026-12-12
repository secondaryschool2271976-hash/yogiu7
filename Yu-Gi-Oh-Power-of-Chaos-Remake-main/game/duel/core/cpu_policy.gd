class_name CpuPolicy
extends RefCounted
## CPU POLICY. No original function stands behind this file: it is the layer that lets the offline CPU
## compare the candidates its ported gates already accepted, instead of taking the first one it meets.
##
## Why it exists. Three places in the ported AI decide a card and all three answer "first wins":
##   FUN_00581e40 (duel_port_o.gd) walks the hand in slot order and returns on the first card its allowlist
##     accepts, so hand order is the whole decision;
##   FUN_00580940 (duel_port_o.gd) walks hardcoded id tables in table order and returns on the first id that
##     fires, so a property of the table decides, not the board;
##   the response scan (duel_port_l.gd, state 200) takes the first legal Trap in zone order 5..9.
##
## What this file does NOT do. It never widens legality. Every caller keeps its own gate exactly as the
## original wrote it, and only ranks candidates that gate already accepted, so no card becomes playable
## because the policy likes it. A class the walk never names (a Spell whose id is in no table) stays
## unplayable here too: that is a coverage question, not an ordering one, and it is not this file's job.
##
## One discriminating term, deliberately. Liveness is the only thing that separates two candidates today,
## so a hand whose cards are all live keeps the port's own answer (the lowest hand slot) and this patch
## changes nothing on a board where nothing was wrong. Richer terms - threat value, cost, which threat a
## card answers - need a per-card value the engine does not carry, and belong in a later step with their
## own measurement, not in the same commit as the first one.

## Can this card be activated at all, in the state the duel is in now? The two global gates the engine
## itself reads, plus the activation cost it charges. True means "worth a zone"; false means "a zone spent
## on a card that cannot fire".
static func hand_set_is_live(duel, p: int, index: int) -> bool:
	var kind: int = duel.ctype(index)
	# f57f090 (:673) and f580370 (:459) both refuse a Trap while bit 0x40 of 0xa133ec is up (raised by Jinzo 751
	# and Royal Decree 1033 in f56a9e0) and a Spell while bit 0x20 is up. FUN_00581e40 never read either bit, so
	# the CPU spent its only free zone on a Trap that its own activation gate would then refuse.
	if kind == 0x15 and (duel.m.u8(0xa133ec) & 0x40) != 0:
		return false
	if kind == 0x16 and (duel.m.u8(0xa133ec) & 0x20) != 0:
		return false
	# f551230 is the cost the engine charges to activate; f57f090 refuses on the same comparison.
	if duel.f551230(p, index) >= duel.m.u16(0xa12698):
		return false
	return true

## How much a card is worth SETTING from hand during the CPU's own main phase, higher is better.
## Zero means "legal to set, worth nothing on this board"; a caller that finds nothing better still sets it,
## which is exactly what the port did with it before.
static func hand_set_value(duel, p: int, index: int) -> int:
	return 1 if hand_set_is_live(duel, p, index) else 0
