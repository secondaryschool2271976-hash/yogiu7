# Ship notes: how to verify a build, and the traps that have cost real time

Written 2026-12-08 by the ship lane. Each item below cost a wrong conclusion at least once; the
point of the file is that the next person does not re-derive it.

## Verifying a push to the update feed

`raw.githubusercontent.com` can serve a copy that is **one commit behind** the branch. It happened
twice in one day: a push looked failed because the raw URL still showed the old bytes, and an
earlier reading of the feed reported a version that had already been replaced.

Read it twice, or read it through the API:

    curl -s "https://raw.githubusercontent.com/<owner>/<repo>/update-feed/android_update.json?cb=$RANDOM"
    curl -s "https://api.github.com/repos/<owner>/<repo>/contents/android_update.json?ref=update-feed"

The API view reflects the branch immediately; the raw view lags. A lagging raw copy is a property
of the delivery path, not of the push - do not conclude a push failed from it. Compare the two.

## Running the gate set

- Two overlapping runs got the import step killed (`IMPORT rc=137`), and every step after it then
  reported a failure that had nothing to do with the tree. One gate run was voided this way and its
  `CELLS rc=3` nearly went into a report as a verdict on a commit.
- The symptom to recognise at 2am: `IMPORT rc=137` followed by clean-looking `rc=3`/`rc=2` on every
  later step. Nothing downstream measured the tree, so the run is VOID and is re-run alone; the
  later lines are not a verdict on the commit.
- Quote the harness md5 and the display mode with every verdict. A verdict without the mode is not
  a verdict.
- The duel harness scene tests run bare report `duel_detail_affordance_test.tscn` 7 of 17 checks
  failed and `duel_detail_fit_test.tscn` 4 of 11, with a missing texture at
  `res://autoload/assets.gd:1092` and a "content 3 px, 1 lines" box. The same scenes with
  `-- --data=/tmp/data` are 0 failed. So that red is a harness data requirement, not a product
  defect, and a scene verdict without the data flag is not a verdict.

## The preflight step

`--preflight=<dir>` walks every fixture and refuses the run (`rc=2`, no trailer) on a reject. With
zero rejects there is nothing to refuse, so the process falls through and **runs the default
scenario file** (`tests/duel_harness/redeyes.json`). Its `rc` therefore means two different things
depending on the corpus state. Parse `PRE-FLIGHT WALK complete ... rejects=N` for the fixture
question, and give the fall-through run its own line.

## Indexes and internal ids

`game/tests/check_pool_indices.py` already fails on a duplicate index and on a duplicate
internal_id, and it names the offending rows. It reads `MAX_INDEX` from `card_tables.gd`. Two rows
on one index both load and one is silently wrong when looked up, so this check is not optional.

Index space is narrow: on build-135 the pool runs 1115..2046 with 75 free slots, and lanes assign
from the gaps by hand. Reservations issued by hand have collided twice in one evening; the number
that matters is the one read from the merged file at commit time.

## The feed shape

`game/autoload/update_feed.gd:15` (`DEFAULT_FEED_URL`) is where the app **fetches the feed JSON
from**, not the download link. The download address is the `url` field inside that JSON, and
`open_download()` hands it to `OS.shell_open`, so the player's browser loads it. A MediaFire
`/file/<quickkey>/<filename>/file` page works as that target; the download href inside the page
does not (new host and signature per load), so never bake a download host into the feed.
