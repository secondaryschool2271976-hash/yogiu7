# Corpus ledger

Durable record of classes this corpus has produced, each with the line that detects
it. The point is that the next lane can grep for the class instead of rediscovering
it. One class per entry, newest first.

## Evidence written as a verdict (2026-12-08)

A plumbing probe - "does this act kind reach this card at all?" - committed with
expect fields attached. It is then indistinguishable from a claim: the harness scores
it RED forever, and the next lane reads it as a broken card and goes to fix the card.
Found on Kaiser Glider 3038 (zz_3038_2738, added in c757181e, whose own commit
message says "3038 sits in on_destroyed, so summon_trigger cannot reach it" - the
intent was in the message, never in the cell).

DETECTION, one line: a cell that carries `expect` while its act cannot reach the card
it names (no act at all, or an act kind whose handler has no branch for that card) is
either a claim or a probe pretending to be one - and the difference must live in the
cell (`record_only` + `record_reason`), never in the commit message that added it.

Two shapes this takes, both seen tonight:
- an absent act with expects and no declaration: fixed by `allow_no_act` (declared,
  prints its route), not by inferring intent from the missing act;
- an act that reaches a handler which has no branch for the card: fixed by
  `record_only` + a `record_reason` that names the card's own printed text, or by
  rewriting the cell to the effect the card does print.

## The instrument charged a true claim (2026-12-08)

c16_2902's two controls asserted a board number with no act by design and were
charged NO EXPECTATION REGISTERED + an undeclared guard on every run. The mislabel
erred in the SAFE direction (a true claim read RED, never a false claim read GREEN).
Detection: a cell whose verdict changes only when a route key is declared, with no
change to the board.
