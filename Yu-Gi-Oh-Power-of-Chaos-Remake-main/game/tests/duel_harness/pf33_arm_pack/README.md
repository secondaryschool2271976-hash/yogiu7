# PF33 arm pack - NOT game data

This directory exists for one reason: to make the PF33 pre-flight refusal fire. It is not a data pack and nothing
should point a real run at it.

`common/db/cards.json` carries two rows whose `internal_id` values (2500, 2501) are ALSO carried by
`res://assets/cards/extra_cards.json`. That is the shadowing condition PF33 refuses: CardDB loads base rows over the
extra pack, so the base row wins and the card is re-typed silently. Measured 26 Dec on card 3004, a base row gave
`category=<missing> subcat=normal` instead of `spell/continuous`, the effect never fired, and the cell read as a card
defect.

HOW TO RUN THE ARM:

    xvfb-run -a $GODOT --path <game> res://tests/duel_harness/duel_harness.tscn -- \
      --data=res://tests/duel_harness/pf33_arm_pack --game=yugi --scenarios=res://tests/duel_harness/core_resp.json

Expected: `== PF33 SHADOWED IDS 2: 2500, 2501` and `!! PRE-FLIGHT REFUSED (PF33)`, exit 2. On a clean pack the same
command prints `== PF33 SHADOWED IDS 0` and runs normally.

WHY IT IS A DIRECTORY AND NOT A FIXTURE: the pre-flight walk takes top-level `*.json` in the directory it is given
(`DirAccess.get_files()`, no recursion), so a directory here is invisible to a census or gate sweep. Do not move these
two rows into a top-level `.json` in this folder: that would put a non-fixture in front of the walk.
