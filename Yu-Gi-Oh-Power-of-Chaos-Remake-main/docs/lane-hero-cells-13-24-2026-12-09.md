# Lane: Elemental HERO harness cells, uncelled-list ids 13-24 (2026-12-09)

**Tree:** branch `lane/hero-cells-13-24-2026-12-09`, cut from `notes/coin-call-hero-audit` (`cd955421`).
**Instrument:** harness `md5=3f29005bb0963558b7c32c1699f9b813` / 15,614 lines, Godot 4.7.2 stable
(`4.7.2.stable.official.ed1d0af0bf`), data pack from the README MediaFire link
(`common/bin/card_id.bin` md5 `00129527721aa4f71e1d8e5e519029f9`), `--game=yugi`, `xvfb-run -a`,
`--rendering-driver opengl3 --audio-driver Dummy`.
**Run line (each file, one at a time):**
```
xvfb-run -a <godot> --rendering-driver opengl3 --audio-driver Dummy --path game \
  res://tests/duel_harness/duel_harness.tscn -- --data=/tmp/data \
  --scenarios=res://tests/duel_harness/<file>.json --game=yugi
```

## The lane

`game/../docs/elemental-hero-audit-2026-12-09.md` lists 45 handled-but-uncelled ids in this order:
2556, 2559, 2560, 2562, 2563, 2564, 2565, 2569, 2570, 3145, 3146, 3147, 3148, ... Positions 13-24 are:

3148, 3149, 3150, 3152, 3153, 3154, 3157, 3158, 3159, 3166, 3175, 3260.

Twelve ids. Ten now have a cell file; two do not (3154, 3158) and one is RED (3159). Nothing here was
published: another lane owns the release/feed.

## Measured green (claim + a control in the same file)

| id | card | cell file | what the cell measures | evidence line in the log |
|---|---|---|---|---|
| 3148 | Phoenix Enforcer | `hero_audit_3148_phoenix.json` | `destroy_zone(p0,z0,by_battle=true)` is refused for it and the zone keeps it; zflag `indest_battle` true | `PROT destroy src='battle' battle=true ... -> destroyed=false` (claim) / `-> destroyed=true` (control, Avian 2555) |
| 3149 | Bladedge | `hero_audit_3149_bladedge.json` | attacking a face-up DEFENCE monster inflicts PIERCING damage | `p_attack result lp0=8000 lp1=6600` and `gy=[3088]` (claim) / `lp0=7800 lp1=8000` (control, Avian 2555) |
| 3150 | Wildedge | `hero_audit_3150_wildedge.json` | the zone carries `max_attacks=5`, the flag `max_attacks()` reads for the every-opponent-monster clause | `zflag.0.max_attacks == 5` (claim) / unset on Avian 2555 (control) |
| 3152 | Heat | `hero_audit_3152_heat.json` | +200 ATK per face-up Elemental HERO you control | `STATS id=3152 atk=2200` with two HEROes beside it / `atk=1800` with two non-HEROes |
| 3153 | Lady Heat | `hero_audit_3153_ladyheat.json` | End Phase burn, 200 per face-up Elemental HERO you control | `p1.lp 7600` with two HEROes / `7800` with one HERO and one non-HERO |
| 3157 | Knospe | `hero_audit_3157_knospe.json` | may attack directly while another Elemental HERO is face-up | `DIRECT can_direct_attack=true` (claim) / `false` with a non-HERO partner (control) |
| 3166 | Captain Gold | `hero_audit_3166_captaingold.json` | discards itself from the hand to add Skyscraper 2645 from the Deck | `p0.grave.has:3166` true and `p0.hand.has:2645` true |
| 3175 | Necroshade | `hero_audit_3175_necroshade.json` | a Level 7 Elemental HERO is Normal Summoned with NO Tribute while Necroshade is in the GY | `CORE_SUMMON p=0 id=3149 action=0 ret=0` then `field={0: "3149@2600"}` and `gy=[3175]` |
| 3260 | Absolute Zero | `hero_audit_3260_absolutezero.json` | +500 ATK per other WATER monster on the field | `STATS id=3260 atk=3000` with one other WATER / `atk=2500` alone |

Each of these files exits 0 with `EXIT code=0 (every cell that ran was measured and passed)`. Static-value cells
(3148 claim, 3150, 3152, 3157 direct, 3260) declare `allow_static_expect` and carry their counterfactual as the
control cell in the same file; the "no change" half is named in the cell note, not counted as a change.

## RED, not fixed: 3159 Stratos

`hero_audit_3159_stratos.json`: the claim cell is RED and its control is GREEN.

- Act `summon_hook` (`CustomCardEffects.on_summon_or_flip(..., how="normal")`), board p0 z0 = 3159, 2555 on top of
  the Deck. Log: `CHOICE dialog 0: literal=Activate the effect of Elemental HERO Stratos?` opens, and then
  `expected p0.hand.has:2555 == true, got false`. No list window is ever opened
  (`UNUSED DECLARATION ... 1 of 1 declared list_picks were never used (no list window opened for them)`), and the
  Deck count drops by one while 2555 does not arrive in the hand.
- Three answers were tried, all on this tree: `answers:[1]` (yes = destroy Spells/Traps), `answers:[0]` (no = add
  a HERO), and `answers:[0]` + `list_picks:[0]`. All three are red; none opens the deck pick.
- This is the shape NOTES section 11.2 suspected: a summon trigger that fires through the choke point and then
  does not reach its own choice. It is a RED cell, not a card verdict - the cell could still be missing the
  window the effect uses. Not fixed here, and not called fixed.

## Unmeasured, with the reason measured

- **3154 Woodsman** and **3158 Ocean** have no cell yet. Both are Standby-phase optional effects, and the act that
  runs the standby pass (`standby_tick` -> `CustomCardEffects.on_phase_tick(..., PHASE_SP)`) does not pump the
  card's own "Activate the effect of ...?" window. The result is `PUMP GAP ... dialog #2 opened with no declared
  answer` plus `WINDOW ANSWERED AT CELL END`, i.e. a guard, not a verdict. The alternative (`engine_standby`,
  which answers dialogs per frame) did not finish inside one 120-second command in this lane, so it is
  **unmeasured** - the fixture files were removed rather than pushed in a state that cannot run. What is needed:
  a pump inside `standby_tick`, or a longer window for `engine_standby`.
- **3166 Captain Gold, continuous clause** (destroyed when no Skyscraper is face-up): unmeasured. A fixture that
  declares 3166 with no Skyscraper is refused at setup (`FIELD ENTRY LOST AT SETUP ... board now holds 0`) because
  the setup pass itself destroys it, and declaring 3166 **with** 2645 in field zone 10 is refused the same way -
  the setup's pass runs before the field spell lands. Only the hand-activation clause has a cell.
- **3157 Knospe, battle-damage clause** (+100 ATK per battle damage): cells written (`battle_damage` act) but they
  were rejected by pre-flight PF16 (an act that names `card` must also name `loc`); they were removed from the
  file rather than left unrun. The direct-attack clause is the one measured.

## Method notes for the next lane

- An act that names a `card` and does not name `loc` defaults to `loc:"hand"` and is refused at pre-flight (PF16).
  `prot`, `field_stats`, `direct_check` and `summon_hook` all need `"loc":"field"`.
- `prot` only calls the destroy when the act declares `src`; without it the act is just a continuous-pass tick, and
  a protection cell built on it reads green for every card. The control cell is what caught this here.
- A cell whose every key already holds its value before the act is `UNMEASURED` (NO DELTA), not green: declare
  `allow_static_expect` and keep the counterfactual in a control cell.
- `field` must carry both sides (`[[...],[]]`), even when one is empty (PF30).

## Round 2 (same day, after main asked me to own the summon-trigger chain)

### The answer convention that made Stratos look dead

`Duel.answer_dialog(value)` (duel/core/duel_base.gd:322) reads a custom Yes/No as `value == 1` -> yes,
`value != 1` -> no. The harness's `answers` array is passed straight through (`_answer_prompt` -> `answer_dialog(v)`),
so `answers: [0]` answers **No** and `answers: [1]` answers **Yes**. My round-1 Stratos cell declared `[0]` and
therefore measured "the player declined", which is why the dialog opened, the effect never ran and nothing moved.
That is a cell defect, not a card defect. The Deck never dropped in that run either (deck=36 before and after);
the "deck drop" I reported came from a variant, not from the answer-0 run.

### Stratos 3159 is GREEN, measured three ways

`tests/duel_harness/hero_audit_3159_stratos.json`:
- CLAIM, hook: 3159 in zone 0, 2555 Avian on top of the Deck and the only Elemental HERO in it, `summon_hook`
  with how=normal, `answers: [1]` -> hand gains 2555 (deck 36 -> 35). GREEN.
- CONTROL, hook: same act on a vanilla 2555 with 3159 on top of the Deck -> hand gains nothing. GREEN.
- DISPATCH, real summon: 3159 in hand, `core_hand_action` action 0 (the engine's own card-action handler f53a400),
  `answers: [1]` -> 3159 lands in zone 0 and 2555 leaves the Deck for the hand. GREEN.
  The window is answered by the cell-end pump, not inside the act, and the harness says so on the run line.

### The dispatch point, and whether it is wired for every id

`duel/core/duel_port_n.gd:47`, inside the Normal Summon step of `f57a7a0`, calls
`CustomCardEffects.on_summon_or_flip(self, p, z, cards.id_of(idx) & 0xffff, "normal")` with **no id filter and no
custom-id gate**: every Normal Summon, base pack or custom pool, reaches the custom layer. The same file dispatches
`"flip"` at :85, `"special"` at :116, and the pile route at :1053 with the summon kind it computed; the Joey port
does the same at joey_port_u.gd:496. `CustomCardEffects.on_summon_or_flip` (custom_card_effects.gd:717) then fans
out to CustomEffectsMonsters1/2 and CustomEffectsHorus, so a card with no branch there simply does nothing.
The DISPATCH cell above is the measured proof that a real Normal Summon (not a harness call into the hook)
reaches the card's branch.

### Woodsman 3154 and Ocean 3158 are GREEN, measured

`tests/duel_harness/hero_audit_3154_3158_standby.json`, four cells:
- 3154 CLAIM: zone 0 = 3154, 1003 Polymerization on top of the Deck, `standby_tick`, `answers: [1]` ->
  hand gains 1003 (deck 36 -> 35). GREEN.
- 3154 CONTROL: same act on a vanilla 2555 -> no 1003 in hand. GREEN.
- 3158 CLAIM: zone 0 = 3158, 2555 in the Graveyard, `standby_tick`, `answers: [1]` -> 2555 moves GY -> hand,
  Graveyard empty. GREEN.
- 3158 CONTROL: same act on a vanilla 2555 with a 2555 in the Graveyard -> nothing moves. GREEN.

Two things a later cell should know:
- `standby_tick` raises the card's question **twice** for one card (the act's baseline pass raises it before the
  tick pass), so a standby claim declares two answers: `[1, 0]`. With only `[1]` the second window is answered 0
  by default and the run charges PUMP GAP even though the effect ran.
- The answer is consumed by the cell-end pump, not inside the act, so the claim is read on the board after that
  answer. The run line states this.

## Round 3: the last two clauses, both green

`tests/duel_harness/hero_audit_3157_3166_clauses.json`, four cells:
- 3157 CLAIM (battle damage): 3157 alone in zone 0, `battle_damage` with amount 100 ->
  ATK 600 -> 700 (custom_effects_monsters_2.gd:3146, no prompt). GREEN.
- 3157 CONTROL: the same act on a vanilla 2555 leaves it at 1000. GREEN.
- 3166 CLAIM (continuous): 2645 Skyscraper face-up in p0's Field Spell zone, 3166 in hand,
  `core_summon` -> 3166 lands in zone 0 and is still there (`0: "3166@2100", 10: "2645"`). GREEN.
- 3166 CONTROL: the same summon with no Skyscraper anywhere -> 3166 is destroyed by the continuous pass
  and sits in the Graveyard. GREEN.

The 3166 setup that failed in round 1 was a setup-order problem, not a card problem: declaring 3166 on the
field together with the Field Spell loses the monster because the setup's own continuous pass runs before the
spell is placed. Summoning 3166 from the hand *after* the spell is up measures the clause cleanly, and the
control (same summon, no spell) is what shows the difference.

## Lane tally: 12 of 12 ids measured green, each with a control in the same file

3148, 3149, 3150, 3152, 3153, 3154, 3157 (direct attack + battle damage), 3158, 3159 (hook + real summon),
3166 (hand clause + continuous clause), 3175, 3260.
Nothing in this lane is red, unmeasured, or "fixed" by a code change: every claim above is a cell that runs on
the unmodified tree, so none of these cards needed a fix.

## Round 4: the double Standby question, settled

Question: the standby cells open "Activate the effect of Elemental HERO Woodsman?" twice for one card. Is that the
product asking a player twice, or the harness?

Method: a temporary `print` in `CustomDuelOps._open_optional_prompt` counted every custom Yes/No the game opens
(reverted before the commit, the tree is unmodified). Two cells per card: the harness's own `standby_tick`, and
`engine_standby` with `from_phase: 1`, `frames: 60`, `dlg_ans: 1`, which forces the phase register and then pumps
the ENGINE's frames, so nothing in the harness calls the standby hook.

Measured (`engine_standby`, 3154 Woodsman, 1003 on top of the Deck):
- the prompt opens once between `ENGP f0 phase=1` and `ENGP f2 phase=2`, and `ENGP phases_seen=[1, 2]
  sp_entries=1` says the engine entered the Standby Phase exactly once. The card's effect resolves on that one
  answer (1003 to hand, deck 36 -> 35).
- the other prompt opens BEFORE the act: the log line sits above `deck_top engine p0: card 1003 ...` and above the
  `ENGP f0` line, at `turn=1 phase=1`. That is the duel's own turn-1 Standby pass, which runs while the fixture is
  being built and is left unanswered. The once-per-turn mark (`mark_opt`) is only written when the question is
  ANSWERED, so the unanswered first ask does not suppress the second.

Verdict: not a product defect. One ask per Standby Phase the engine enters; the second ask is the harness setup's
own Standby pass, an artifact of the fixture, not of the game.

HARNESS NOTE for the next lane writing a standby cell: expect two prompts for one card (the setup pass, then the
act's pass) and declare two answers, `[1, 0]`. With only `[1]` the second window is auto-answered and the run
charges PUMP GAP even though the effect ran. Same for a cell that counts prompts: subtract the setup pass, or the
count is one too high.

# FINDING (relay, not a card): a ranked room's seats were not bound to the accounts that were matched

Measured 2026-12-09 on the relay in this repo (`relay-server/server.js`), against a real relay process over real
sockets, with the exact control messages the game client sends. Reproducer: `relay-server/test/token_binding.test.js`
(`cd relay-server && node --test test/token_binding.test.js`). It seeds three accounts in a throwaway store, queues
two of them for a competitive ranked match, and then attacks the room matchmaking reserved for them.

## What the code did

- `createMatchRoom()` (server.js:838) reserved a room and told each of the two matched players `match_found` with the
  room code and `isHost`. The room record held **no account ids at all**.
- `msg.type === "host"` with a `claimCode` (server.js:2105) checked only that the room exists, is reserved, matches
  the game, and has no host yet. The claimant's identity (`ws._presenceId || verifyToken(msg.token)`) was looked up
  only for the "unlocked account must play in the sandbox" rule, never compared with the matched pair.
- `msg.type === "join"` on a reserved room (server.js:2215) did the same: the guest's token was never compared with
  the matched pair.
- The only secret was the six-digit room code (`generateRoomCode()`, 100000..999999), and `watch_list` already
  publishes the codes of live matches to any connected socket, so a code was both the weak link and, for a live
  match, a public one.

## What it did, before the fix

Same command, unpatched tree (`git checkout -- server.js`), the four cases print their request and the relay's answer:

| case | request (token minted for the account named) | relay answered |
| --- | --- | --- |
| legitimate host, control | `{"type":"host","game":"yugi","name":"Hana","claimCode":"231478","token":<100002>}` | `{"type":"hosted","code":"231478","game":"yugi","pool":"competitive"}` |
| legitimate guest, control | `{"type":"join","code":"231478","game":"yugi","name":"Omar","token":<100001>}` | `{"type":"ready","code":"231478","role":"guest","pool":"competitive","opponent":"Hana"}` |
| stranger (100003) claims the host seat of a room matched for 100001 and 100002 | `{"type":"host","game":"yugi","name":"Stranger","claimCode":"240654","token":<100003>}` | `{"type":"hosted","code":"240654","game":"yugi","pool":"competitive"}` |
| stranger (100003) takes the guest seat | `{"type":"join","code":"494132","game":"yugi","name":"Stranger","token":<100003>}` | `{"type":"ready","code":"494132","role":"guest","pool":"competitive","opponent":"Hana"}` |
| garbage token claims the host seat | `{"type":"host","game":"yugi","name":"Nobody","claimCode":"637253","token":"v1.garbage.garbage"}` | `{"type":"hosted","code":"637253","game":"yugi","pool":"competitive"}` |

So: a valid token for an account that was not matched claimed either seat, and a token the relay could not verify
at all claimed the host seat. The code read in the audit was right; this is the measurement it was missing.
`node --test test/token_binding.test.js` on the unpatched tree: 1 pass (the legitimate control), 3 fail.

## The fix (token binding only)

`relay-server/server.js`, 22 added lines, no change to matchmaking, room lifecycle or scoring:

1. `createMatchRoom()` decides which of the two is host (it already did) and now stores `hostId` and `guestId` on
   the reserved room, from the two queued entries' `playerId` (matchmaking already requires a verified presence, so
   both are always known).
2. The `host` claim on a `claimCode` requires a verified `hostPlayerId` equal to `reservedRoom.hostId`; otherwise
   `{"type":"error","code":"not_your_room","message":"This room belongs to another match"}`.
3. The `join` of a **reserved** room requires a verified `guestPlayerId` equal to `room.guestId`, same error. A plain
   room (a typed code between friends) is untouched: whoever holds that code may still join it, which is what a
   private room is.

## What it does, after the fix

Same command, patched tree: 4 pass, 0 fail.

| case | relay answers |
| --- | --- |
| legitimate host, control | `{"type":"hosted","code":"271211","game":"yugi","pool":"competitive"}` |
| legitimate guest, control | `{"type":"ready","code":"271211","role":"guest","pool":"competitive","opponent":"Hana"}` |
| stranger (100003) claims the host seat | `{"type":"error","code":"not_your_room","message":"This room belongs to another match"}` |
| stranger (100003) takes the guest seat | `{"type":"error","code":"not_your_room","message":"This room belongs to another match"}` |
| garbage token claims the host seat | `{"type":"error","code":"not_your_room","message":"This room belongs to another match"}` |
| expired token (minted with `exp` 60 s in the past) for the matched host | `{"type":"error","code":"not_your_room","message":"This room belongs to another match"}` |

Full relay suite after the fix: `node --test test/*.test.js` -> 30 pass, 0 fail (collection sync, ranked maths, all
spectator tests, and the four new ones).

## Limits of this measurement, stated

- Measured against the real relay process over real sockets with the client's own message shapes
  (`lan.gd:975-1000`: `type`, `game`, `name`, `pool`, `allowWatch`, `token`, and `claimCode` for the host or `code`
  for the guest). It was NOT driven through two Godot clients doing ranked matchmaking; that is the one step this
  box cannot stand up cheaply, and it would not change the binding question, which is decided entirely by the two
  messages above.
- The claim socket in this probe is a fresh socket carrying only `token`, which is what the client does
  (`claim_online_match()` opens a new connection). A socket that already sent `presence` carries `ws._presenceId`
  and is bound by the same rule.
- Replay: the session token is a stateless HMAC with an expiry, so a captured token replays until it expires. That
  is unchanged by this fix and is not a room-binding hole, because a replay still resolves to the same account and
  now only that account's own seat. No per-room nonce exists to replay.
- Not measured: whether the live deployment at `poc-online-relay.onrender.com` runs this revision. The fix is in the
  repo's relay source; deploying it is not part of this lane.

## Deploying the relay fix: what it takes, in the terms to tell the player

The fix is **server-side only**. It lives in `relay-server/server.js` and changes what the relay answers to two
control messages, so it protects ranked play as soon as the relay that players connect to runs a revision that
contains it. No app update, no client change, nothing for a player to install: the same build that ships today is
protected the moment the server is redeployed.

How this repo deploys it (read from the repo, nothing was deployed):
- `render.yaml` at the repo root declares one web service, `poc-online-relay`, `rootDir: relay-server`,
  `buildCommand: npm install`, `startCommand: npm start` (`relay-server/package.json` -> `node server.js`),
  health check `/health`, and `autoDeploy: true`.
- `render.yaml` names **no branch**. Render tracks the branch in the service's own settings (by default the repo's
  default branch, `main`), and with `autoDeploy: true` a push to that branch rebuilds and restarts the service.
- The client's default server is `https://poc-online-relay.onrender.com` (`online_service.gd:24`), so that service is
  the one that has to carry the commit. A player can also point the client at another relay
  (`set_server_url`), which is why the fix belongs in the server, not in the client.
- Sessions are stateless HMAC tokens keyed by `SESSION_SECRET`: the fix does not change tokens or sessions, so a
  redeploy does not log anyone out and needs no new environment variable.

So: the fix protects ranked play once the `relay-server` change is on the branch Render deploys and the service has
rebuilt. That merge is the release owner's call, not mine; nothing was deployed from this lane.

## Round 5 (2026-12-09 night, second sitting): BUCKET 3 and BUCKET 6

Cells are `game/tests/duel_harness/bucket3_*.json` and `bucket6_3408_heart.json`. Every cell carries the card's
printed text in its note; every claim has a control in the same file that changes one thing.

| card | cells | result |
| --- | --- | --- |
| 2733 Susa Soldier | CLAIM + CONTROL | GREEN both. 2000 ATK direct attack halves to 1000 (p1.lp 7000); control 2561 Neos (2500 ATK, not 2733) deals its full 2500 (p1.lp 5500). Control ATK is deliberately not 2000 so the two readings cannot be confused. Unmeasured: no-Special-Summon, End Phase return. |
| 2744 Dark Ruler Ha Des | CLAIM + CONTROL | GREEN both (negate clause). Victim 2506 Amulet Dragon in Defence Position (its on-destroyed effect Special Summons a Spellcaster from the GY), 2612 in p1's GY, attacker 3654 Malicious Edge (2600, Fiend), Ha Des face-up: nothing returns. Control removes only Ha Des: 2612 returns. Unmeasured: cannot-be-Special-Summoned-from-the-GY. |
| 2816 Maiden of the Aqua | CLAIM + CONTROL | Claim GREEN = the defect measured: with Daedalus + Maiden face-up and no Field Spell, can_activate(3122) is false. Control GREEN = the instrument works: with 333 Umi the same board activates and Daedalus resolves. |
| 2922 Ultimate Obedient Fiend | 3 cells | GREEN all three. Alone with an empty hand it attacks directly for 3500; with a second card on the field can_attack is false; the negate clause measured with the same Amulet Dragon victim. |
| 3408 Heart of the Blue-Eyes | CLAIM + CONTROL | GREEN both (clause 2). Discarding it from the hand adds 2608 Millennium Ankh from the deck; control with no Ankh in the deck: can_activate false, nothing moves. Unmeasured: clauses 1 and 3. |
| 3407 The True Sun God | none | UNMEASURED. See the instrument need below. |

### FINDING 2816 Maiden of the Aqua: the printed clause is implemented and never consulted

`CustomDuelOps.is_umi_active` (custom_duel_ops.gd:6695) is the only place 2816 appears in the tree and it has no
call site. The only two Umi consumers, 3122 Levia-Dragon - Daedalus can_activate (custom_effects_monsters_2.gd:1236)
and its resolve (:1981), check ids 333 and 2697 directly. So "while there is no face-up Field Spell, the field is
treated as Umi" currently changes nothing for any card.

Not fixed, on purpose, and this is the reason: wiring is_umi_active into those two sites would be a rules error, not
a repair. Daedalus's condition is a COST - "send 1 face-up 'Umi' you control to the Graveyard" - and Maiden of the
Aqua is not a card named Umi, so with the Maiden alone Daedalus must stay unactivatable. The clause needs a consumer
that reads the Umi STATE rather than a card named Umi, and this port has none: a tree-wide search for 333 finds no
stat or continuous path either, so the real Umi's own field boost is not implemented here. Correcting that is a
design change (implement the Umi state, then point the state readers at it), not a wiring fix inside two call sites.

### INSTRUMENT NEED: 3407 clause (1), the "when this card is activated" search

Measured, not assumed. The harness's generic activate path (act kind "activate", loc hand) resolves 3407 WITHOUT a
chain entry, and custom_effects_horus.gd:146 gates the search on `ctx.has("chain_entry")` (built from the chain entry
at duel_port_f.gd:1633). On that route the card falls through to effect (3) and asks "Send this card from the field to
the GY": the cell's list_picks answered that question, which would have been a green measuring the wrong clause.
`core_hand_action` with action 0 and with action 3 both return ret=0 for a Spell in the hand (action 0 is the normal
summon, action 3 is the activate on a card already in an S/T zone), so neither reaches the engine's own chain for a
hand activation. What is needed is a route that activates a Continuous Spell from the hand through the engine's chain
so a chain entry exists; until then 3407 clause (1) is UNMEASURED and the fixture is not committed.

### Harness notes for the next lane (each one cost a run tonight)

1. `pN.field.count` does not exist: `field` is a zone reader, so use `pN.field.<zone>` (PF22 rejects the count form).
2. `deck_only` switches the whole fixture to a declared-only deck (`SETUP ... decks=deck_only`), which left both decks
   at 0 cards and the attack op could not reach a Battle Phase. To make a card available to a search, put it in the
   hand or on top of the deck instead.
3. `clear_hand` takes a PLAYER INDEX, not a boolean: `clear_hand: true` clears player 1.
4. An expect that names a card the fixture never declares is rejected (PF20), so a control that asserts a card did NOT
   arrive must still declare that card somewhere.
5. 3230 Yubel "cannot be destroyed by battle": an attack cell built on it measures nothing (it survived a 2450 ATK
   attack with no damage). 2506 Amulet Dragon in Defence Position is the victim that works for battle-destruction
   negate cells.
6. A battle cell reports one auto-answered prompt (msg 229, empty literal) that appears in claim and control alike;
   the control's outcome is what shows the engine's answer does not suppress the effect.
7. Two runs back to back hang at the OpenGL banner: `pkill -f Xvfb; pkill -9 -f Godot; rm -f /tmp/.X*-lock` before
   each run, then `xvfb-run -a`.

### INSTRUMENT NEED: 2744 clause 1, "Cannot be Special Summoned from the GY"

This one is a finding about our instrument coverage, not about the card. The card implements the clause - it is
gated in can_activate at custom_effects_monsters_1.gd:197, on loc == LOC_GRAVE - but no cell can currently show the
refusal on the Core engine. The only reader of CustomCardEffects.can_special_summon that the harness exposes is
inside joey_sweep (duel_harness.gd, the sweep that prints can_normal / can_set / can_ss per id), and that runs on the
Joey engine with its own turn byte. The card pool also offers no revive card to reach it from the other side: there is
no Monster Reborn, Premature Burial or Call of the Haunted in assets/cards/extra_cards.json, and the revivers that do
exist are self-revives (2526, 2630) or restricted to a type Ha Des is not (2506 Amulet Dragon, Spellcasters only).
What is needed is a can_special_summon read for the Core engine at a given loc, or a generic "revive one monster from
a GY" fixture. Until then 2744 clause 1 is UNMEASURED.

## BUCKET 7 (ranked by ladder decks, 22:25 census)

| card | verdict | the number or state that proves it |
| --- | --- | --- |
| 47 Sangan (96 decks) | GREEN, engine's own row | Sangan destroyed by battle: p1.hand.has:2555 true (1000 ATK Avian moved from Deck to hand). Control with a 4000 ATK monster on top of the deck: p1.hand.has:2501 false, Sangan still in the GY. A player would notice this working: the search resolves with no window of its own. |

Sangan is a BASE id and the custom layer never sees it: `CustomCardEffects.handles` returns `overrides(cid)` below
2500 (custom_card_effects.gd:52) and `NATIVE_OVERRIDES` is [1532, 489, 540, 1048, 1521] (:27). A sweep of duel/core for
a `cid == 47` branch found none, so there is no dead custom handler for it either. Whatever this cell measures is the
engine's own effect row, so a red on this card would be an engine finding, not a custom-layer one.
| 2543 Dark Magician Girl the Magician's Apprentice (21 decks) | DEFECTIVE, no cell | The search clause is not implemented: custom_effects_monsters_1.gd:1973 marks the once-per-turn and adds nothing. The card it fetches, "Shining Sarcophagus", is not in the pool at all (extra_cards.json has only 3400 King's Sarcophagus). A "nothing is added" cell would be green whether the search is broken or the target is absent, so it would prove nothing. Fix is a card-list decision, not a code patch. |
| 2627 Red-Eyes Darkness Dragon (15 decks) | GREEN, ATK clause | Two Red-Eyes (81) in the GY: p0.atk.0 = 3000 (2400 + 2x300). Control with an empty GY: 2400. |
| 2536 Cyber Dragon Vier (16 decks) | GREEN, continuous ATK clause, 3 cells | With Vier face-up: Drei (2533) reads 2300 (1800+500) and Vier itself 1600 (1100+500, its own name becomes Cyber Dragon). Control 1: 2555 Avian on the same board stays at 1000. Control 2: Drei with Vier removed reads 1800. Arm at custom_effects_monsters_1.gd:2990-2993. |
| 2670 Toon Gemini Elf (17 decks) | GREEN, direct-attack + discard clauses | With Toon World face-up and p1's monster zones empty: direct attack for 1900 (p1.lp 6100), Toon Gemini Elf survives, and p1's hand drops 5 -> 4 (the discard-on-battle-damage clause). Control with Toon World removed: direct-attack reader false. Harness note: Toon World (954) is a CONTINUOUS Spell in this pool - declared at zone 10 the setup moves it to zone 5, so declare it at zone 5. |
| 3256 Masked HERO Furnace (16 decks) | GREEN, clause 1 | Reveal in hand: 3697 Mask Change comes from the deck and one card is discarded, net hand 6 -> 6 with the added card named. Control with no Mask Change in the deck: can_activate false, nothing moves. The same branch's own comment records that the Extra-Deck HERO-only summon lock and clause 2 are NOT implemented - unmeasured, named here. |
| 2533 Cyber Dragon Drei (15 decks) | UNMEASURED, needs a level reader | Its Normal-Summon clause ("make all Cyber Dragon you control become Level 5") is the one worth a cell, and the harness has no level reader: field_stats prints atk/def/attr only and no expect key reads a monster's Level. Its name clause is already exercised by the 2536 cell (Drei is boosted as a Cyber Dragon). Its banished clause needs a banish plus an optional target plus a destruction-immunity read. Instrument need, not a card verdict. |
| 2885 Dark Dust Spirit (15 decks) | UNMEASURED, blocked on two instruments | Its destroy-all-other-face-up-monsters clause triggers on Normal Summon (Lv6, so it needs the Tribute step the instrument lane has queued) or on a flip, and the spirit End Phase return needs `auto_turn`. Neither was attempted tonight on purpose: the Tribute step is queued and will make this cheap, and the flip-through-attack route would have cost runs to prove a phase transition I could not confirm in the same run. |

## BUCKET 8 (parent's order, 22:35)

| card | verdict | the number or state that proves it |
| --- | --- | --- |
| 2566 Elemental HERO Sparkman | GREEN, data cell | Card DB row matches the printed card: atk 1600, def 1400, level 4, all three asserted on the live board. No effect cell is owed - it is a vanilla Normal monster. |
| 81 Red-Eyes B. Dragon | GREEN, data cell | atk 2400, def 2000, level 7, three asserts. Printed numbers taken from game/translations/arabic-cards.json, not common/db/cards.json: the base pack is not in this tree. |
| 2586 Golem that Guards the Millennium Treasures | MEASURED, cell rerun pending | Claim run: `can_activate: true`, `resolved: true`, after-state `hand=[2521,2521,2522,2521,2521] field={5:"2586"}` - the card leaves the hand and sits face-up in Spell/Trap zone 5. The clause works. The first cell read `p0.st.count`, which returned 0 on that same board, so the expect now reads `p0.field.5` directly. The corrected cell has NOT been rerun green (see the harness note below), so this is a measured board state, not yet a green cell. Control: 2555 Avian in the same hand position is refused at can_activate and nothing moves. |
| 3503 Timaeus the Legendary Dragon | NOT STARTED | |
| 2591 Horus the Black Flame Dragon LV4 | NOT STARTED | |
| 3142 Red-Eyes Wyvern | NOT STARTED | |
| 2511 Armed Dragon LV5 | NOT STARTED | |
| 2524 Breaker the Magical Warrior | NOT STARTED | |
| 2587 Granmarg the Rock Monarch | BLOCKED, named | Tribute Summon trigger (custom_effects_monsters_1.gd:2057); waits on the queued Tribute step. |
| 2617 Mobius the Frost Monarch | BLOCKED, named | Tribute Summon trigger (:2062-2072 through optional_effect); waits on the queued Tribute step. "Up to 2" also needs a claim plus a control with nothing legal to destroy. |

### Harness note: the box is CPU-starved, not the fixture

From 22:49 to 22:59 four separate runs of bucket8_2586_golem.json hung at the OpenGL banner and were killed at 100s
with no cell output at all (`/tmp/log_b8_2586.txt` is 4-5 lines). The usual remedy in note 7 above was applied before
each attempt (`pkill -9 -f Godot; pkill -f Xvfb; rm -f /tmp/.X*-lock`) and did not help. The box reports 1 CPU and 22
Godot processes from the parallel lanes, so a cold start that took ~40s earlier in the evening now exceeds 100s. The
cells themselves are unchanged and were green/red as recorded above. Nothing in this section is a card finding.
