# Derived counters as state: five keys, one mechanism change

Written 2026-12-08 by the flag-replication lane. Not started; this is the job description.

## The shape

A counter incremented on both clients from the same engine event looks replicated and is not. It stays equal only
while both machines see every event. One missed event - a frame where the phase byte was read differently, a battle
one engine did not raise, a packet that landed after the tick - leaves the two values apart, and a counter has no way
back: nothing compares it to a turn number, nothing recomputes it from the board, so the gap is permanent and it
widens with every further miss.

This is the root cause recorded on the Silent Magician LV4 finding (smy4, 2026-12-05): the owner read 1,2,3,4,5
while the opponent read 0,1,2,3,4 - exactly one draw step behind at every sample, never catching up.

## Why the existing mechanism cannot fix it

`set_pflag_net` / `set_zflag_net` send twice. op 13/14 (custom_duel_ops.gd:4390, :4397) write the received value
unconditionally, but only for keys in NET_FLAG_KEYS. op 23 (:4426) carries any key by name but applies it only
"if not holder23.has(k23)" - the echo rule. So for a key both machines write:

- if it is not whitelisted, the name-form packet is dropped on arrival as an echo, and converting the write changes
  nothing at all;
- if it is whitelisted, op 13/14 overwrites the peer - and because the peer increments independently, an overwrite
  that lands before the peer's own increment makes it count twice.

Neither branch reconciles a value both sides compute. That is why the five keys below are still local writes after
the op-23 migration, and why converting them one by one is not the fix.

## Converting these is not the neutral option

The sentence to read before deciding the gate is unfinished: for 13 of the 16 keys in the alias allowlist
`set_*_net` sends only the op-23 name form, and the receiver drops it when it already holds the key - which it does
at every site both machines write - so that packet changes nothing; and for the three whitelisted keys
(`indest_battle`, `skip_draw_phases`, `lv_bonus`) op 13/14 also overwrites the peer with the raw value and carries no
turn translation (the translation lives only in the op-23 path), so a stamped value lands in the sender's numbering
and, for `indest_battle`, stops protecting on the peer. Converting a derived write is therefore not the neutral
option: it is the option that breaks the sites that work today. Measured on cut-464, 2026-12-08: the gate
`tests/flag_write_check.gd` passes with 35 writes inside `on_continuous_enforce` (11 direct, 24 aliased) and 41
aliased writes matched against 16 allowlist entries, 0 offenders.

## The three counters left as risks, named

Each line is a risk the code carries on purpose, with the exact drift and the observation that would show it. None
of these is a fix to make now; they are the list the next build inherits.

- `extra_atk_n` (custom_card_effects.gd:1053 reset, :1066 increment; read at :1058). Drift: one battle that ends on
  one client and not the other leaves that client one attack short or one long for the rest of the turn, because the
  counter is reset only when `extra_atk_turn` changes and nothing else writes it. Observed by: a two-client cell
  whose attacker has two attacks. The cell asserts `extra_atk_n` equal on both clients at every `on_battle_end` and
  exits non-zero naming the client, the frame and both values; a print a reader has to diff is not the check.
- `dezard_kills` (custom_effects_monsters_2.gd:2922; read at :603 and :998 as `>= 2`). Drift: a missed battle end
  leaves one client at 1 and the other at 2, so one can evolve Great Dezard and the other cannot, permanently.
  Observed by: a two-client cell that destroys two monsters with 2884. The cell asserts `dezard_kills` and
  `can_special_summon` equal on both clients after each battle and exits non-zero naming the client, the battle and
  both values.
- `lv_bonus` (custom_effects_monsters_1.gd:2701 for the opponent's 2643; :2684 for the turn player's, through
  `set_zflag_net`). Drift: one missed Standby Phase is a whole increment, and the increment feeds the Level
  (custom_duel_ops.gd:948) that tribute and level thresholds read, so the two clients disagree about the same
  monster's Level. Observed by: a two-client cell with 2643 on the field across three Standby Phases. The cell
  asserts `lv_bonus` and the Level equal on both clients at each Standby Phase and exits non-zero naming the phase
  and both values; it also shows whether the :2684 op-13/14 overwrite repairs the :2701 drift or races it.


## The turn-number offset, measured, and the one defect it exposes

Cell: `tests/duel_harness/turn_watch.json` (kind `turn_watch`, in-process two Core engines, phase panel only). It
prints the raw turn field `0xa133f0` - the field `turn_number()` reads - on both machines at every phase boundary,
and asserts the two things the flag replication rests on.

**The headline: the difference is 0 while the guest plays and +1 while the host plays.** It is not a fixed offset,
so any translation that assumes one - including the obvious "subtract 1 from the guest's number" - is wrong half the
time and would make the drift worse.

Measured on cut-464, 2026-12-08. Host = A/p0, guest = B/p1:

| physical turn | A raw | B raw | B - A |
|---|---|---|---|
| host turn 1 | 0 | 1 | +1 |
| guest turn 1 | 1 | 1 | 0 |
| host turn 2 | 1 | 2 | +1 |

Each machine increments the field when its own player's turn ends, and the guest's starts at 1 where the host's
starts at 0 - which is why `turn_number()` clamps its answer at 1. So the offset is not constant: it is 0 while the
guest plays and +1 while the host plays (one boundary of each kind measured; it matches the fg9 case the code
already records). No translation that assumes a fixed offset can be right.

`_net_flag_turn_norm` (custom_duel_ops.gd:4197-4215) is right in shape because it measures the difference at
receipt: `local + (received - sender)`. But it runs on the op-23 receive path only (:4640-4647), and op 23 is
dropped there when the holder already has the key. `set_pflag_net` / `set_zflag_net` send op 13/14 first
(:4218-4242), and the op-13/14 receive path writes the value raw with no translation (:4602-4623). So for every
`*_turn` key that is in NET_FLAG_KEYS - 31 of the 66 - the peer ends up holding the sender's number in the sender's
numbering, and op 23 never corrects it.

Measured in the same cell, at A raw 1 / B raw 2: A writes `skip_mp1_turn = 2`. B stores 2 (raw); the translated
value is 3. A key outside NET_FLAG_KEYS (`turnwatch_probe_turn = 2`) arrives on B as 3, correctly translated. The
cell exits non-zero and names the line: `!! TW DEFECT op14 leaves a *_turn flag in the sender's numbering`.

What the drift does to a game: the peer's copy expires a turn early when the host writes (peer one ahead) and lasts
a turn too long when the guest writes (host one behind), and every reader compares these values against
`turn_number()`. That is a behaviour divergence in 31 flags, not a counter drift.

What would fix it, cheapest first: drop the legacy op-13/14 send for `*_turn` keys and let op 23 carry them (the
code already plans exactly this - "target: the release after .74", :4171-4173); or extend op 14 with the sender's
turn so the receive path can translate; or make the op-23 receive path overwrite a key that op 14 just put there.
The first is the one the code itself asks for.

The cell keeps this honest rather than printed: it asserts the offset is constant inside a physical turn and that
both paths store the translated value, and exits non-zero naming the line that failed. It reaches 2 of the 4
physical turns it asks for because the rig parks at an End Phase; the boundaries it did reach answer the counter
question, and the missing turns do not change the shape of the offset.


## The card-level demonstration: Tribute Doll

Cell: `tests/duel_harness/turn_card.json` (kind `turn_card`, same two Core engines). Tribute Doll (2892) resolves
`set_zflag_net(duel, p, mz, "cannot_attack_turn", t)` (custom_effects_spells.gd:1777) with `t = turn_number(duel)`
taken at resolve (:693), and `can_attack` denies the attack only while
`zflags(...)["cannot_attack_turn"] == turn_number(duel)` (custom_card_effects.gd:1344). The cell writes that flag the
way the card writes it - same call, same key, same zone, same value - at the host's Draw Phase of its second turn,
and reads both engines' `can_attack` for the same monster. The card's activation prompt flow is not driven; what is
measured is the replication of its write and both readers' answers.

Measured on cut-464, 2026-12-08 (host = A/p0, peer = B/p1):

```
TC window f92 | A raw=1 turn_number=1 | B raw=2 turn_number=2
TC CONTROL before any flag: can_attack(host zone 0) A=true B=true
TC WRITE cannot_attack_turn=1 on the host's zone 0 (sender turn 1)
TC A host machine: local turn 1, stored 1, can_attack=false
TC B peer machine: local turn 2, stored 1 (translated value would be 2), can_attack=true
```

The control matters: both machines allowed the attack before the flag, so the divergence is the flag's. Before the
fix, Tribute Doll's restriction held on the machine that played it and was dead on the peer, for the same monster, in
the same turn.

### After the fix (op 23 replaces a key op 14 just wrote)

`custom_duel_ops.gd` now marks a key whose value arrived over op 13/14 (`_raw14_mark`, per player/zone/key) and lets
the op-23 copy that follows replace it with the translated value. A key this machine wrote itself is not marked, so
its echo is still dropped. Same cell, same window, after the change:

```
TC CONTROL before any flag: can_attack(host zone 0) A=true B=true
TC A host machine: local turn 1, stored 1, can_attack=false
TC B peer machine: local turn 2, stored 2 (translated value 2), can_attack=false
TC NO DIVERGENCE at this window: both machines answered can_attack=false
```

The restriction now holds on both clients. The guest-written direction is still the mirror case the rig cannot
reach (it needs a host turn 3), so it is arithmetic only, not measured.

### The fg9 echo shape, after the fix

`tests/duel_harness/turn_echo.json` (kind `turn_echo`): both machines run the same effect and write the same key on
the same monster, each in its own numbering. Before the overwrite the peer's raw copy stayed behind on the machine
that wrote the key first; the cell asserts each machine keeps its own value and both readers agree.

```
TE both machines wrote the key: A wrote 1, B wrote 2
TE after the packets: A stored 1 (own value 1), B stored 2 (own value 2)
TE readers: A can_attack=false, B can_attack=false
TE GREEN: each machine kept its own value and both readers agree
```

### Can two builds even meet? (the question option 1 depends on)

`autoload/lan.gd:992-1005`: a hello without a protocol number is accepted and logged as `VERSION-WARN rival con
protocolo antiguo`, and a different `PROTOCOL_VERSION` is logged as `VERSION-WARN protocolo distinto` with the
comment "Aviso, no rechazo: una version nueva debe poder jugar contra una vieja". The net layer does not refuse a
version mismatch, so a duel does start between different builds. That comment is the blocker for the option-1 fix:
dropping the legacy send for `*_turn` keys would break every older peer silently, and the comment shows the mismatch
is a deliberate product decision, not an oversight. It would need a version floor agreed on both sides first; that is
why it is not the change made here.

### Two sentences for whoever reads these logs next

Every cell in this note exits 1 even when it passes: a record-only cell that declares no card-value claim trips the
harness's no-claim census (`COVERAGE OVERRIDES BUCKET ... bucketed no_declared_claim`), so the green signal is the
named verdict line, never the exit code. And the guest-written mirror of the Tribute Doll case is arithmetic only
because the rig parks at the guest's End Phase - `_ft_drive` offers the plate-5 click to both machines and the turn
still does not advance - so a host turn 3 is unreachable and no cell here has measured that direction.

Limits: the activation flow (tribute pick, Level-7 pick, summon) is not driven, so this is the card's write and the
card's reader, not the card's prompts. The window is the host's own turn, which is the half of the offset where the
peer is one ahead; the other half cannot be reached until the rig advances a turn from the guest's End Phase.


## The five keys

| key | where | why it cannot self-heal |
| --- | --- | --- |
| `dezard_kills` | monsters_2:2429, read at monsters_2:478 and :714 as >= 2 | per-battle count to the evolution; a missed battle means one client can never evolve and the other can |
| `lv_bonus` | monsters_1:2701 and :2684 (two idioms, one sends) | per-Standby-Phase level bonus; drifts by a whole increment and changes tribute and level thresholds |
| `extra_atk_n` | card_effects:1031 (reset) and :1044 (increment) | remaining attacks this Battle Phase; a missed reset or increment allows or denies an attack on one client only |
| `skip_draw_phases` | card_effects:1267 (decrement), set via set_pflag_net at traps:847 | a countdown that never returns to zero early; one missed phase leaves the peer skipping a draw the other does not |
| Silent Magician LV4 counters | `state["counters"]`, `_net_send_counter` (custom_duel_ops.gd:1108-1124) | the original smy4 drift; the counter decides the ATK cap and the level-up, so the two boards disagree permanently at the cap |

## Proposed mechanism

One writer, a value, and a stamp. The machine that owns the counter computes it and sends the VALUE with the turn it
belongs to; the receiver stores it rather than incrementing its own. That needs a way to carry an authoritative value
past the echo rule - either a forced variant of op 23 that applies regardless of what the receiver holds, or a
sequence number so the receiver can tell a newer value from an echo. The turn normalisation already in
`_net_flag_turn_norm` is what keeps a stamped value comparable on both machines.

Open questions to settle before coding: which machine is the writer for a counter on a card the other player
controls (the owner, as `net_remote_owner` already decides elsewhere); what happens to a counter whose writer leaves
the field mid-turn; and whether the stamp belongs in the value or in a parallel key.

## How it should be measured

One cell per key, single client first, then the two-client cell that shows the values equal after the event:

1. single client: the counter reaches the documented value through the real event, and the value carries its stamp.
2. two clients: both read the same value after the event, and a forced second packet does not double it.

The second one needs two clients that reach a summon, which is the same multi-core dependency the op-23 echo half is
blocked on. Until that exists, a green on this job would be a single-client green and must be labelled as one.
