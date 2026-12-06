# Traps pass - lane notes (chunk 1)

Branch: traps-pass-hero-batch1 off 48eab53, tip a9bdf8a, worktree clean.
Fixture for this chunk: game/tests/duel_harness/traps_author_chunk1.json (5 cells).
Other fixtures landed this pass: traps_hero_ids.json, posctl.json, traps_magistery_3289.json,
traps_native_flip_sep.json, traps_hero_batch1.json.

## Chunk 1 verdicts (measured, /tmp/hb2.log is the full run)

| cell | card | verdict | asserts |
|---|---|---|---|
| DS1 | 2553 Draining Shield | GREEN | 4 |
| DS2 | 2553 Draining Shield | RED (trap stays on the field) | 2 |
| SD1 | 3075 Staunch Defender | GREEN | 3 |
| AHE1 | 3108 A Hero Emerges | GREEN | 5 |
| HB1 | 3163 Hero Barrier | RED (trap stays on the field) | 3 |

## The trap-GY defect: command trace, negating vs non-negating

Instrumented at the dispatcher (game/duel/core/duel_cmds.gd:225 `dispatch()`, print for op 0xB5 and 0x7D)
and at the caller (game/duel/core/duel_port_f.gd:1528 `_f_resolve_remove`). Instrumentation removed; the
findings below are what the two runs printed (/tmp/remdbg.log, /tmp/disp.log).

Caller (`_f_resolve_remove`), identical for all four cards:
  negated=false  entry+4=0x00  f53bb70=1  kind=0x21 (trap)
  -> issues 0xB5 (lift the card out of its zone, port_a f403180) then 0x7D (complete the move, f548000)

Dispatcher, NON-negating card (3075 SD1, 3108 AHE1 - both reach the GY):
  0xB5 a=0x500 b=0xE00 fn=f403180     (player 0, zone 5, destination 0xE = grave)
  0xB5 ... (x3, the command is multi-step)
  0x7D a=3075  b=0    fn=f548000      (the card itself)
  0x7D a=51710 b=32   fn=f548000
Dispatcher, NEGATING card (2553 DS1/DS2, 3163 HB1 - both stay face up):
  NOTHING. No 0xB5 and no 0x7D reach the dispatcher at all.

So the removal sequence is issued for all four and then never dispatched for the two that negate the attack:
the whole queued pair is dropped, not a lift without a move. Both commands come from the same
_f_resolve_remove call, so the drop is in the queue between issue() and dispatch(), on the negate path.

Ruled out by measurement (do not re-test):
- The 0xC.. gate at duel_port_f.gd:1669 is not it: `_f_resolve_remove` is called with the same arguments for
  all four, negated=false, entry+4=0x00.
- Ordering is not it: deferring 0x37 (battle close) via after_queue leaves all five verdicts identical;
  deferring 0x35 (release attacker) likewise. Both variants ran, both no change.

Correction to what I first reported: I said 0xB5 was dispatched three times for all four cards. That was
wrong - I read the three lines above the SD1 cell as belonging to the earlier cells. DS1, DS2 and HB1 have
no dispatcher lines at all. The mechanism is "issued, never dispatched", which is a queue drop, not a
half-completed lift.

## State after the failed removal

Face up, in the zone it was set in (state prints "5: 2553" with no (fd) marker), and inert: a probe with a
second attack on the following turn left LP at 10400, i.e. one negation, no re-arm. Cosmetic, not a free
repeatable negation.

## Not built, deliberately

Re-issuing the completion for the resolving card at our layer would duplicate engine bookkeeping and needs a
double-move guard. Recommendation to main: hand the trace to whoever owns the engine port; keep DS2 and HB1
RED as standing evidence.

## Cell-shape lessons added this pass (for the register)

12. `p0.field.count` is rejected by the pre-flight (PF22): the field reader takes parts[2] as a zone index, so
    has:/count belong only on the pile readers (hand, grave, deck, banish, fusion, st, fspell, delayed).
13. A monster Summoned by a trap during an attack can be the attack's target and die in the same window, so
    "the summoned monster is on the field afterwards" proves nothing by itself. Assert on a monster that
    survives the attack, or on an outcome only the Summon could produce.
14. The CPU changes its own monsters' positions during its main phase, before it attacks. A trap whose
    condition reads the OPPONENT's board at attack declaration must re-assert that state after the main
    phase (3104 was correct to decline once the CPU flipped its defence monster to attack). Traps whose
    condition reads MY OWN board (3075) are immune to that drift.
15. A position step op ({"typ":"position",...}) cannot be mixed into st_native steps: st_native's op set is
    only set / hand_activate / activate / next_turn / expect_fd, and an op outside it stops the act early.
    It belongs on the p16_steps path, and it will not survive the CPU's main phase either.

## Next (chunk 2, not started)

Remaining attack-trigger traps in main's order: 2745 (needs a battle drive for MY attacker, not the CPU's),
2955 (needs an Amazoness on my field), 2832 (random card type call), 3073 (needs a Tribute-Summoned
attacker). Then 3104 once the position op has a home, then the rest of the 81 record-only traps.

Corpus note for the repair batch: the 81 record-only traps are almost all the bulk "SWEEP S/T <id>
set-then-activate" cells (sweep_st_all 73, sweep_resume 69, sweep_2754 64, sweep_2977 32). Their recorded
line is set face_down=true, activate_bit=false, custom_can_activate=false, VERDICT=ok - the absence of an
outcome, not an outcome. Converting them to assertions would enshrine the setup's failure as a card
property; they need authoring, as 2553/3075/3108/3163 were.

## Pack check (2026-12-06 18:12)

Every run tonight, all 55 logs in the run dir, printed the same pre-flight line:
  engine tables (base: .../data2/common/db/cards.json 1113 ids + custom: extra_cards.json 800 ids) union=1913 ids
and every fixture run reported skipped_files=0, rejects=0. None of them used the 1572-id extra-only fallback.
The base table on disk is the corpus lane's card_id.bin reconstruction (1114 entries, written 16:19 today, before
the first run of this chunk), so PF12 saw a full union for all five chunk-1 cells and all regression runs.
Chunk-1 cells declare only custom (extra_cards.json) ids anyway, so the fallback would not have skipped them -
but skipped_files=0 is the direct evidence and it is what I am relying on.

Limitation of the base catalog, for anyone building on it: data2/common/db/cards.json is the corpus lane's
reconstruction from card_id.bin - internal_id only, no name and no attribute fields. A fixture cell that declares
a base-set card and reads its NAME or ATTRIBUTE off the catalog will get nothing back; custom cards (the whole
traps pass) are unaffected because they resolve through extra_cards.json. Verified by inspection, 2026-12-06 18:12.

## 2026-12-06 21:35-21:50 - the BTH / custom-trap-activation question (main handed it at 21:31)

Tree state: branch traps-pass-hero-batch1, tip a9bdf8a, plus UNCOMMITTED debug prints only:
  duel/core/custom_effects_traps.gd - can_activate prints "CA2521 ..." + print_stack() when cid == 2521,
    and the 2521 arm prints "BTH ev=... sp=... satk=... -> bool"
  duel/joey/joey_port_zb.gd - the responder gate prints "RESP2521 ..." before calling the custom layer
Probe fixtures written (untracked): tests/duel_harness/ctl1002.json, tests/duel_harness/bth_core_probe.json,
  tests/duel_harness/arm_menu_probe.json. Runner for the joey engine: /tmp/run_j.sh <log> <fixture> (adds --game=joey).

MEASURED, joey engine (harness 086eba6e..., image e7c4a512..., fixture bth_controls_joey.json scenario 1):
  BTH set p0, p1 Normal Summons Axe Raider 77, dlg_answer 1.
  - can_activate(2521) called with a POPULATED ctx (event=summon, summon_p=0=opp, summon_z=0, summon_atk=1700)
    from joey_port_y.gd:294 (f59dd90, via f57eac0/_jy_windows) and joey_port_zb.gd:48 (f5976f0 responder gate).
    Returned TRUE at both.
  - dialog msg 257 (2 buttons) opened; harness answered 1; answer slot a558b4 stayed 1 after frames.
  - AFTER: BTH still face-down on p0 z5, 77 on p1 z0, 4 cmds recorded, none an activation.
  => offered, accepted, not committed.

MEASURED, joey, armed by a real turn start (arm_menu_probe.json, joey_st_menu arm=true, zflags=0x400):
  BTH 2521 mask=0x0 activate=false   |   Sun God Unification 2652 mask=0x8 activate=true
  => the menu route DOES offer a ctx-free custom trap; BTH reading 0 there is correct (its window is the
     opponent's summon), so a mask probe in my own main phase is not evidence about ctx.

MEASURED, core engine (bth_core_probe.json, board copied from god_bth_core.json "core ctl Axe Raider vs BTH",
p0 summons 77 via core_hand_action, dlg_answer 1; trap 2521 in one cell and 1002 in the other):
  - NO call to the custom layer at all (zero CA2521 prints) - can_activate never consulted for 2521 on this route.
  - NO dialog in either cell; both traps stayed put, 77 summoned; 13 cmds, no activation. Trap Hole 1002 identical.
  - The trap in that fixture has no `c`, so it is placed FACE UP: there is no set card and no response window.
  => this cell shape cannot reproduce main's core discriminator. Need main's exact declaration (trap c value + act).

CLASS (read from the can_activate arms, NOT measured): 39 of 112 custom traps gate on ctx event data -
2521 2553 2631 2720 2737 2747 2780 2781 2792 2797 2798 2799 2832 2859 2875 2887 2932 2944 2951 2955 2971
2978 3014 3040 3073 3075 3102 3104 3108 3163 3164 3169 3172 3173 3283 3286 3288 3291 3313.
2529 is NOT in it (gate = any monster on the field). The other 73 never read ctx.

CALLER SET (joey measured by stack, core read from code):
  joey_port_y.gd:294 f59dd90  build_joey_ctx, populated   serves set cards
  joey_port_zb.gd:48 f5976f0  build_joey_ctx, populated   serves set cards
  duel_port_h.gd:804 f551a40  build_core_ctx, populated   serves set cards (core)
  duel_port_m.gd:1195 f570e50 ctx = {}                    serves set cards (core) <- main's cited line
  hand/GY/field-monster only, cannot serve a set card: duel_port_l.gd:287, duel_port_f.gd:92 and :190,
  duel_port_m.gd:1101, joey_port_w.gd:47/64/133.

OPEN: main's core discriminator cell; whether the joey commit drop is the same site as the trap-GY drop
(unproven - different engines). Next run starts from main's fixture, not from a guess.

### 21:50 - commit path, pinned one step earlier than the resolver

Measured (joey, bth_controls_joey scenario 1, and a copy with answers [1,0]): the dialog (msg 257, 2 buttons) opens,
the harness writes the answer to a558b4, and the slot is STILL 1 after the frames run - the engine never consumes it.
No activation command is issued (4 cmds, all from the summon: 0xd, 0xe6, 0x70, 0x92), trap untouched, 77 stays.
=> the chain entry is never built, so joey_port_w.gd:648 (the custom branch in chain phase 5) is never reached.
The drop is at the prompt-consumption boundary, before the chain - and therefore NOT the same site as the trap-GY drop.

Next instrumented run (start here): print at the prompt raise, and at f5ba860 (issues the activation for a set S/T,
reached from the answer at joey_port_z.gd:~177) for cid 2521, to split "answer went nowhere" from
"activation issued and dropped". Then the fix site is named.
Control kept: 2652 (ctx-free custom trap) mask=0x8 activate=true on the same armed board.

### 21:52 - CORE reproduces the discriminator: one shared defect, ctx is not the cause

Cells (probe_bth4.json, core, harness 086eba6e..., rc=0):
  field [[],[{"card":T,"zone":5,"c":1}]] (verified face down, FIELD CHECK up=false)
  act {"p":0,"card":77,"loc":"hand","kind":"core_hand_action","action":0,"dlg_answer":1,"post_frames":200}
  T=2521 -> RED 3 asserts: 77 stays, trap stays fd, grave/banish empty, 13 cmds, no activation.
  T=1002 -> GREEN 3 asserts: 77 destroyed to p0 gy, 1002 to p1 gy, fields empty, 20 cmds.

Instrumented: can_activate(2521) called with event=normal_summon, summon_p=0, summon_z=0, summon_atk=1700,
returned TRUE twice, from f551a40 duel_port_h.gd:804. Caller chain (measured):
  f53dbf0 port_f:942 -> f56a430 port_l:739 -> f569c30 port_l:1026 and :1132 -> f5697e0/f5691b0 port_l:967/:988
  -> f551a40 port_h:804 -> custom layer.
duel_port_m.gd:1195 (the empty-ctx site) was NEVER reached on this route. So the ctx is supplied, the card passes,
and the activation does not happen.

Engine difference: joey raises the prompt and never consumes the answer (a558b4 stays 1). Core never raises a
prompt for the custom card at all (no DIALOG in cell 1) despite the validator saying yes twice. Same end state.

NEXT SITE: f569c30 (duel_port_l.gd:1026 and :1132) - it takes the legal answer from f551a40 and does not turn it
into a candidate/activation, while the native card on the same call does. Control cell 1002 sits beside it.

CLASS (read, not measured): 39 of 112 custom traps read ctx. 2529 not among them.

### 21:54 - SITE NAMED: the window opens, then the p1 responder gate suppresses it

Instrumented f5697e0 + f569c30 (duel_port_l.gd), one core cell (probe_bth4_one.json, trap 2521 c=1, 77 summoned):
  RSP-EARLY p=1 z=5 idx=1136 speed=2 valid=0        <- first pass, before the summon ctx exists
  RSP      p=1 z=5 idx=1136 speed=2 valid=1 third=1 <- second pass: all three enumerator conditions pass
  RSPWIN   state=1 p=1 bit10=1 hot=false
=> f5697e0 returns 1, the window is built, and the state-1 gate
   `if (m.u16(0xa16092) & 0x10) != 0 and not (hot_seat and ...)` sets state 100/200 and returns 0 with NO prompt.
   bit 0x10 == bit 4 == the responder is player 1 (the code reads p as (m.u8(0xa16092) >> 4) & 1).

So: legal card, window built, prompt suppressed for the non-human responder. Trap Hole 1002 on the same board fires
through the state 100/200 (AI/auto) branch, not through this prompt. The defect = that auto branch has no
custom-card handling. Joey's equivalent gap shows as a dialog raised for p1 and never consumed.

FIX SITE (next run): read the state 100/200 branch in f569c30, find the player-1 decision, instrument it for
2521 vs 1002 on this same cell. Then red-before/green-after on core and joey.
Tree at stop: modified custom_effects_traps.gd, joey_port_zb.gd, duel_port_l.gd (prints only);
untracked probe fixtures ctl1002.json, bth_core_probe.json, arm_menu_probe.json, probe_bth4.json,
probe_bth4_one.json, bth_ans_probe.json. Nothing committed.

### 21:55 - CAUSE CONFIRMED (core, measured): f57f090 has no answer for a custom card

  RSP      p=1 z=5 idx=1136 speed=2 valid=1 third=1   legal, all enumerator conditions pass
  RSPWIN   state=1 p=1 bit10=1 hot=false              human prompt suppressed (responder is p1; only p0 is prompted)
  CPU200   p=1 z=5 cid=2521 speed=2 valid=1 ai=0      CPU scan: f57f090 returns 0 -> skipped, window closes

State-200 gate (duel_port_l.gd:1142): `speed > 1 and valid != 0 and f57f090(0xa160aa) != 0`.
Native 1002 passes because f57f090 has a native answer; state 201 then issues the activation.
=> The defect: the CPU's activation decision has no answer for a custom card, and "no answer" is read as "no".
   Every custom trap owned by the CPU is dropped there, ctx-gated or not.

PROPOSED FIX (not built, needs main's OK on the policy): in state 200 only, accept
`ai != 0 or CustomCardEffects.handles(raw)` where valid != 0 (valid IS the custom can_activate's own answer).
Native branch, human path and ctx builders untouched. Policy call for main: this auto-activates any LEGAL custom
trap the CPU owns, since there is no AI policy for custom cards.

NEXT RUN: build it, green-after on probe_bth4 cell 1 and the 1002 control, 2652 armed-menu control unchanged,
then the joey equivalent (its window code differs), then the trap-family regression fixtures.

### 21:57 - FIX BUILT AND VERIFIED ON CORE (main approved the policy at 21:57)

Change, duel_port_l.gd:1138-1150, state 200 CPU scan only:
  var _ai := 0
  if speed > 1 and valid != 0:
      _ai = f57f090(0xa160aa)
      if _ai == 0 and CustomCardEffects.handles(cards.id_of(index) & 0xffff):
          _ai = 1
  if speed > 1 and valid != 0 and _ai != 0:
Untouched: native branch, human path (states 1/2/10/11), f551a40, every ctx builder. Activation still goes through
state 201 -> same window, same issue() as the native card.

Verdicts (probe_bth_fix.json, driver md5 086eba6e..., rc=0):
  BTH 2521 vs Axe Raider summon      RED 3 -> GREEN 3
  Trap Hole 1002 identical board     GREEN 3 -> GREEN 3  (native path untouched)
  NEGATIVE 3163 Hero Barrier (refused in a summon window)  GREEN 3 after
LIMIT: cell 3 proves no over-fire, not that the guard fires - it would have been green before too. The guard is
the code shape (`valid != 0` is the custom layer's own refusal) plus the BTH/3163 contrast on one board.

RISK (main asked for it in the note, verbatim intent): with no AI policy, the CPU will now spend every legal
custom trap it can. Closer to correct than dropping them, but a first pass - an AI activation policy for custom
cards is still owed, because f57f090 has no equivalent for them and this change substitutes "legal" for "wants to".

STILL OWED (tomorrow): sample of the 39 ctx-gated cards (which now activate, which still fail - do not assume),
joey equivalent (raises a prompt instead of scanning, needs its own change), trap-family regression fixtures,
strip the debug prints (custom_effects_traps.gd, joey_port_zb.gd, duel_port_l.gd), then commit + push the branch.
