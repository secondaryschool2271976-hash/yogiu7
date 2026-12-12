class_name DuelCpuPolicy
extends RefCounted
## What the offline opponent decides in an answer window, and why.
##
## The ported trap scan (duel_port_l.gd, state 200) activated the FIRST legal trap in zone order, so a
## Draining Shield in zone 5 was spent while a Mirror Force sat in zone 6 and the attacker lived. It had
## no way to prefer one: the port asks f57f090 whether a card wants to activate at all, never which of
## two legal cards is better.
##
## This file answers that question with numbers instead of an order. The scan scores every legal
## candidate and takes the best; equal scores keep the port's zone order, so a board whose cards are not
## in the table below answers exactly as it did before. Adding a card here can sharpen a choice; it can
## never silently remove one.

## Score of a card this file knows nothing about. Low enough that any recognised answer beats it,
## high enough that an unknown trap is still used instead of being held forever.
const NEUTRAL := 100

const CLASS_NEUTRAL := 0
const CLASS_LP_GAIN := 1
const CLASS_NEGATE_ATTACK := 2
const CLASS_DESTROY_ATTACKER := 3
const CLASS_DESTROY_ATTACKERS := 4

## Card id -> what the card does when it answers an attack. Ids are the pack's own (native ids below
## 2500, custom ids from 2500). Each entry is a printed clause, not a preference:
##   1056 Mirror Force - "When an opponent's monster declares an attack: Destroy all your opponent's
##        Attack Position monsters."
##   2553 Draining Shield - "Negate the attack, and if you do, gain LP equal to that monster's ATK."
const EFFECT_CLASS := {
	1056: CLASS_DESTROY_ATTACKERS,
	2553: CLASS_LP_GAIN,
}


## Total ATK of the monsters `p`'s opponent has in Attack Position - what a removal trap answers.
static func attacking_power(duel, p: int) -> int:
	var total := 0
	var other: int = (~p) & 1
	for z in 5:
		var idx: int = int(duel.m.u16(DuelMem.zone(other, z))) & 0xfff
		if idx == 0:
			continue
		if not bool(CustomDuelOps.is_atk_pos(duel, other, z)):
			continue
		total += int(CustomDuelOps.eff_atk(duel, other, z))
	return total


## LP the card itself asks for before it can be used (0 when it is free).
static func card_cost(duel, p: int, index: int) -> int:
	var cost: int = int(duel.f551230(p & 1, index))
	return cost if cost > 0 else 0


## Score for a face-down trap the CPU may activate in an answer window. Higher is better.
static func trap_score(duel, p: int, z: int, index: int) -> int:
	var cid: int = int(duel.cards.id_of(index)) & 0xffff
	var cls: int = int(EFFECT_CLASS.get(cid, CLASS_NEUTRAL))
	var threat: int = attacking_power(duel, p)
	var value := NEUTRAL
	match cls:
		CLASS_DESTROY_ATTACKERS:
			# Removing every attacker is worth the whole swing, not just the damage it saves.
			value = 4000 + threat
		CLASS_DESTROY_ATTACKER:
			value = 3000 + threat
		CLASS_NEGATE_ATTACK:
			# The monster survives to swing again next turn: only the damage is answered.
			value = 2000 + threat / 2
		CLASS_LP_GAIN:
			# Life points do not remove a body, so the same swing is worth less than a kill.
			value = 1000 + threat / 4
		_:
			value = NEUTRAL
	# A card that charges life points for its own activation has to beat the free answer to be worth it.
	var cost: int = card_cost(duel, p, index)
	if cost > 0:
		value -= cost / 2
	return maxi(0, value)
