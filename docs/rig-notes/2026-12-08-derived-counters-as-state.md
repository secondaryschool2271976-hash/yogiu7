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
