# One rig dependency, three jobs

Written 2026-12-08. The work below is blocked on the same thing: a box with more than one core and the duel data pack,
so two clients can actually run against each other. It is one dependency, not three, and it should be asked for once.

The rig on the boxes used so far is 1 CPU / 1 GB / llvmpipe. It cannot reach a summon, so an empty window from it is an
environment result and never agreement between two clients.

## The three jobs

1. The op-23 echo half. `_net_flag_turn_norm`'s arithmetic half is proved by `tests/net_turn_norm_gate.tscn` (four
   asserts, the cell says so in its last line). The half that matters for replication is the echo rule at
   custom_duel_ops.gd:4426, where a received flag is dropped if the receiver already holds the key. That needs two
   machines, because the rule is about what two clients hold at the same instant.

2. The indest_battle behavioural cell. `tests/indest_battle_rule_gate.tscn` proves the value rule, the stamp and the
   wiring, and touches no real destruction: `destroy_zone` and the Kishido Spirit damage step both need the engine. The
   missing cell runs a real battle: a stale marker that must not block a destruction, a re-stamped marker that must, and
   a face-up Phoenix Enforcer that must survive by battle.

3. The five derived-counter keys, one cell each. See 2026-12-08-derived-counters-as-state.md: dezard_kills, lv_bonus,
   extra_atk_n, skip_draw_phases and the Silent Magician LV4 counter family. Each key needs the same two-client run to
   show that a value recomputed on both clients and a value incremented on one are not the same thing.

## What is not blocked

Everything that can be proved with fixed inputs and a source read already is: the flag-write gate, the alias shape, the
turn-norm arithmetic, and the indest_battle rule and stamp. Those run on one core today.
