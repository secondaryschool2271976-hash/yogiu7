# Patch store (not applied to any tree)

Patch files kept so nothing exists only in an agent sandbox. Plain git format-patch files. No game code is changed by this branch.

Branch base: origin/reference eb0eb525 (merge of reference with the spell-line patches on build/b92 338bd201).

## harness-series/ (8 patches, apply in order with git am)
Base commit of the series: 2dd159b3 (not on origin, not in b92 history, not in reference history at the time of writing).
Dry run 2026-12-05 (git apply --check, git am --3way, scratch checkouts): 0001 to 0005 fail on duel_harness.gd (and README.md for 0002) on BOTH b92 338bd201 and reference 37b019e1; 0006 fails on duel/core/duel.gd:154, 0007 on tests/duel_harness/README.md:128, 0008 on duel_harness.gd:31. They need their own base (2dd159b3 chain) and do not apply as they stand.

## harness-72fb1c7/ (1 patch)
0006-harness-two-pending-picks-and-seq-ops: the content of commit 72fb1c7, base 7df25474 on local branch end-turn-16935aa. It depends on earlier harness commits 4e80017, 7326d84, 8424c53, 9223d83, dfe312a, e61ef19, 7df2547 (none on origin). Fails at duel_harness.gd:31 on reference.

## spell-line/ (3 patches, apply in order)
Base commit f856443 (not on origin). Dry run: all three apply clean in order on build/b92 338bd201 (git am --3way). 0003 alone does not apply (built on 0002). These three are already merged into reference eb0eb525 as c09e55e9, 684f3c6a, c67aa70b. p23_ai_traps.json (AI trap cells) is in 0001 and 0003 but cannot run: the harness is not on reference.

## md5
ff3471d4deb260d43d318d90ec18c17a  harness-72fb1c7/0006-harness-two-pending-picks-and-seq-ops-aa8b49b0.patch
4f9c1ad81241a9f6086cbb40b3d46213  harness-series/0001-scenario-placement-a-face-up-card-keeps-the-bytes-a--2e0fbe48.patch
2cc100cdc6db6a07fcc61d3153be260c  harness-series/0002-harness-control-accounting-in-the-trailer-and-a-pass-73dda905.patch
4e92904121fa8a16d582defcc72d6e16  harness-series/0003-harness-every-act-kind-branch-runs-its-scenario-s-ex-a360c279.patch
482b094cd18be8930cbcc5ce262722bb  harness-series/0004-harness-can_attack_target-checks-its-expects-an-unsu-df257168.patch
dc7781a1886ebbaa02652e890ef0841f  harness-series/0005-harness-a-declared-step-the-engine-cannot-run-is-a-g-b2549078.patch
04b3b55d7eedd9f57e028abf08c461cb  harness-series/0006-scenario-a-field-entry-consumes-its-deck-copy-so-fie-df631cc4.patch
1e655406c9f7153caa8f0a10fd05fa3c  harness-series/0007-hero-cells-acts-that-read-a-card-from-the-field-say--a969e970.patch
a754b3f18928fe33a5117cfea8423d4f  harness-series/0008-harness-two-pending-pick-windows-and-seq-ops-resolve-17ff2f7e.patch
f7568ca7480903bfec4d189d7e94be3e  spell-line/0001-AI-defender-custom-traps-activate-when-legal-CPU-heu-0631465f.patch
427c1c09a73a75256a129a2f07e267e1  spell-line/0002-AI-chain-candidate-loop-link-build-in-f53bd50-custom-6764ea35.patch
803108dceef62a45435ce32099cc34a4  spell-line/0003-AI-chain-original-counter-traps-via-f57fb00-effect-f-7068dea6.patch
