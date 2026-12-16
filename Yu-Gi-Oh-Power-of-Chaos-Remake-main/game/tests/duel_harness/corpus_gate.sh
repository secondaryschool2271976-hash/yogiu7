#!/bin/bash
# corpus_gate.sh - the regression gate for the duel-harness corpus.
#
#   corpus_gate.sh <tree-root> [--batch N] [--limit N] [--cells-only]
#
# Takes a candidate tree, runs the STATIC pass over every fixture, then the
# CORPUS in merged batches (one engine start per batch), and returns:
#   0  GREEN  - no RED cell anywhere, static pass clean
#   1  RED    - at least one RED cell or a static failure (the list is printed)
#   2  ERROR  - the gate could not run (missing tree, no fixtures, engine absent)
#
# A RED here means: some cell that carried a claim did not hold. UNMEASURED,
# RECORD and REFUSED are reported but are NOT reds - they are the honest
# "this did not measure" states, and counting them as red would make the gate
# cry wolf until nobody reads it.
#
# Nothing is written into the tree. All output goes to $OUT (default /tmp/corpus_gate).
set -u
#
# RUNTIME LEDGER - superseded numbers stay in the entry, so nobody reads an old figure as current.
#   2026-12-16 12:00  5-9 h   from ~3 s/cell x 6,470 cells. WRONG: cells-per-file does not predict the
#                             cost, per-file SETUP dominates.
#   2026-12-16 12:12  15-16 h from ~30 s/file measured on two samples. Superseded the line above.
#   2026-12-16 12:26  24+ h   from ~50 s/file measured at --batch 2 (2 files per 100 s slice). CURRENT.
#                             The honest figure for the full corpus at 1,757 files, single process,
#                             never parallel. It does not fit a night.

TREE=${1:-}
shift || true
BATCH=20
LIMIT=0
CELLS_ONLY=0
SELF_TEST=0
CHANGED=""
DRY_SELECT=0
RESUME=0
SKIP_FIRST=0
FILES_FROM=""
CENSUS_LOG=""
CENSUS_FILES=""
while [ $# -gt 0 ]; do
  case "$1" in
    --batch) BATCH=$2; shift 2;;
    --limit) LIMIT=$2; shift 2;;
    --cells-only) CELLS_ONLY=1; shift;;
    --files) FILES_FROM=$2; shift 2;;
    --census-log) CENSUS_LOG=$2; shift 2;;
    --census-files) CENSUS_FILES=$2; shift 2;;
    --self-test) SELF_TEST=1; shift;;
    --changed) CHANGED=$2; shift 2;;
    --dry-select) DRY_SELECT=1; shift;;
    --resume) RESUME=1; shift;;
    --skip-first) SKIP_FIRST=$2; shift 2;;
    *) echo "unknown option $1" >&2; exit 2;;
  esac
done

[ -z "$TREE" ] && { echo "usage: corpus_gate.sh <tree-root> [--batch N] [--limit N]" >&2; exit 2; }
GAME="$TREE/Yu-Gi-Oh-Power-of-Chaos-Remake-main/game"
HD="$GAME/tests/duel_harness"
GODOT=${GODOT:-/tmp/godotbin/Godot_v4.7.2-stable_linux.x86_64}
DATA=${DATA:-/tmp/data/data}
OUT=${OUT:-/tmp/corpus_gate}
# ONE MATCHER, THREE READERS (parent order 2026-12-16). The verdict token is the one that FOLLOWS THE
# COMPLETE CELL NAME - immediately after the name's closing quote - and NOT the first verdict-shaped
# token anywhere in the line. A cell named "probe CONTROL (must fail)" used to have its true RED read as
# CONTROL, so neither the RED count nor the UNPARSED check saw it and the gate could return GREEN on a
# red cell. It existed as three copies of the same regex before this line; now it exists once.
CELL_VERDICT_RE=$(printf '%s' "'\\s+(CONTROL BROKEN|GREEN|RED|UNMEASURED|RECORD|REFUSED|CONTROL)\\s*\\(")
# ONE FILE-END MATCHER, TWO READERS (parent order 2026-12-16). '== FILE END GROUP' also starts with
# '== FILE END', and counting it made one group trailer pay for one unfinished file in the batch-cut
# test while the resume path had already been fixed for the same thing. It existed twice; now once.
count_file_ends() { grep -c '^== FILE END path=' "$1" 2>/dev/null | head -1; }
[ -d "$HD" ] || { echo "GATE ERROR: no harness at $HD" >&2; exit 2; }
[ -x "$GODOT" ] || { echo "GATE ERROR: no engine at $GODOT" >&2; exit 2; }
# A DEFAULT THAT POINTS NOWHERE IS WORSE THAN NO DEFAULT (parent order 2026-12-16). The data directory used
# to default to /tmp/data/data, which does not exist on every box; a run with no pack still produces a RESULT
# line with real-looking cell counts, and on 2026-12-16 one such run reported a card as RED on main when the
# cell is green with the pack. Refuse, in the same family as the missing-tree and missing-engine refusals.
[ -d "$DATA" ] || { echo "GATE ERROR: the data directory $DATA does not exist - a run without a pack produces numbers that look real and are not. Set DATA." >&2; exit 2; }
mkdir -p "$OUT" || exit 2

# ONE RUN SCOPE (parent order 2026-12-16): --resume continues the SAME run. The run id is created once and every
# batch log carries it plus a monotonic ordinal, so a resumed run can never overwrite an earlier batch's log.
if [ "$RESUME" = "1" ] && [ -f "$OUT/run_id" ]; then
  RUNID=$(cat "$OUT/run_id")
else
  RUNID=$(date +%Y%m%d-%H%M%S)
  echo "$RUNID" > "$OUT/run_id"
  echo 0 > "$OUT/batch_ord"
fi
# THE ONE VERDICT PARSER (parent order 2026-12-16). Every reader of a CELL line calls verdict_of(),
# defined once in this file. CONTROL BROKEN is a MULTIWORD verdict and is named explicitly: before this
# it fell through to UNPARSED, so a broken control read as neither red nor broken.
cat > "$OUT/cell_parse.py" <<'PYPARSE_END'
# A CELL line is:  == CELL '<complete name>' <VERDICT> (<details>)
# The verdict is the token that FOLLOWS THE COMPLETE NAME, immediately after the name's closing quote -
# never the first verdict-shaped token in the line, which may sit inside the quoted name.
VERDICT_WORDS = ("CONTROL BROKEN", "GREEN", "RED", "UNMEASURED", "RECORD", "REFUSED", "CONTROL")


def verdict_of(pat, line):
    """The verdict word of a CELL line, or None when the line carries none."""
    if not line.startswith("== CELL "):
        return None
    m = pat.search(line)
    return m.group(1) if m else None
PYPARSE_END
# A SYNTHETIC LOG CAN DRIVE THE WHOLE CENSUS (parent order 2026-12-16): a rule about what a log MEANS is
# testable by writing the log, with no engine run. The static and corpus phases are skipped for it.
CENSUS_ONLY=0
if [ -n "${CENSUS_LOG:-}" ]; then
  cp "$CENSUS_LOG" "$OUT/run.log" || exit 2
  STATIC_PROBLEMS=0; elapsed=0; CENSUS_ONLY=1; started=$(date +%s)
  # THE CENSUS ENTRY POINT OWNS THE SAME RUN SCOPE AS A REAL RUN (parent order 2026-12-16). It skips the corpus
  # phase, so the roster, files.run and run_selection.txt were never built here - and finish_census reads RUN_TOTAL
  # under `set -u`, so `--census-log` died at the RESULT line with "RUN_TOTAL: unbound variable" on a log it had
  # parsed perfectly. A synthetic log is how every rule in this file is falsified, so a broken entry point makes
  # every later fix unfalsifiable. THE ROSTER IS THE LOG'S OWN PATHS (a path that STARTed or ENDed), because that
  # is all a synthetic log knows; --census-files supplies a selection instead, which is how the identity check is
  # falsified without an engine.
  if [ -n "${CENSUS_FILES:-}" ]; then
    cp "$CENSUS_FILES" "$OUT/run_selection.txt" || exit 2
  else
    python3 - "$OUT/run.log" > "$OUT/run_selection.txt" <<'PYCEN'
import re, sys
seen, out = set(), []
for line in open(sys.argv[1], encoding="utf-8", errors="replace"):
    if line.startswith("== FILE END") and "GROUP" in line:
        continue
    m = re.match(r"== FILE (?:START|END) path=(\S+)", line)
    if m:
        p = m.group(1)
        if p not in seen:
            seen.add(p); out.append(p)
sys.stdout.write("".join(l + "\n" for l in out))
PYCEN
  fi
  cp "$OUT/run_selection.txt" "$OUT/files.run"
  N=$(grep -c . "$OUT/files.run" || true)
  N=${N:-0}
  RUN_TOTAL=$N
  echo "== CENSUS-LOG $(basename "$CENSUS_LOG") -> $N path(s) in the roster"
fi

if [ "$CENSUS_ONLY" = "0" ]; then
if [ "$SELF_TEST" = "1" ]; then
  # THE FALSIFICATION, INSIDE THE GATE (parent order 2026-12-16). Break a known card on a path a known
  # cell ASSERTS, run the gate, and require RED naming that cell; then restore and prove the restore.
  # A break somewhere the cell does not assert reads GREEN and is NOT a falsification - measured twice
  # on 2026-12-16 before the third break landed.
  SRC="$GAME/duel/core/custom_effects_monsters_1.gd"
  FIX="exodia_2660_atk_lp.json"
  CELL_HINT="E2660-1"
  [ -f "$SRC" ] || { echo "SELF-TEST ERROR: no $SRC" >&2; exit 2; }
  BAK=$(mktemp) || exit 2
  cp "$SRC" "$BAK" || exit 2
  BEFORE=$(md5sum "$SRC" | cut -d' ' -f1)
  # THE BEFORE ARM RUNS BEFORE THE BREAK (parent order 2026-12-16). It was written after the break in the
  # first cut of this patch, so it measured the broken card and failed with the break's own red - the arm
  # that exists to prove the target was green all along was reading the mutant. The order is the whole point:
  # clean run, then break, then the same run, then restore.
  echo "$FIX" > "$OUT/self_files.txt"
  OUT="$OUT/selftest_pre" FILES_FROM="$OUT/self_files.txt" bash "$0" "$TREE" --files "$OUT/self_files.txt" > "$OUT/selftest_pre.log" 2>&1
  pre_rc=$?
  if [ "$pre_rc" != "0" ]; then
    cp "$BAK" "$SRC"; rm -f "$BAK"
    echo "SELF-TEST FAILED: the target cell does not pass on the CLEAN tree (gate rc=$pre_rc) - a red after the break would prove nothing. See $OUT/selftest_pre.log" >&2
    tail -5 "$OUT/selftest_pre.log" >&2
    exit 2
  fi
  echo "SELF-TEST before arm: the target cell passes on the clean tree (gate rc=0)"
  python3 - "$SRC" <<'PYB'
import re, sys
p = sys.argv[1]
lines = open(p, encoding="utf-8").read().split("\n")
hit = -1
for i, ln in enumerate(lines):
    if "Lose 1000 LP" in ln:
        for j in range(i + 1, min(i + 4, len(lines))):
            if "damage(duel, turn_p, 1000, false)" in lines[j]:
                hit = j
                break
    if hit >= 0:
        break
if hit < 0:
    print("SELF-TEST: the break line is not in this tree any more - update the self-test before trusting a green", file=sys.stderr)
    sys.exit(3)
lines[hit] = lines[hit].replace("1000, false)", "0, false)  # SELF-TEST BREAK", 1)
open(p, "w", encoding="utf-8").write("\n".join(lines))
PYB
  rc_break=$?
  if [ "$rc_break" != "0" ]; then cp "$BAK" "$SRC"; rm -f "$BAK"; echo "SELF-TEST: cannot apply the break (rc=$rc_break) - the self-test itself is stale" >&2; exit 2; fi
  echo "$FIX" > "$OUT/self_files.txt"
  OUT="$OUT/selftest" FILES_FROM="$OUT/self_files.txt" bash "$0" "$TREE" --files "$OUT/self_files.txt" > "$OUT/selftest.log" 2>&1
  st_rc=$?
  cp "$BAK" "$SRC"; rm -f "$BAK"
  AFTER=$(md5sum "$SRC" | cut -d' ' -f1)
  [ "$BEFORE" = "$AFTER" ] || { echo "SELF-TEST ERROR: the card file was NOT restored (md5 $BEFORE -> $AFTER) - stop and check the tree by hand" >&2; exit 2; }
  # THE TARGET'S OWN VERDICT MUST BE RED, NOT A SUBSTRING ANYWHERE IN THE OUTPUT (parent order
  # 2026-12-16): rc 1 plus the hint appearing in a static failure used to satisfy this, so a gate that
  # never measured the cell could pass its own falsification. Parsed with the gate's own parser.
  # THE TARGET IS READ FROM THE CHILD'S OWN run.log, not from its summary: the summary's red list prints
# "'name' RED (...)" with no "== CELL " prefix, so a parser that only accepts CELL lines finds nothing there
# and the arm fails while the gate is working perfectly (measured 2026-12-16 on the first run of this arm).
SELFTEST_CELLS="$OUT/selftest/run.log"
[ -f "$SELFTEST_CELLS" ] || SELFTEST_CELLS="$OUT/selftest.log"
TARGET_RED=$(python3 - "$SELFTEST_CELLS" "$CELL_VERDICT_RE" "$OUT/cell_parse.py" "$CELL_HINT" <<'PYST'
import re, sys
exec(open(sys.argv[3], encoding="utf-8").read())
pat = re.compile(sys.argv[2])
hint = sys.argv[4]
ok = 0
for line in open(sys.argv[1], encoding="utf-8", errors="replace"):
    if verdict_of(pat, line) == "RED" and hint in line:
        ok = 1
print(ok)
PYST
)
  if [ "$st_rc" = "1" ] && [ "$TARGET_RED" = "1" ]; then
    echo "SELF-TEST broke the value the cell ASSERTS: card 2660's clause 'Lose 1000 LP' on the turn player, changed 1000 -> 0."
    echo "  $CELL_HINT asserts p0's LP total, so that number is on its measured path. A break elsewhere (the activation"
    echo "  gate, the ATK gain) reads GREEN and is NOT a falsification - measured twice on 2026-12-16."
    OUT="$OUT/selftest_post" FILES_FROM="$OUT/self_files.txt" bash "$0" "$TREE" --files "$OUT/self_files.txt" > "$OUT/selftest_post.log" 2>&1
    post_rc=$?
    if [ "$post_rc" != "0" ]; then
      echo "SELF-TEST FAILED: after restoring the source the target cell still does not pass (gate rc=$post_rc) - the restore is not proven. See $OUT/selftest_post.log" >&2
      tail -5 "$OUT/selftest_post.log" >&2
      exit 2
    fi
    echo "SELF-TEST after arm: with the source restored the target cell passes again (gate rc=0)"
    echo "SELF-TEST PASSED: target RED with its own verdict after the break, GREEN before and after, tree restored (md5 $AFTER)"
    exit 0
  fi
  echo "SELF-TEST FAILED: a deliberately broken card did not produce a RED naming $CELL_HINT (gate rc=$st_rc) - the gate is not fit to report a green" >&2
  tail -5 "$OUT/selftest.log" >&2
  exit 2
fi

# ------------------------------------------------------- per-change selection
# WHICH FIXTURES CAN A CHANGE POSSIBLY MOVE? The ids that appear in the change, matched against the
# fixtures' own text. A shared engine file has no card ids, so it selects EVERYTHING and the gate says
# so with a number instead of quietly running a subset (parent order 2026-12-16).
if [ -n "$CHANGED" ]; then
  SEL=$(mktemp) || exit 2
  python3 - "$TREE" "$CHANGED" "$HD" > "$SEL" <<'PYC'
import re, subprocess, sys, glob, os, json
tree, rev, hd = sys.argv[1], sys.argv[2], sys.argv[3]
STRUCTURAL = re.compile(r"(duel/(core|ui)/(duel|duel_port_|duel_cmds|custom_duel_ops|custom_card_effects|duel_presentation)|autoload/).*\.gd$")
CARD_KEYS = {"card","cards","pick_ids","hand","deck","fusion","extra","deck_extra","deck_only",
             "grave","gy_post","banish","targets","pool","ids","summon_post"}
def ids_of(o, out, key=None):
    if isinstance(o, dict):
        for k, v in o.items(): ids_of(v, out, k)
    elif isinstance(o, list):
        for v in o: ids_of(v, out, key)
    elif isinstance(o, int) and key in CARD_KEYS and 100 <= o <= 99999:
        out.add(o)
try:
    files = subprocess.run(["git","-C",tree,"diff","--name-only",rev+"~1",rev], capture_output=True, text=True, check=True).stdout.split()
    diff = subprocess.run(["git","-C",tree,"diff",rev+"~1",rev,"--"], capture_output=True, text=True, check=True).stdout
except Exception as e:
    print("CHANGED-ERROR %s" % e); sys.exit(2)
fixtures = sorted(os.path.basename(f) for f in glob.glob(os.path.join(hd, "*.json")))
cardids = {}
for f in fixtures:
    try: d = json.load(open(os.path.join(hd, f), encoding="utf-8"))
    except Exception: continue
    s = set(); ids_of(d, s); cardids[f] = s
shared = [f for f in files if STRUCTURAL.search(f)]
# ids only from lines the commit CHANGED - context lines carry every neighbouring card id
changed = "\n".join(l for l in diff.splitlines() if l[:1] in "+-" and not l.startswith(("+++","---")))
raw = set(int(x) for x in re.findall(r"(?<![0-9])([0-9]{3,5})(?![0-9])", changed))
# a staple id (Polymerization and friends) appears in hundreds of fixtures and selects the corpus by
# itself; an id that matches more than 50 fixtures says nothing about THIS change.
ubiq = {i for i in raw if sum(1 for s in cardids.values() if i in s) > 50}
ids = raw - ubiq
if shared:
    sel = fixtures
    why = "STRUCTURAL %s - the whole corpus" % ", ".join(os.path.basename(x) for x in shared[:2])
else:
    sel = sorted(f for f, s in cardids.items() if s & ids)
    why = "card ids %d (dropped %d ubiquitous) -> %d fixtures" % (len(ids), len(ubiq), len(sel))
print("CHANGED-INFO files=%d %s" % (len(files), why), file=sys.stderr)
for f in sel:
    print(f)
PYC
  grep -q '^CHANGED-ERROR' "$SEL" && { echo "GATE ERROR: cannot read the change: $(grep '^CHANGED-ERROR' "$SEL")" >&2; exit 2; }
  grep -v '^CHANGED-' "$SEL" > "$OUT/changed_files.txt"
  echo "== CHANGED $CHANGED -> $(wc -l < "$OUT/changed_files.txt") fixture(s)"
  if [ "$DRY_SELECT" = "1" ]; then echo "== DRY SELECT (nothing ran)"; exit 0; fi
  FILES_FROM="$OUT/changed_files.txt"
fi

echo "== GATE tree=$TREE batch=$BATCH $(date -Is)"

# ---------------------------------------------------------------- static pass
# No engine. Catches a fixture that cannot load and a step op the harness has no
# dispatch for - the two shapes that produced a verdict on a route that never ran.
python3 - "$HD" "${FILES_FROM:-}" > "$OUT/static.txt" 2>&1 <<'PY'
import json, glob, os, sys
hd = sys.argv[1]
only = sys.argv[2] if len(sys.argv) > 2 and sys.argv[2] else ""
SEQ_OPS = {"activate","banish_pile","bounce","destroy","end_turn","hand_activate",
           "next_turn","normal_summon","resolve","send_gy","ss_by_id","st_menu"}
bad, files, cells, skipped = [], [], 0, []
# SKIPPED BY NAME **AND** BY ABSENCE (parent ruling 2026-12-16): a data table that
# happens to live in this directory is not a broken fixture, but the skip is printed
# every run so the list cannot grow quietly into a hole. A file on this list that ever
# gains a scenarios array runs again automatically - the skip needs BOTH.
SKIP_NAMES = {"choice_cases.json", "choice_controls.json", "kitab_cases.json"}
if only:
    # PER-CHANGE MODE: check only the files the caller named, so the static pass costs
    # the change's own files instead of the whole corpus.
    want = [os.path.basename(l.strip()) for l in open(only) if l.strip()]
    paths = [os.path.join(hd, w) for w in want]
else:
    paths = sorted(glob.glob(os.path.join(hd, "*.json")))
for f in paths:
    name = os.path.basename(f)
    try:
        d = json.load(open(f))
    except Exception as e:
        bad.append("%s: NOT VALID JSON (%s)" % (name, e)); continue
    if not isinstance(d, dict) or not isinstance(d.get("scenarios"), list):
        if name in SKIP_NAMES:
            skipped.append(name); continue
        bad.append("%s: no top-level scenarios array" % name); continue
    if name in SKIP_NAMES:
        skipped.append(name + " (RAN: it has a scenarios array now)")
    files.append(name)
    seen = set()
    for sc in d["scenarios"]:
        if not isinstance(sc, dict):
            bad.append("%s: a scenario is not an object" % name); continue
        cells += 1
        n = str(sc.get("name", ""))
        if n in seen:
            bad.append("%s: duplicate cell name '%s'" % (name, n[:60]))
        seen.add(n)
        act = sc.get("act")
        if isinstance(act, dict) and str(act.get("kind", "")) == "seq":
            for st in (act.get("steps") or []):
                if isinstance(st, dict):
                    op = str(st.get("op", "activate"))
                    if op not in SEQ_OPS:
                        bad.append("%s: cell '%s' declares seq op '%s', which the SEQ dispatch does not have"
                                   % (name, n[:50], op))
print("STATIC files=%d cells=%d problems=%d skipped_by_name=%d (%s)" % (len(files), cells, len(bad), len(skipped), ", ".join(skipped) if skipped else "none"))
for b in bad:
    print("  !! " + b)
PY
grep -q '^STATIC' "$OUT/static.txt" || { echo "GATE ERROR: static pass did not complete"; sed -n '1,20p' "$OUT/static.txt"; exit 2; }
STATIC_LINE=$(grep '^STATIC' "$OUT/static.txt")
STATIC_PROBLEMS=$(echo "$STATIC_LINE" | sed -n 's/.*problems=\([0-9]*\).*/\1/p')
echo "== $STATIC_LINE"
[ "$STATIC_PROBLEMS" != "0" ] && grep '^  !!' "$OUT/static.txt" | sed -n '1,40p'

# ------------------------------------------------------------------ the corpus
python3 - "$HD" > "$OUT/files.txt" <<'PY'
import json, glob, os, sys
hd = sys.argv[1]
for f in sorted(glob.glob(os.path.join(hd, "*.json"))):
    try: d = json.load(open(f))
    except Exception: continue
    if isinstance(d, dict) and isinstance(d.get("scenarios"), list):
        print("res://tests/duel_harness/" + os.path.basename(f))
PY
TOTAL_FILES=$(wc -l < "$OUT/files.txt")
[ "$TOTAL_FILES" -eq 0 ] && { echo "GATE ERROR: no fixtures found"; exit 2; }
if [ -n "$FILES_FROM" ]; then
  : > "$OUT/files.run"
  # AN ENTRY THAT NAMES NO FIXTURE IS A USAGE ERROR, NOT AN EMPTY CORPUS (2026-12-16): an absolute
  # path in the --files list used to become res://tests/duel_harness//tmp/..., the runner reported a
  # missing file, and the gate then died with "no CELL verdicts at all" - a message that blames an
  # empty corpus for a path form and sends the next reader to the wrong place. Resolve absolute,
  # tree-relative and res:// entries, and refuse by NAME here instead.
  HDIR=$(python3 - "$TREE" <<'PYHD'
import glob, os, sys
h = glob.glob(os.path.join(sys.argv[1], "*", "game", "tests", "duel_harness"))
print(h[0] if h else "")
PYHD
)
  while read -r f; do
    [ -z "$f" ] && continue
    case "$f" in
      res://*) rp="$f"; fp="$HDIR/${f#res://tests/duel_harness/}";;
      /*)      fp="$f"; rp="res://tests/duel_harness/${f##*/}";;
      *)       fp="$HDIR/${f##*/}"; rp="res://tests/duel_harness/${f##*/}";;
    esac
    [ -f "$fp" ] || { echo "GATE ERROR: --files entry '$f' names no fixture: looked for '$fp' (a list entry must be a res:// path, an absolute path, or a fixture file name)" >&2; exit 2; }
    echo "$rp" >> "$OUT/files.run"
  done < "$FILES_FROM"
elif [ "$LIMIT" -gt 0 ]; then head -n "$LIMIT" "$OUT/files.txt" > "$OUT/files.run"; else cp "$OUT/files.txt" "$OUT/files.run"; fi
# A FULL CORPUS RUN TAKES HOURS AND THIS BOX DOES NOT KEEP A PROCESS BETWEEN RUNS, so the run is
# RESUMABLE: --resume skips the files whose FILE END is already in $OUT/run.log and continues from
# there, batch by batch. Same $OUT across wakes, or it starts over.
if [ "$RESUME" = "1" ] && [ -f "$OUT/run.log" ]; then
  # '== FILE END GROUP' also contains '== FILE END', and counting it inflated the resume offset by one
# per batch: files were skipped as "done" without ever running (measured 2026-12-16, 34 real file ends
# read as 51). Count the per-file line only.
  DONE=$(count_file_ends "$OUT/run.log")
  DONE=${DONE:-0}
  [ "$DONE" -gt 0 ] && { tail -n +$((DONE+1)) "$OUT/files.run" > "$OUT/files.tmp" && mv "$OUT/files.tmp" "$OUT/files.run"; echo "== RESUME from file $((DONE+1))"; }
fi
# A FILE THAT NEEDS MORE THAN ONE SLICE CAN NEVER COMPLETE UNDER A 120 s BASH CAP, so it must be
# SKIPPED BY NAME rather than stall the run for ever. It is recorded as not measured with the reason -
# never as a pass and never silently dropped (2026-12-16).
if [ "${SKIP_FIRST:-0}" -gt 0 ]; then
  head -n "$SKIP_FIRST" "$OUT/files.run" | while read -r f; do echo "SKIPPED-NOT-MEASURED $f : exceeds the slice budget (a single run cannot finish it under a 120 s cap)" >> "$OUT/skipped.txt"; done
  tail -n +$((SKIP_FIRST+1)) "$OUT/files.run" > "$OUT/files.tmp" && mv "$OUT/files.tmp" "$OUT/files.run"
  echo "== SKIPPED $SKIP_FIRST file(s), recorded in $OUT/skipped.txt"
fi
N=$(wc -l < "$OUT/files.run")
# THE RUN'S OWN TOTAL AND ITS FROZEN SELECTION: a resumed invocation sees only the remaining paths, so the number
# the RESULT line reports has to be the one the run selected, and the selection has to be the one the run froze.
if [ "$RESUME" = "1" ] && [ -f "$OUT/run_total" ]; then
  RUN_TOTAL=$(cat "$OUT/run_total")
else
  echo "$N" > "$OUT/run_total"
  cp "$OUT/files.run" "$OUT/run_selection.txt"
fi
RUN_TOTAL=${RUN_TOTAL:-$N}
echo "== CORPUS files=$N of $TOTAL_FILES batch=$BATCH"

: > "$OUT/reds.txt"
# --resume APPENDS: truncating the log here is what made every resumed slice start its own count and
# made "3 files done" mean "3 files in the last slice" (measured 2026-12-16).
[ "$RESUME" = "1" ] || : > "$OUT/run.log"
# ONE TIMEOUT MUST NOT POISON THE REST (parent order 2026-12-16). The harness refuses to run beside a
# live Godot, so a killed batch that leaves a child behind makes every later batch exit 3 and report
# nothing. Kill our own children, then prove the box is clean before starting a batch.
# A ZOMBIE IS NOT A RUNNING ENGINE (measured 2026-12-16): three defunct Godot processes from killed
# batches sat in /proc, pgrep counted them, and this check refused every later batch while the harness
# itself said "no other Godot process alive". Scan /proc, skip state Z, and never match this script.
live_godot() {
  local n=0
  for d in /proc/[0-9]*; do
    [ -r "$d/cmdline" ] || continue
    tr '\0' ' ' < "$d/cmdline" 2>/dev/null | grep -q 'Godot_v4\..*-stable_linux.*--path' || continue
    [ "$(awk '{print $3}' "$d/stat" 2>/dev/null)" = "Z" ] && continue
    n=$((n+1))
  done
  echo "$n"
}
kill_godot() {
  local d killed=""
  for d in /proc/[0-9]*; do
    [ -r "$d/cmdline" ] || continue
    tr '\0' ' ' < "$d/cmdline" 2>/dev/null | grep -q 'Godot_v4\..*-stable_linux.*--path' || continue
    [ "$(awk '{print $3}' "$d/stat" 2>/dev/null)" = "Z" ] && continue
    killed="$killed $(basename "$d")"
    kill -9 "$(basename "$d")" 2>/dev/null
  done
  # NAME WHAT WAS KILLED (parent order 2026-12-16). A leftover engine from a killed batch makes the
  # harness refuse every later run, and "1 other process" without a pid costs the next reader the same
  # twenty minutes it cost us. The harness's own refusal table carries the age and the args.
  if [ -n "$killed" ]; then echo "== ENGINE KILLED pid(s):$killed - a leftover engine from a killed batch makes the harness refuse to run"; fi
  sleep 1
}
# THE GATE'S OWN DEATH MUST NOT LEAVE AN ENGINE BEHIND (parent order 2026-12-16): killed on exit, on
# INT and on TERM, so a wall clock or a CI cancel cannot poison the next run.
trap 'kill_godot' EXIT INT TERM
box_is_clean() { [ "$(live_godot)" = "0" ]; }

done_files=0; started=$(date +%s)
while [ "$done_files" -lt "$N" ]; do
  BATCH_LIST=$(tail -n +$((done_files+1)) "$OUT/files.run" | head -n "$BATCH" | tr '\n' ',' | sed 's/,$//')
  nb=$(tail -n +$((done_files+1)) "$OUT/files.run" | head -n "$BATCH" | wc -l)
  ORD=$(cat "$OUT/batch_ord" 2>/dev/null || echo 0); ORD=$((ORD+1)); echo "$ORD" > "$OUT/batch_ord"
  BLOG="$OUT/batch_${RUNID}_${ORD}.log"
  kill_godot
  box_is_clean || { echo "GATE ERROR: another Godot from this tree is still alive after cleanup - refusing to run a batch beside it" >&2; exit 2; }
  # A KILLED BATCH MUST NOT LOSE THE FILES IT ALREADY FINISHED (parent order 2026-12-16): the batch is
  # appended to run.log AS IT RUNS, so a kill costs at most the file in flight and --resume still knows
  # which files reached FILE END. The per-batch copy is cut back out of run.log afterwards.
  blog_start=$(wc -l < "$OUT/run.log")
  timeout 900 stdbuf -o0 xvfb-run -a "$GODOT" --path "$GAME" \
    --manifest-url=http://127.0.0.1:1/manifest.json res://tests/duel_harness/duel_harness.tscn -- \
    --data="$DATA" --game=yugi --scenarios="$BATCH_LIST" >> "$OUT/run.log" 2>&1
  rc=$?
  sed -n "$((blog_start+1)),\$p" "$OUT/run.log" > "$BLOG"
  # a batch that did not reach FILE END for a file is a CUT, and a cut is red:
  # a file that never finished is not a file that passed.
  cut=$(( nb - $(count_file_ends "$BLOG") ))
[ "${cut:-0}" -lt 0 ] && cut=0
  # PF21 IS A PROBLEM, NOT A WARNING (parent order 2026-12-16): a cell whose expectation names a player
  # its own declarations never gave the card to cannot be measuring what it claims. The harness already
  # counts these (pf21_warn in the trailer); the gate charges them.
  PF21=$(grep -oE "pf21_warn=[0-9]+" "$BLOG" | tail -1 | cut -d= -f2)
  if [ -n "${PF21:-}" ] && [ "$PF21" != "0" ]; then
    grep -E '^== PF21' "$BLOG" | head -5 >> "$OUT/reds.txt"
    echo "PF21 batch@$done_files warnings=$PF21 (a cell asserts a player its declarations never gave the card to)" >> "$OUT/reds.txt"
  fi
  python3 - "$BLOG" "$OUT/reds.txt" "$CELL_VERDICT_RE" "$OUT/cell_parse.py" <<'PY2'
import re, sys
exec(open(sys.argv[4], encoding="utf-8").read())
log, reds = sys.argv[1], sys.argv[2]
pat = re.compile(sys.argv[3])
with open(log, encoding="utf-8", errors="replace") as fh, open(reds, "a", encoding="utf-8") as out:
    for line in fh:
        if not line.startswith("== CELL "):
            continue
        # the verdict is the word just before the trailing parenthetical; the cell NAME may contain
        # quotes and apostrophes, so it is never split on
        if verdict_of(pat, line) == "RED":
            out.write(line[8:].strip() + "\n")
PY2
  if [ "${cut:-0}" != "0" ]; then
    # A BATCH THE CLOCK TOOK IS VISIBLE IN THE LOG, not inferred from a missing line: a file that did
    # not reach FILE END is neither a pass nor a fail, and silence reads as a pass to the next reader.
    echo "== BATCH CUT batch@$done_files files_not_finished=$cut (the clock took this batch: these files did NOT finish and are not passes)" >> "$OUT/run.log"
  fi
  if [ "$cut" != "0" ] || [ "$rc" = "124" ]; then
    echo "CUT batch@$done_files rc=$rc files_not_finished=$cut" >> "$OUT/reds.txt"
  fi
  kill_godot
  done_files=$((done_files+nb))
  echo "   .. $done_files/$N files, reds so far $(wc -l < "$OUT/reds.txt")"
done
fi
elapsed=$(( $(date +%s) - started ))
# THE HARNESS ALREADY SAID THE PACK WAS NOT VERIFIED - THE GATE MUST READ IT (parent order 2026-12-16). With both
# catalogs present and the engine tables missing, the harness prints PF12 UNVERIFIED and CONTINUES; the Core loader
# then returns null and startup failure is labelled INSTRUMENT rather than a card finding. Honest at the cell level,
# and still a run whose numbers are about the environment. A run that says its pack is unverified has told you it
# cannot answer the question, so this refuses instead of reporting.
if grep -q "PF12 UNVERIFIED" "$OUT/run.log" 2>/dev/null; then
  echo "GATE ERROR: the harness reported PF12 UNVERIFIED - the pack has catalogs but no engine tables, so no cell in this run can answer a question about the game. Fix the pack, not the gate." >&2
  exit 2
fi

finish_census() {
# ------------------------------------------------------------------ the run's verdict map
# ONE RUN SCOPE, KEYED BY (PATH, CELL NAME) (parent order 2026-12-16). PF21 is emitted per batch and a cut
# attempt followed by a successful retry puts the same cell in the log twice, so counters cannot be trusted.
# The durable state is a MAP rebuilt from run.log at the end of every invocation:
#   - a cell's verdict is recorded only when its file reached its OWN FILE END in that batch; a verdict from
#     a batch that did not finish is DISCARDED, because an unfinished attempt is not evidence;
#   - a later finished attempt for the same (path, name) REPLACES the earlier one - never two verdicts for
#     one cell;
#   - a path is FINISHED once it has a FILE END in any batch of the run, CUT otherwise;
#   - RED, CONTROL BROKEN, the red list, PF21 and the counts are computed here, never incremented during the
#     run. Rebuilding from run.log IS the reconciliation: a FILE END whose cells never reached an earlier
#     state append is replayed from the log rather than lost.
read -r GREEN RED UNM REC REF CTL BRK CELLS_SEEN FIN PF21N SCOPE_CHANGED <<< $(python3 - "$OUT/run.log" "$CELL_VERDICT_RE" "$OUT/cell_parse.py" "$OUT/red_list.txt" "$OUT/run_selection.txt" "$OUT/files.run" <<'PY3'
import re, sys, os, collections
exec(open(sys.argv[3], encoding="utf-8").read())
log, pat_s, redlist, selection, pending = sys.argv[1], sys.argv[2], sys.argv[4], sys.argv[5], sys.argv[6]
pat = re.compile(pat_s)
state, paths = {}, {}
cur_path, cur_cells = None, []
pf21 = 0
for line in open(log, encoding="utf-8", errors="replace"):
    line = line.rstrip("\n")
    if line.startswith("== FILE START "):
        m = re.search(r"path=(\S+)", line)
        cur_path, cur_cells = (m.group(1) if m else None), []
    elif line.startswith("== CELL ") and cur_path:
        v = verdict_of(pat, line) or "UNPARSED"
        nm = re.match(r"== CELL '(.*)' " + re.escape(v), line)
        cur_cells.append((nm.group(1) if nm else line[8:120], v, line[8:].strip()))
    elif line.startswith("== FILE END") and "GROUP" not in line:
        m = re.search(r"path=(\S+)", line)
        p = m.group(1) if m else cur_path
        if p:
            paths[p] = True
            for name, v, raw in cur_cells:
                state[(p, name)] = (v, raw)
        cur_cells = []
    m2 = re.search(r"pf21_warn=(\d+)", line)
    if m2:
        pf21 += int(m2.group(1))
c = collections.Counter(v for v, _ in state.values())
reds = [raw for (v, raw) in state.values() if v in ("RED", "CONTROL BROKEN")]
with open(redlist, "w", encoding="utf-8") as out:
    out.write("\n".join(reds) + ("\n" if reds else ""))
# IDENTITY BY BASENAME, because the harness prints res://... while the selection holds filesystem paths.
# Safe only because the tree identity is fixed for the run: two different directories holding the same file
# name would otherwise collide silently, which is the same bare-name bug the driver has in preflight.
scope_changed = 0
try:
    sel = {os.path.basename(l.strip()) for l in open(selection, encoding="utf-8") if l.strip()}
    known = {os.path.basename(x) for x in paths}
    try:
        known |= {os.path.basename(l.strip()) for l in open(pending, encoding="utf-8") if l.strip()}
    except FileNotFoundError:
        pass
    for p in known:
        if p not in sel:
            scope_changed = 1
except FileNotFoundError:
    pass
print(c["GREEN"], c["RED"], c["UNMEASURED"], c["RECORD"], c["REFUSED"], c["CONTROL"],
      c["CONTROL BROKEN"], sum(c.values()), len(paths), pf21, scope_changed)
PY3
)
# A RUN THAT PRODUCED NO VERDICTS IS NOT GREEN. This is the failure the falsification caught on
# 2026-12-16: a parser that counted nothing read as a clean tree while a card was deliberately broken.
if [ "$CELLS_SEEN" = "0" ]; then echo "GATE ERROR: the run produced no CELL verdicts at all - an empty run is not a pass" >&2; exit 2; fi
UNPARSED=$(python3 - "$OUT/run.log" "$CELL_VERDICT_RE" "$OUT/cell_parse.py" <<'PY4'
import re, sys
exec(open(sys.argv[3], encoding="utf-8").read())
pat = re.compile(sys.argv[2])
n = 0
for line in open(sys.argv[1], encoding="utf-8", errors="replace"):
    if line.startswith("== CELL ") and verdict_of(pat, line) is None:
        n += 1
print(n)
PY4
)
[ "$UNPARSED" != "0" ] && { echo "GATE ERROR: $UNPARSED cell line(s) carried no verdict this parser understands - refusing to call that green" >&2; exit 2; }
JUDGED=$(( GREEN + RED ))
if [ "$JUDGED" = "0" ]; then
  echo "== NO JUDGED CLAIMS: 0 cells carried a judged pass or fail ($REC record, $REF refused, $UNM unmeasured, $BRK control-broken) - this run measured fixture states and validated nothing" >&2
fi
# INCOMPLETE IS ITS OWN OUTCOME (parent order 2026-12-16). A selected path that never reached its own FILE
# END is neither a pass nor a fail, and "the clock took it" must not be readable as success. A cut that is
# later recovered stops counting, because FIN is counted from run.log: only paths still missing at the end
# make the run INCOMPLETE. PF21 is the RUN's total, summed from run.log's own trailers, so a resumed batch
# is not blind to a warning the earlier one emitted. Neither number is read from reds.txt any more.
INCOMPLETE=$(( RUN_TOTAL - FIN )); [ "$INCOMPLETE" -lt 0 ] && INCOMPLETE=0
CUTS=$INCOMPLETE
echo "== GATE RESULT run=$RUNID files=$RUN_TOTAL finished=$FIN incomplete=$INCOMPLETE scope_changed=$SCOPE_CHANGED cells_green=$GREEN cells_red=$RED unmeasured=$UNM record=$REC refused=$REF control=$CTL broken=$BRK cuts=$CUTS pf21=$PF21N static_problems=$STATIC_PROBLEMS secs=$elapsed"
if [ "$RED" != "0" ] || [ "$BRK" != "0" ] || [ "$INCOMPLETE" != "0" ] || [ "$SCOPE_CHANGED" != "0" ] || [ "$STATIC_PROBLEMS" != "0" ] || [ "$PF21N" != "0" ]; then
  if [ "$RED" != "0" ] || [ "$BRK" != "0" ]; then
    echo "== RED - the list (the whole run, from the map):"
    sed -n '1,200p' "$OUT/red_list.txt"
  fi
  [ "$PF21N" != "0" ] && echo "== PF21 - the run carries $PF21N warning(s) across its batches (a batch total; not yet apportioned by path)"
  [ "$STATIC_PROBLEMS" != "0" ] && grep '^  !!' "$OUT/static.txt" | sed -n '1,40p'
  if [ "$SCOPE_CHANGED" != "0" ]; then echo "GATE: INCOMPLETE - identity: a path in run.log is not in this run's frozen selection (the tree or the selection changed between invocations)"; exit 3; fi
  if [ "$INCOMPLETE" != "0" ]; then echo "GATE: INCOMPLETE - cut: $INCOMPLETE of $RUN_TOTAL selected path(s) never reached FILE END"; exit 3; fi
  echo "GATE: RED"
  exit 1
fi
if [ "$JUDGED" = "0" ]; then echo "GATE: NO JUDGED CLAIMS (not a green)"; exit 2; fi
echo "GATE: GREEN"
exit 0
}

finish_census
