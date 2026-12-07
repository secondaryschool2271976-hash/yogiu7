# The two-client rig, and the measurement it produced on a small box

Written down because the lane that built it stops tomorrow, and because the result it produced is an empty
measurement that must not be cited as evidence about the fix. Both halves belong here: a recipe that records only the
happy path is worth less than one that records where it ran out.

## What it needs

- `build-100` is a BRANCH, not a tag. Check it out by name and fetch it; do not pin a tag.
- The data pack is the MediaFire link in the README. Extract it with a SceneTree script that skips the media files:
  that yields 1191 files, 16 MB. A plain extraction pulls the media and the size becomes the problem.
- The relay: `npm install`, then `PORT=8099 node server.js`.
- One `--import` per worktree before the first run. A second worktree without its own import is the cache family
  from the harness-operations page.
- The launcher takes per-role arguments, one client per role.
- The probe patch is required, and it is identifiable: driver md5 `ad5424b6` at 2350 lines.

The command line, verbatim from the lane that ran it:

    cd /tmp/g && A="--atkplay=1 --atkid=531 --filler=531 --dlgans=1 --dlg_holds=6 --surrender_at=99999 --flagcell=1 --fc_at=940 --fc_seed=0 --fc_summon=0 --fc_every=1" && HOSTARGS="$A" HOSTFR=1150 SECS=95 bash ./spair_ra.sh b100 <tag> 1060 yugi none $A

Logs land at `/tmp/g/<tag>-guest.log` and `/tmp/g/<tag>-host.log`, and `FLAGCELL` is the line to grep. The launcher is
`/tmp/g/spair_ra.sh`, per-role args with the host taking `HOSTARGS`, clients under
`xvfb-run -a -s "-screen 0 1280x720x24"` with `--rendering-driver opengl3 --resolution 640x360 --fixed-fps 60
--rig=scene`, guest frames `F` and host `HOSTFR`.

## What it measured on a 1 CPU box

Both clients start and both reach frame 1060. Then:

- `FLAGCELL` prints `turn=1` with no zones.
- `atkplay` gives up at frame 360 with `NO-SUMMON-CARD`.
- The turn byte never passes.

**This is an EMPTY measurement.** The duel does not reach a summon on that box, so nothing here is evidence about
whether the fix works. It is evidence about the rig's floor: below some amount of CPU the two clients keep
rendering and stop duelling, and a lane that reads the absence of a summon as a card defect will spend the day in the
wrong file.

## Why this page exists

One lane spent an hour and a half today rebuilding this rig from a doc plus a transcript, on a box where the duel
never reaches a summon. The parts that cost it that time were the branch-not-tag detail, the media-skipping
extraction, and the per-worktree import. The part that would have saved it the most is the last section: knowing that
a 1 CPU box produces an empty measurement before blaming the card.
