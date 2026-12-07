# Fusion Gate (1547): the card itself offers Activate, measured 2026-12-07

Build line measured: `origin/next-build-94-chatpanel` at `e393845`. Fix branch: `fgate-b94-measured`
(`7de03eb`, `329b505`, `ef56d52`).

## The two entry points

Fusion Gate's fusion is offered on the Fusion deck pile (loc 12) and, since this change, on the card
itself (loc 10). The pile mask was the only one for a long time, which is why a player with the Gate
face up saw nothing on the card: no opponent can tap a pile, and nobody looks there.

`f5710d0` (duel_port_m.gd) decides both. loc 12 builds a descriptor with `f401ad0(0x60b)` and asks
`f552e00` whether a recipe exists, then ORs `0x200`. loc 10 used to be one line, `mask |
f570e50(owner, 5, index)`, and `f570e50` is the generic face-up spell mask, which returns 0 for this
card. The fix runs the same `f552e00` test at loc 10 and ORs `8`, so the Activate is offered only when
there is a fusion to make.

Difference worth remembering: loc 10 reads the effect id off the card (`effect_card_id(index)`), loc 12
has no card there and synthesises the same id into a descriptor. Both feed the same recipe test, which
is why the two masks agree about when a fusion exists.

## Measurements (Core engine, duel harness)

Board: Gate face up in the field zone, 2555 + 2557 in hand, 2559 in the fusion deck.

| board | loc 10 | loc 12 |
| --- | --- | --- |
| before the fix | 0x0 | 0x200 |
| after the fix | 0x8 | 0x200 |
| no recipe in hand | 0x0 | 0x0 |
| battle phase | 0x0 | 0x0 |

Route through the card: Activate at loc 10 (action 1 through `f53a400`, returns 1) starts the fusion,
the two materials are tapped, and it resolves to zone 0 = 2559 Flame Wingman @2100, banish =
[2555, 2557], Graveyard empty. So the card's own activation does route effect id `0x60b` to
`f5703c0`; no second entry point was needed.

Cells: `fgate_gate_activate.json` (3, all green), `fusion_gate_mask.json` (4 of 4),
`fgate_player_route.json` (6 of 6).

## The trap: Mystical Sheep #2 is not a substitute

An earlier attempt added `0x119` (Mystical Sheep #2, card 281) to the substitute list at `f563b40`
because the list holds `0x281`, which reads like card 281 and is actually card 641, Mystical Sheep #1.
The change made the board offer the fusion and was still wrong: Mystical Sheep #2 is a vanilla monster
("A monstrous sheep with a long tail for hypnotizing enemies") in `data/common/db/cards.json`, in the
raw `card_desceng.bin` (the substitute clause appears there exactly four times), and in the Arabic
cache. The Joey engine has its own substitute table, `duel/joey/joey_port_a.gd:182-184`, holding the
same four ids. Four substitutes exist in this game: 108, 257, 268, 641. One card off the list carries
the clause in `extra_cards.json`: 2596 King of the Swamp, implementation unmeasured.

Consequence for players: a hand of Mystical Sheep #2, Harpie's Brother and Baby Dragon cannot fuse
Thousand Dragon, because Thousand Dragon needs Time Wizard plus Baby Dragon. That board is correct as
it stands and is recorded as such in `fgate_player_route.json`.

## Not done

Joey's material pick stalls instrument-side: `joey_presentation_adapter.gd:1005` refuses custom prompts
when Godot runs headless, so the harness never answers the pick. The online host mirror is unmeasured;
the lead is `_k_fusion_consume` (duel_port_k.gd:621), which calls `CustomDuelOps.banish_from_pile`
locally for `0x60b` while `issue()` is a no-op in network mode, so the host would banish and the peer
would never be told.
