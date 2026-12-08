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

## What the box has to be, so someone can decide to pay for it

- At least 2 cores. Two Godot instances have to run at the same time, and the echo rule is about what two clients hold
  at the same instant, so they cannot take turns on one core.
- 4 GB of RAM is the useful floor: two headless instances plus the OS. This is a floor, not a measurement - the box
  used so far has one core, so a two-instance footprint has never been observed. The first run on the new box should
  record what the two instances actually take.
- No GPU. The harness runs headless; llvmpipe was only needed for the rendering cells, and those already pass.
- The duel data pack the harness README links (1191 files, about 16 MB). No licence, no account.
- Nothing else to install: Godot 4.7.2 (md5 41cc7569f3c82bd7feedac31c11f109a) is the engine every number in this note
  was measured on, and it is free.

So the cost is machine time only, for a few hours per run: a 2 to 4 vCPU cloud VM at the hourly tier, or any desktop
with 4 or more cores that is free for an evening. No subscription, no licence, nothing to buy twice. The hourly price
is not quoted here because provider pricing changes and it has not been checked; whoever buys it should check the rate
at the point of purchase, and one evening of machine time is the whole ask.

## If only one cell gets run when the box arrives, run this one

skip_draw_phases, and the reason is the shape of its two writes rather than a hunch. Reckless Greed (2827) adds two
phases through set_pflag_net, so the increment travels over the net; the draw phase then decrements with a plain local
write at custom_card_effects.gd:1271. Both clients decrement their own copy, which holds while both run the same phases
and stops holding the moment a phase is re-run or missed on one side. The failure is a whole draw appearing or
vanishing, which a player sees immediately and cannot work around.

Order after that, from the same reading of the write shapes at sha 975469a1:

1. extra_atk_n: incremented locally inside a battle phase (custom_card_effects.gd:1048) and reset from turn_number
   each turn, so a divergence is short-lived, but it decides an extra or a missing attack, which can decide the duel.
2. The Silent Magician LV4 counter family (2636, via the shared counter store and lv4_ready_turn): visible in ATK every
   combat, but it drifts only if the counter writes themselves go one-sided.
3. lv_bonus: nine write sites, the most of the five, but most of them recompute from board state, so it tends to heal
   itself.
4. dezard_kills: narrowest exposure, one card (2884) needing two kills, and the flag only gates a tribute summon.

This order is a judgment from the write shapes and read paths, not a measurement. It says which cell to run first, not
which keys are safe.
