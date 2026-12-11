# The kitab family (Book of ...), measured against the printed Arabic text

Tree: build-100 tip `fdfdd6a6` (0.1.0-Abdo.115 line) | harness md5 `a1d935b4dbafd37af2311f3913b52c5c`, 13359 lines
Engine: Godot 4.7.2 stable linux | data `/tmp/pckdata/data` (pack from the repo README's MediaFire link; yugi_image.bin md5 `e7c4a51257d1382cf6342e4c1aae3e8d`)
Run mode: `xvfb-run -a`, **no `--headless`** (headless makes `_local_human_awaiting_pick` false, so every pick silently takes its automatic branch)
Cells: `kitab_family_spells.json` (10 cells, yugi + kaiba), `kitab_family_spells_joey.json` (2 cells, joey)

## Why this family was the first stop

The user reported on 2026-12-03 (voice, anchor telegram 8877532662 / 51358380) that some Spell cards do
not work, naming the card he calls كتاب سحر التنظيم, and separately that every Spell whose name starts with
كتاب (Book of ...) does not work at all. There are five such cards in the custom pack, four Spells and one Trap.

| id | Arabic name | English name | printed text (Arabic, abridged) |
|---|---|---|---|
| 2520 | كتاب القمر | Book of Moon | target 1 face-up monster on the field; change it to face-down Defense Position |
| 2793 | كتاب الحياة | Book of Life | target 1 Zombie in your GY and 1 monster in your opponent's GY; Special Summon the first, banish the second |
| 2830 | كتاب الشمس | Book of Taiyou | flip 1 face-down monster on the field face-up in Attack Position |
| 2917 | كتاب السحر المخفي | Hidden Spellbook (Trap) | during your turn: target 2 Spells in your GY; shuffle those targets into the Deck |
| 2984 | كتاب سحر التنظيم | Spellbook Organization | look at the top 3 cards of your Deck, then return them to the top in any order |

## What he was looking at, and why the report was right on the day

At the commit in force on 2026-12-03 (`1ad1ddf1`, build 0.1.0-Abdo.75) the 2984 handler was a stub:

```
2984: # Spellbook Organization
    return true
```

That card did nothing at all when it resolved. The implementation landed after his report, in
`3cc71e36` ("kitab run12 ... 2984 Spellbook Organization implementation", version 0.1.0-Abdo.76), and the
rest of the family came in with the kitab runs around it (`43eaaf5a` run11, `26172d7f` fix(2793)).

## Measured on this tree

Every cell answers a real list window (display X11); each card carries a CONTROL that declares the pick the
old automatic chooser would have made and must fail.

| card | yugi | kaiba | joey | cell |
|---|---|---|---|---|
| 2520 Book of Moon | GREEN | GREEN | GREEN | the player's own face-up monster goes face-down DEF, the opponent's Blue-Eyes is untouched; control (Blue-Eyes flipped) RED |
| 2793 Book of Life | GREEN | GREEN | untested | the picked Zombie (2941) is the one Special Summoned, 2678 stays in the GY, the opponent's 2000 is banished; control (2678 summoned) RED |
| 2830 Book of Taiyou | GREEN | GREEN | GREEN | the opponent's face-down monster flips face-up Attack; control (own monster flipped) RED |
| 2917 Hidden Spellbook | GREEN | GREEN | untested | two picked Spells leave the GY for the Deck, the third stays; control (one returned) RED |
| 2984 Spellbook Organization | GREEN | GREEN | untested | the card named as top lands on top (81 moves to deck index 1); control (81 stays on top) RED |

Yugi run: 10 cells, 0 failed, 5 controls caught. Kaiba run: 10 cells, 0 failed, 5 controls caught.
Joey run: 2 cells, both GREEN (`jfield` needs the card declared in `hand` as well, and cells run at ~27s each on that engine).

## What this does and does not prove

- Proves: on build-100, on the Core engine (yugi and kaiba) and on the Joey engine, each of these cards asks
  the player with a real per-candidate list and applies the printed effect to the board.
- Does not prove: the phone. The list window's rendering, the touch target and the client's own activation
  menu are outside this harness. A card that measures green here can still be unplayable in the APK.
- The five ids are the ones whose **Arabic** name starts with كتاب. Book of Secret Arts (322) is a base-pack
  card with no custom effect and is not in this family.

## The Spell census, for the next pass

`choose_pile_card` at effect time, in `custom_effects_spells.gd`'s `resolve`: 6 sites (2547 Dimension Fusion,
2577 Fallen Paradise, 2610 Millennium Revelation, 2656 Fang of Critias, 2659 The True Name, 2873 Dark
Designator). None of them picks for the player: 2577, 2610, 2656 and 2659 use it as a feasibility probe and
then ask with `choose_pile_then`; 2547 summons every banished monster so there is no choice; 2873 picks from
the opponent's Deck for the opponent. The 141 figure in the census is carried by the monster trigger functions
(`on_summon_or_flip` 21, `on_destroyed` 15, `on_battle_damage` 5), not by Spells.

## Second batch: the five Spells whose resolve is a bare `return true`

The parent lane's rule is that a handler which returns true and does nothing is the 2984-on-.75 defect. For
these five it is not: each is a continuous or Field Spell whose resolution has nothing to do, and the printed
behaviour lives in a hook (`on_standby_tick`, `on_end_phase`, `on_continuous_enforce`) or in
`CustomCardEffects.can_attack_target`. Cells: `continuous_spells_5.json`, 8 cells, 4 controls, all GREEN on
yugi under xvfb.

| id | name | where the printed behaviour actually is | cell |
|---|---|---|---|
| 2604 | Marshmallon Glasses | `custom_card_effects.gd:1384-1470` inside `can_attack_target` | with 2603 Marshmallon + 2000 out, `p1.cantgt.0.0.0` true (may attack Marshmallon) and `p1.cantgt.0.0.1` false; without 2604 on the field the second becomes true (control RED) |
| 2788 | Spiritual Energy Settle Machine | `on_end_phase`: discard 1 from hand, else destroy itself | survives the EP tick with a card to discard; destroyed with an empty hand (control RED) |
| 2838 | Mirage of Nightmare | `on_standby_tick`, owner during the opponent's Standby | draws to 4 (81 arrives from the top); in the GY it draws nothing (control RED) |
| 2948 | Senri Eye | `on_standby_tick`, optional 100 LP | 7800 after two own-Standby passes (the setup pass plus one tick, 100 each); answering no twice pays nothing (control RED) |
| 3610 | Dark Sanctuary | hooks + the `sanct_place` act | NOT MEASURED by this lane |

### Fixture notes that cost a run each

- `clear_hand` is a PLAYER INDEX (`int(sc["clear_hand"])`), so `true` clears the opponent's hand, not yours. Use `0`.
- A prompt cell on `standby_tick` sees TWO passes (the scenario setup already runs one). Declare one answer per pass or the pump reports a dialog with no declared answer.
- `choose_zone_then` and `ask_pick` cannot open anything under `--headless`; `_local_human_awaiting_pick` returns false for a headless display and the effect takes its automatic branch. Any cell whose claim is "the player was asked" needs `xvfb-run -a` with no `--headless`.

## 1532 Skull Lair under a display: the window opens

Measured 2026-12-08 on the same tree, `skull_lair_1532.json`, 2 cells, xvfb, display X11.

Skull Lair's target window is a custom `choose_zone_then` (`custom_effects_spells.gd:793`; 1532 is in
`NATIVE_OVERRIDES`), so a headless run cannot open it. Under a display it opens: the picker listed
`["Opticlops (opponent's) ATK 1800", "Zombie Tiger (yours) ATK 1400"]`, row 1 destroyed Zombie Tiger, and the
Level cost asked three more times, once per GY monster banished (Molten Zombie, Avian, Marshmallow were the
three taken; Gravekeeper's Spy stayed). Final board: `p0.field.1` empty, `p1.field.0` still 2708,
`p0.banish` = the three picked. CONTROL with row 0 (the opponent's Opticlops) leaves my monster alive and the
control reads RED, as it must.

So the earlier lane's two PUMP GAPs on 1532 were a headless run, not a card defect. No code change.
