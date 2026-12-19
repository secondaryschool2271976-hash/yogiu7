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
STATIC_BASELINE_WRITE=0
while [ $# -gt 0 ]; do
  case "$1" in
    --batch) BATCH=$2; shift 2;;
    --limit) LIMIT=$2; shift 2;;
    --cells-only) CELLS_ONLY=1; shift;;
    --files) FILES_FROM=$2; shift 2;;
    --census-log) CENSUS_LOG=$2; shift 2;;
    --census-files) CENSUS_FILES=$2; shift 2;;
    --static-baseline) STATIC_BASELINE_WRITE=1; shift;;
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
# TWO SHAPES A CLEAN RUN COULD NOT SURVIVE (2026-12-19, todo-01MA4P05KF90P0S5XTH9SSDZDA). Measured over real
# run logs: 25 CELL lines carried no verdict this parser understood, in two families - a `t_ms=<digits>` token
# printed BETWEEN the cell name and the verdict by the timed harness build, and verdict words the alternation
# never listed (COVERAGE, ABSENCE, WEAK, NOT JUDGEABLE, RECORD EMPTY, INSTRUMENT). Any run containing one ended
# with "cell line(s) carried no verdict this parser understands" and exit 2, whatever its cells actually said -
# a clean run read as a failure. The t_ms group is NON-CAPTURING on purpose: verdict_of() returns group(1), so a
# capturing group there would return the timing instead of the verdict. Longest-first order is load-bearing:
# RECORD EMPTY before RECORD, NOT JUDGEABLE before nothing else matches it, the four KNOWN RED forms before
# KNOWN RED, and the two CONTROL forms before CONTROL.
CELL_VERDICT_RE=$(printf '%s' "'\\s+(?:t_ms=[0-9]+\\s+)?(KNOWN RED VALUE MISMATCH|KNOWN RED HELD|KNOWN RED CLOSED|KNOWN RED DRIFT|KNOWN RED|CONTROL NAMES NO CLAIM|CONTROL BROKEN|RECORD EMPTY|NOT JUDGEABLE|GREEN|RED|UNMEASURED|RECORD|REFUSED|SETUP|COVERAGE|ABSENCE|INSTRUMENT|WEAK|CONTROL)\\s*\\(")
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
VERDICT_WORDS = ("KNOWN RED VALUE MISMATCH", "KNOWN RED HELD", "KNOWN RED CLOSED", "KNOWN RED DRIFT", "KNOWN RED",
                "CONTROL NAMES NO CLAIM", "CONTROL BROKEN", "RECORD EMPTY", "NOT JUDGEABLE", "GREEN", "RED",
                "UNMEASURED", "RECORD", "REFUSED", "SETUP", "COVERAGE", "ABSENCE", "INSTRUMENT", "WEAK", "CONTROL")


def verdict_of(pat, line):
    """The verdict word of a CELL line, or None when the line carries none."""
    if not line.startswith("== CELL "):
        return None
    m = pat.search(line)
    return m.group(1) if m else None
PYPARSE_END
# --------------------------------------------------- the frozen manifest (item 4, parent order 2026-12-16)
# ONE RUN, ONE SELECTION, MATCHED BY EXACT IDENTITY. The selection used to be re-derived on every invocation by
# slicing off as many leading paths as the log had FILE ENDs (`tail -n +$((DONE+1))`), so a reorder, a changed
# --files/--limit/--changed, a duplicate end record or a changed tree could skip a path that never ran; and
# skipped.txt was written and never read back, so a manual skip left the total instead of being counted SKIPPED.
# The manifest below is written ONCE, at run start, and every later invocation works from it: pending = manifest
# minus finished minus SKIPPED, all by exact path. It also carries the identity the selection was made under -
# tree, tree revision, driver and pack - so a resume across a changed tree, driver or pack is INCOMPLETE for that
# reason instead of quietly reconciling two different worlds into one green.
CANON_TREE=$(cd "$TREE" 2>/dev/null && pwd -P)
TREE_REV=$(git -C "$TREE" rev-parse HEAD 2>/dev/null || echo nogit)
DRIVER_MD5=$(md5sum "$HD/duel_harness.gd" 2>/dev/null | cut -d' ' -f1)
GODOT_MD5=$(md5sum "$GODOT" 2>/dev/null | cut -d' ' -f1); GODOT_MD5=${GODOT_MD5:-unknown}
# THE RUN'S VERDICT DEPENDS ON THE BYTES ON DISK, NOT ON HEAD (residual R10, parent order 2026-12-17). The identity
# named tree_rev=HEAD, the driver, the pack and the selection, so every file the run actually EXECUTES - duel/core,
# autoload, core, scenes, the card data a fixture asserts against - was covered only by HEAD, and HEAD does not move
# when a file is edited in the working tree. Measured on 580d8b7f: invocation one finished its selection, one
# uncommitted line went into game/duel/core/custom_effects_monsters_1.gd, invocation two resumed with
# identity_changed=0 and 0 paths pending and reported GREEN - a result measured against code invocation one never ran.
# It is the R2 selection-digest hole one level out: the guard covered part of what the run depends on and said
# nothing about the rest.
# THE COVERAGE IS DERIVED FROM THE TREE, NEVER LISTED BY HAND. The run is `godot --path $GAME`, so the whole project
# is loadable and the cheap honest answer is to digest all of it: 1,756 files / 113 MB / 0.25 s measured here, against
# a corpus pass measured in hours. What is NOT digested is printed by the code that scanned the tree, with the reason,
# so the statement cannot drift from the coverage:
#   tests/duel_harness/*.json  the fixture corpus - covered by selection= (their CONTENTS), and an unselected fixture
#                              cannot reach this run because the manifest froze the selection;
#   .godot/ anywhere           Godot's import cache - derived, rebuilt from files that are covered;
#   $OUT inside $GAME          the gate's own output, which would otherwise hash its own log mid-run.
TREE_FILES="$OUT/tree_files.md5"
TREE_FILES_NOW="$OUT/tree_files.now"
tree_scan() {
  python3 - "$GAME" "$HD" "$OUT" <<'PYTREE'
import hashlib, os, sys
game, hd, out = sys.argv[1], os.path.realpath(sys.argv[2]), os.path.realpath(sys.argv[3])
for root, dirs, files in os.walk(game):
    dirs[:] = sorted(d for d in dirs if d != ".godot")
    rroot = os.path.realpath(root)
    if out == rroot or out.startswith(rroot + os.sep):
        dirs[:] = []
        continue
    for f in sorted(files):
        if rroot == hd and f.endswith(".json"):
            continue
        p = os.path.join(root, f)
        h = hashlib.md5()
        try:
            with open(p, "rb") as fh:
                for chunk in iter(lambda: fh.read(1 << 20), b""):
                    h.update(chunk)
        except OSError:
            h.update(b"<unreadable>")
        sys.stdout.write("%s  %s\n" % (h.hexdigest(), os.path.relpath(p, game)))
PYTREE
}
tree_scan > "$TREE_FILES_NOW" || { echo "GATE ERROR: the project tree at $GAME could not be read, so the run's identity is unknown - refusing rather than freezing an identity that covers nothing" >&2; exit 2; }
TREE_COUNT=$(grep -c . "$TREE_FILES_NOW" || true); TREE_COUNT=${TREE_COUNT:-0}
TREE_DIGEST=$(md5sum "$TREE_FILES_NOW" | cut -d' ' -f1)
FIX_COUNT=$(find "$HD" -maxdepth 1 -name '*.json' 2>/dev/null | wc -l | tr -d ' ')
# THE PACK'S BYTES, NOT ITS FILE SIZES (residual R10b, the same class one component over). This hashed each top-level
# name and size, so an in-place edit that kept the length passed the identity: measured, one character changed inside
# the pack's card data between two invocations, identity_changed=0, GREEN. Subdirectories were not hashed at all.
# Now every file's contents and its relative path, recursively.
PACK_SUM=$(python3 - "$DATA" <<'PYPACK'
import hashlib, os, sys
root = sys.argv[1]
h = hashlib.md5(); n = b = 0
for dp, dn, fn in os.walk(root):
    dn.sort()
    for name in sorted(fn):
        p = os.path.join(dp, name); rel = os.path.relpath(p, root)
        try:
            sz = os.path.getsize(p)
            with open(p, "rb") as fh:
                c = hashlib.md5()
                for chunk in iter(lambda: fh.read(1 << 20), b""):
                    c.update(chunk)
        except OSError:
            h.update(("%s <unreadable>\n" % rel).encode()); continue
        h.update(("%s %d %s\n" % (rel, sz, c.hexdigest())).encode())
        n += 1; b += sz
print("%s %d %d" % (h.hexdigest(), n, b))
PYPACK
)
PACK_ID=${PACK_SUM%% *}; PACK_REST=${PACK_SUM#* }
PACK_FILES=${PACK_REST%% *}; PACK_BYTES=${PACK_REST#* }
IDENT="tree=$CANON_TREE tree_rev=$TREE_REV driver=$DRIVER_MD5 tree_files=$TREE_DIGEST tree_count=$TREE_COUNT pack=$PACK_ID pack_files=$PACK_FILES pack_bytes=$PACK_BYTES godot=$GODOT_MD5"
# THE COVERAGE STATEMENT, FROM THE COUNTS THE SCAN ITSELF PRODUCED.
echo "== IDENTITY COVERS $TREE_COUNT file(s) under $CANON_TREE by content (md5 per file, path-sorted), the driver duel_harness.gd, the frozen selection, the pack ($PACK_FILES file(s), $PACK_BYTES bytes) and the engine binary"
echo "== IDENTITY DOES NOT COVER $FIX_COUNT fixture(s) under $HD/*.json - selection= digests their contents instead, and an unselected fixture cannot reach this run - and .godot/ (derived import cache)"
# A TRACKED zz_* FIXTURE MAY ONLY BE DELETED BY A COMMIT THAT NAMES IT (parent order 2026-12-19). zz_* is a shared
# namespace, not one lane's scratch space: on 2026-12-18 `rm -f <harness dir>/zz_*.json`, meant to clear four probes,
# took 374 tracked files and 122 names cited by surviving files. A rule in a doc did not stop it; a lane's judgement
# did, and a guard nobody invokes is the same as no guard. This runs BEFORE anything is selected or launched, over the
# branch's own commits (the guard's default range, origin/main..HEAD), and a RED here is a RED gate. It checks that a
# deletion is NAMED, not that it is wise: a commit that names every file it deletes passes, by design.
ZZ_TREE=$(cd "$TREE" && pwd)
if [ -x "$ZZ_TREE/${HD#"$TREE/"}/tracked_fixture_delete_guard.sh" ]; then
  ZZ_OUT=$(cd "$ZZ_TREE" && "$ZZ_TREE/${HD#"$TREE/"}/tracked_fixture_delete_guard.sh" 2>&1); ZZ_RC=$?
  echo "$ZZ_OUT"
  if [ "$ZZ_RC" -ne 0 ]; then
    echo "GATE: RED - zz_delete_guard: a commit in this range deletes a tracked zz_* fixture without naming it, so a shared fixture is gone and nothing says why" >&2
    exit 1
  fi
else
  echo "== ZZ DELETE GUARD MISSING: $HD/tracked_fixture_delete_guard.sh is not executable in this tree, so no deletion check ran"
fi
# A CITATION TO A FIXTURE THAT DOES NOT EXIST IS NOT EVIDENCE (parent order 2026-12-19). Two shipped source comments
# cited measurements by file name and neither file had ever been committed. This runs beside the zz_* delete guard, on
# the same default range, and reads only the lines this branch ADDS: a removal cannot fire it, and prose that names a
# .json for another reason does not fire it unless the line is a measurement line. RED here is a RED gate.
if [ -x "$ZZ_TREE/${HD#"$TREE/"}/fixture_citation_guard.sh" ]; then
  CIT_OUT=$(cd "$ZZ_TREE" && "$ZZ_TREE/${HD#"$TREE/"}/fixture_citation_guard.sh" 2>&1); CIT_RC=$?
  echo "$CIT_OUT"
  if [ "$CIT_RC" -ne 0 ]; then
    echo "GATE: RED - citation_guard: a commit in this range cites a harness fixture no tracked file carries, so a claim reads as measured and cannot be opened" >&2
    exit 1
  fi
else
  echo "== CITATION GUARD MISSING: $HD/fixture_citation_guard.sh is not executable in this tree, so no citation check ran"
fi
MANIFEST="$OUT/run_manifest.txt"
SKIPPED_FILE="$OUT/skipped.txt"
write_manifest() {
  # THE FROZEN SCAN IS WHAT LETS A REFUSAL NAME THE FILE instead of only saying that something moved.
  cp "$TREE_FILES_NOW" "$TREE_FILES" 2>/dev/null || true
  { echo "# identity $IDENT"; echo "# run_id $RUNID"; echo "# frozen $(date -Is)"; cat "$OUT/files.run"; } > "$MANIFEST"
}
manifest_paths() { grep -v '^#' "$MANIFEST" 2>/dev/null; }
# THE SELECTION'S BYTES ARE PART OF THE IDENTITY (residual R2, parent order 2026-12-16). HEAD does not change when a
# fixture is edited in the working tree, so a digest of HEAD let an edited fixture pass a resume unmeasured: measured,
# edit one fixture between invocations and the resume reported 0 pending and went GREEN without re-running it. This
# digests the SELECTED FILES' contents, so an edit between invocations is an identity change like a changed tree.
selection_digest() {   # [list-file] - default $OUT/files.run
  python3 - "$HD" "${1:-$OUT/files.run}" <<'PYDIG'
import hashlib, os, sys
hd, lst = sys.argv[1], sys.argv[2]
h = hashlib.md5()
try:
    paths = [l.strip() for l in open(lst, encoding="utf-8") if l.strip()]
except FileNotFoundError:
    paths = []
for p in paths:
    name = p.rsplit("/", 1)[-1]
    h.update(name.encode())
    try:
        h.update(open(os.path.join(hd, name), "rb").read())
    except OSError:
        h.update(b"<missing>")
print(h.hexdigest())
PYDIG
}
manifest_identity_ok() {
  [ "$(grep -m1 '^# identity ' "$MANIFEST" 2>/dev/null | sed 's/^# identity //')" = "$IDENT" ]
}
# A DIGEST THAT ONLY SAYS "SOMETHING CHANGED" IS NOT A STATEMENT (parent order 2026-12-17). Now that the identity covers
# the whole project, the refusal has to name what moved or it is unusable: two md5s and no file. This prints the
# component that differs and, when it is the project's bytes, the changed paths themselves.
identity_diff() {
  python3 - "$MANIFEST" "$IDENT" "$TREE_FILES" "$TREE_FILES_NOW" <<'PYDIFF'
import sys
froz, now = {}, {}
def comps(s, d):
    for tok in s.split():
        if "=" in tok:
            k, v = tok.split("=", 1)
            d[k] = v
    return d
try:
    line = [l for l in open(sys.argv[1], encoding="utf-8") if l.startswith("# identity ")][0]
except (FileNotFoundError, IndexError):
    line = ""
comps(line.strip()[len("# identity "):], froz)
comps(sys.argv[2], now)
names = {"tree": "the tree path", "tree_rev": "HEAD", "driver": "duel_harness.gd",
         "tree_files": "the project's file contents", "tree_count": "the number of project files",
         "pack": "the data pack's contents", "pack_files": "the pack's file count",
         "pack_bytes": "the pack's size", "godot": "the engine binary", "selection": "the frozen selection"}
for k in sorted(set(froz) | set(now)):
    if froz.get(k) != now.get(k):
        print("  changed: %s (%s): %s -> %s" % (k, names.get(k, k), froz.get(k, "<absent>"), now.get(k, "<absent>")))
if froz.get("tree_files") != now.get("tree_files"):
    def load(p):
        d = {}
        try:
            for l in open(p, encoding="utf-8"):
                l = l.rstrip("\n")
                if "  " in l:
                    h, rel = l.split("  ", 1)
                    d[rel] = h
        except FileNotFoundError:
            return None
        return d
    a, b = load(sys.argv[3]), load(sys.argv[4])
    if a is None or b is None:
        print("  file-level detail unavailable: %s is missing, so the changed paths cannot be named" % (sys.argv[3] if a is None else sys.argv[4]))
    else:
        added = sorted(set(b) - set(a)); removed = sorted(set(a) - set(b))
        changed = sorted(r for r in set(a) & set(b) if a[r] != b[r])
        for r in changed[:20]:
            print("  edited:  %s" % r)
        for r in added[:20]:
            print("  added:   %s" % r)
        for r in removed[:20]:
            print("  removed: %s" % r)
        rest = max(0, len(changed) - 20) + max(0, len(added) - 20) + max(0, len(removed) - 20)
        if rest:
            print("  ... and %d more" % rest)
PYDIFF
}
skipped_in_manifest() {
  python3 - "$MANIFEST" "$SKIPPED_FILE" <<'PYSKIP'
import sys
try:
    sel = [l.strip() for l in open(sys.argv[1], encoding="utf-8") if l.strip() and not l.startswith("#")]
except FileNotFoundError:
    sel = []
s = set()
try:
    for l in open(sys.argv[2], encoding="utf-8"):
        if l.strip():
            s.add(l.split("\t")[0].strip())
except FileNotFoundError:
    pass
print(sum(1 for p in sel if p in s))
PYSKIP
}

# A SYNTHETIC LOG CAN DRIVE THE WHOLE CENSUS (parent order 2026-12-16): a rule about what a log MEANS is
# testable by writing the log, with no engine run. The static and corpus phases are skipped for it.
CENSUS_ONLY=0
if [ -n "${CENSUS_LOG:-}" ]; then
  cp "$CENSUS_LOG" "$OUT/run.log" || exit 2
  # A CENSUS-LOG RUN SKIPS THE STATIC PHASE, SO ITS STATIC COUNTERS MUST EXIST BEFORE THEY ARE PRINTED. The RESULT
  # line reads them and `set -u` refused the run with "STATIC_NEW: unbound variable" - measured as R5 and R6 going
  # red the first time the baseline landed, because the census entry point died before it could print a verdict.
  STATIC_PROBLEMS=0; STATIC_CELLS=0; STATIC_NEW=0; STATIC_STALE=0; elapsed=0; CENSUS_ONLY=1; started=$(date +%s)
  # THE CENSUS ENTRY POINT OWNS THE SAME RUN SCOPE AS A REAL RUN (parent order 2026-12-16). It skips the corpus
  # phase, so the roster, files.run and run_selection.txt were never built here - and finish_census reads RUN_TOTAL
  # under `set -u`, so `--census-log` died at the RESULT line with "RUN_TOTAL: unbound variable" on a log it had
  # parsed perfectly. A synthetic log is how every rule in this file is falsified, so a broken entry point makes
  # every later fix unfalsifiable. THE ROSTER IS THE LOG'S OWN PATHS (a path that STARTed or ENDed), because that
  # is all a synthetic log knows; --census-files supplies a selection instead, which is how the identity check is
  # falsified without an engine.
  # A CENSUS RESUME KEEPS THE RUN'S OWN SELECTION (residual R4, parent order 2026-12-16). This branch used to call
  # write_manifest unconditionally, BEFORE the resume check - so a census resume re-froze the manifest from the new
  # log and adopted a path the run never selected. Measured: run 1 froze [one]; run 2 --resume with a log holding
  # one+two rewrote the manifest to both and exited GREEN files=2. The two entry points are supposed to share one
  # selection story, and now they do: on a resume the manifest is read, never rewritten, and a log path outside it is
  # the identity failure it already is for a corpus run.
  if [ "$RESUME" = "1" ]; then
    if [ ! -f "$MANIFEST" ]; then
      echo "GATE: INCOMPLETE - identity: --resume was asked for and there is no frozen manifest at $MANIFEST, so this run's identity is unknown. A missing manifest is not a fresh start; drop --resume to begin a new run." >&2
      exit 3
    fi
    # THE SELECTION IS PART OF THE IDENTITY, AND THIS ENTRY POINT COMPARED WITHOUT IT (residual R11, parent order
    # 2026-12-17). IDENT gained `selection=` AFTER the resume check here, so the frozen line always carried one more
    # component than the line it was compared against: measured on 580d8b7f, `--census-log --resume` with NOTHING
    # edited reported INCOMPLETE identity_changed=1. Every census resume refused, so R4's assertion passed without a
    # control - and a rule that always fires cannot be told apart from a rule that works, which is the same defect as
    # a green no control backs. The selection is now taken from the MANIFEST's own paths, which is what the check was
    # always meant to compare.
    manifest_paths > "$OUT/files.run"
    IDENT="$IDENT selection=$(selection_digest)"
    if ! manifest_identity_ok; then
      RT=$(manifest_paths | grep -c . || true); RT=${RT:-0}
      echo "== GATE RESULT run=$RUNID files=$RT finished=0 incomplete=$RT scope_changed=1 identity_changed=1 skipped=0 cells_green=0 cells_red=0 unmeasured=0 record=0 refused=0 control=0 broken=0 cuts=0 pf21=0 static_problems=0 secs=0"
      echo "GATE: INCOMPLETE - identity: this invocation is not the run that froze the manifest" >&2
      echo "  frozen: $(grep -m1 '^# identity ' "$MANIFEST" | sed 's/^# identity //')" >&2
      echo "  now:    $IDENT" >&2
      identity_diff >&2
      exit 3
    fi
    echo "== CENSUS-RESUME keeps the frozen selection"
  else
    if [ -n "${CENSUS_FILES:-}" ]; then
      cp "$CENSUS_FILES" "$OUT/files.run" || exit 2
    else
      python3 - "$OUT/run.log" > "$OUT/files.run" <<'PYCEN'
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
    IDENT="$IDENT selection=$(selection_digest)"
    write_manifest
  fi
  N=$(manifest_paths | grep -c . || true)
  N=${N:-0}
  RUN_TOTAL=$N
  SKIPPED=0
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
bad, files, cells, skipped, keys, roster = [], [], 0, [], [], []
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
        roster.append("%s|%s" % (name, n))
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
                        # A STABLE KEY PER PROBLEM, so a baseline can be about IDENTITY rather than about a count
                        # or a message. (file, cell, kind, detail) - never the whole sentence, which changes when
                        # someone improves the wording, and never a bare count, which absorbs a new instance
                        # silently. Same file, same cell, same op is the same problem.
                        keys.append("%s|%s|seq_op|%s" % (name, n[:80], op))
for _rn in files:
    if not any(_r.startswith(_rn + "|") for _r in roster):
        print("ROSTER-EMPTY " + _rn)
for _r in roster:
    print("ROSTER " + _r)
print("STATIC files=%d cells=%d problems=%d skipped_by_name=%d (%s)" % (len(files), cells, len(bad), len(skipped), ", ".join(skipped) if skipped else "none"))
for b in bad:
    print("  !! " + b)
for k in keys:
    print("  KEY " + k)
PY
grep -q '^STATIC' "$OUT/static.txt" || { echo "GATE ERROR: static pass did not complete"; sed -n '1,20p' "$OUT/static.txt"; exit 2; }
STATIC_LINE=$(grep '^STATIC' "$OUT/static.txt")
STATIC_PROBLEMS=$(echo "$STATIC_LINE" | sed -n 's/.*problems=\([0-9]*\).*/\1/p')
STATIC_CELLS=$(echo "$STATIC_LINE" | sed -n 's/.*cells=\([0-9]*\).*/\1/p')
echo "== $STATIC_LINE"
[ "$STATIC_PROBLEMS" != "0" ] && grep '^  !!' "$OUT/static.txt" | sed -n '1,40p'
# THE CELL ROSTER (items 1 and 7, parent order 2026-12-17): the names each selected fixture DECLARES, so the exit can
# say which selected cell never reached a verdict. The static pass already reads every scenario name.
grep '^ROSTER ' "$OUT/static.txt" | sed 's/^ROSTER //' > "$OUT/roster.txt" || : > "$OUT/roster.txt"
grep '^ROSTER-EMPTY ' "$OUT/static.txt" | sed 's/^ROSTER-EMPTY //' > "$OUT/roster_empty.txt" || : > "$OUT/roster_empty.txt"

# ------------------------------------------------- THE STATIC BASELINE (item 3, first customer)
# A GATE THAT REPORTS A PRE-EXISTING PROBLEM ON EVERY RUN CANNOT TELL "this commit introduced a problem" FROM "this
# problem exists", and a red that is always on is a red people learn to skip. The baseline is the set of problems
# known at the moment the check was introduced, keyed on identity - (file, cell, kind, detail) - never on a count or
# on message text, both of which absorb a new instance silently.
#   NEW   = a key present now and absent from the baseline  -> RED, this run introduced it
#   STALE = a baselined key in this run's scope that no longer appears -> RED, the baseline is out of date and must be
#           regenerated on purpose, because a baseline nobody prunes becomes a place problems go to be forgotten
# Regenerate with --static-baseline, which writes the file and prints the diff it made.
BASELINE_FILE="$HD/static_baseline.txt"
python3 - "$HD" "${FILES_FROM:-}" > "$OUT/scope.txt" <<'PYSCOPE'
import glob, os, sys
hd, only = sys.argv[1], (sys.argv[2] if len(sys.argv) > 2 else "")
if only:
    names = [os.path.basename(l.strip()) for l in open(only) if l.strip()]
else:
    names = sorted(os.path.basename(p) for p in glob.glob(os.path.join(hd, "*.json")))
print("\n".join(names))
PYSCOPE
if [ "$STATIC_BASELINE_WRITE" = "1" ]; then
  grep '^  KEY ' "$OUT/static.txt" | sed 's/^  KEY //' | sort > "$BASELINE_FILE.new"
  echo "== STATIC BASELINE regenerated: $(wc -l < "$BASELINE_FILE.new") key(s)"
  if [ -f "$BASELINE_FILE" ]; then
    echo "== the diff this regeneration makes:"
    diff -u "$BASELINE_FILE" "$BASELINE_FILE.new" | sed -n '1,40p' | sed 's/^/    /' || true
  fi
  mv "$BASELINE_FILE.new" "$BASELINE_FILE"
  echo "== STATIC BASELINE WRITTEN - the run stops here; re-run without --static-baseline to gate on it"
  exit 0
fi
STATIC_NEW=0; STATIC_STALE=0
if [ -f "$BASELINE_FILE" ]; then
  read -r STATIC_NEW STATIC_STALE <<< $(python3 - "$OUT/static.txt" "$BASELINE_FILE" "$OUT/scope.txt" "${STATIC_CELLS:-0}" <<'PYBASE'
import sys
now = set(l[len("  KEY "):].rstrip("\n") for l in open(sys.argv[1], encoding="utf-8") if l.startswith("  KEY "))
try:
    base = set(l.rstrip("\n") for l in open(sys.argv[2], encoding="utf-8") if l.strip())
except FileNotFoundError:
    base = set()
scope = set(l.strip() for l in open(sys.argv[3], encoding="utf-8") if l.strip()) if sys.argv[3] else set()
new = sorted(now - base)
# STALE IS A FACT ABOUT THE CORPUS, SO IT NEEDS A RUN THAT READ THE CORPUS. A --census-log run reads a log and
# examines no cell, so every baselined key would look "gone" and the gate would go red for having been handed a log.
# Measured: this fired on R5 and R6 the first time the baseline landed. A run that examined no cell has nothing to
# say about a key that is missing, so it says nothing.
cells = int(sys.argv[4]) if len(sys.argv) > 4 and sys.argv[4].isdigit() else 0
stale = sorted(k for k in base - now if k.split("|")[0] in scope) if cells > 0 else []
for k in new:
    print("  !! STATIC NEW: " + k, file=sys.stderr)
for k in stale:
    print("  !! STATIC STALE: " + k + " (baselined, no longer appears in this run's scope - regenerate on purpose if it is fixed)", file=sys.stderr)
print(len(new), len(stale))
PYBASE
)
else
  echo "== STATIC BASELINE: no $BASELINE_FILE yet, so every problem counts as new"
  [ "$STATIC_PROBLEMS" != "0" ] && STATIC_NEW=$STATIC_PROBLEMS
fi
echo "== STATIC BASELINE known=$(wc -l < "$BASELINE_FILE" 2>/dev/null || echo 0) new=$STATIC_NEW stale=$STATIC_STALE problems=$STATIC_PROBLEMS"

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
      /*)      fp="$f"; rp="res://tests/duel_harness/${f##*/}"
             # AN ABSOLUTE ENTRY THAT IS NOT THIS TREE'S FILE IS REFUSED (residual R1, parent order 2026-12-16). The
             # entry used to be normalised to res://.../<basename> before the freeze, so selecting
             # /tmp/otherdir/<fixture> recorded a path the gate invented and ran the TREE's file: measured, rc 0,
             # scope_changed=0, and the manifest held res://tests/duel_harness/<fixture>. Exact-path identity cannot
             # see a substitution the gate performed before it wrote the manifest, so the substitution is refused at
             # the door instead. A caller who wants another directory's file runs it from that tree.
             if [ "$(readlink -f "$f")" != "$(readlink -f "$HDIR/${f##*/}")" ]; then
               echo "GATE ERROR: --files entry '$f' is not this tree's copy of '${f##*/}'. The gate resolves an absolute entry to the tree's file by name, so it would measure a different file than the one named - refusing rather than recording a path it invented." >&2
               exit 2
             fi;;
      *)       fp="$HDIR/${f##*/}"; rp="res://tests/duel_harness/${f##*/}";;
    esac
    [ -f "$fp" ] || { echo "GATE ERROR: --files entry '$f' names no fixture: looked for '$fp' (a list entry must be a res:// path, an absolute path, or a fixture file name)" >&2; exit 2; }
    echo "$rp" >> "$OUT/files.run"
  done < "$FILES_FROM"
elif [ "$LIMIT" -gt 0 ]; then head -n "$LIMIT" "$OUT/files.txt" > "$OUT/files.run"; else cp "$OUT/files.txt" "$OUT/files.run"; fi
# A FULL CORPUS RUN TAKES HOURS AND THIS BOX DOES NOT KEEP A PROCESS BETWEEN RUNS, so the run is RESUMABLE:
# --resume continues the same run, and WHICH PATHS REMAIN IS DECIDED BY EXACT IDENTITY against the frozen manifest,
# never by an offset. A path counts as finished when its own FILE END is in run.log; a path recorded SKIPPED stays
# skipped and is never counted finished; everything else is pending. That is what closes the case the offset
# arithmetic could not: invocation one skips A and finishes B, invocation two resumes [A,B,C] - the old
# `tail -n +$((DONE+1))` dropped A and ran B a second time, and the file read complete.
IDENT="$IDENT selection=$(selection_digest)"
if [ "$RESUME" = "1" ] && [ ! -f "$MANIFEST" ]; then
  # RESIDUAL R3. This check used to be `[ -f "$MANIFEST" ]`, so deleting the manifest turned a resume into a fresh
  # freeze: measured with a DIFFERENT pack on the second invocation, the run re-froze to the new pack, went GREEN,
  # and appended to a log carrying file ends from two packs. A missing manifest is identity UNKNOWN.
  echo "GATE: INCOMPLETE - identity: --resume was asked for and there is no frozen manifest at $MANIFEST, so this run's identity is unknown. A missing manifest is not a fresh start; drop --resume to begin a new run." >&2
  exit 3
fi
if [ "$RESUME" = "1" ] && [ -f "$MANIFEST" ]; then
  if ! manifest_identity_ok; then
    RT=$(manifest_paths | grep -c . || true); RT=${RT:-0}
    echo "== GATE RESULT run=$RUNID files=$RT finished=0 incomplete=$RT scope_changed=1 identity_changed=1 skipped=0 cells_green=0 cells_red=0 unmeasured=0 record=0 refused=0 control=0 broken=0 cuts=0 pf21=0 static_problems=0 secs=0"
    echo "GATE: INCOMPLETE - identity: this invocation is not the run that froze the manifest, so its paths were not reconciled across two trees, two drivers or two packs" >&2
    echo "  frozen: $(grep -m1 '^# identity ' "$MANIFEST" | sed 's/^# identity //')" >&2
    echo "  now:    $IDENT" >&2
    identity_diff >&2
    exit 3
  fi
  python3 - "$MANIFEST" "$OUT/run.log" "$SKIPPED_FILE" > "$OUT/files.tmp" <<'PYPEND'
import re, sys
try:
    sel = [l.strip() for l in open(sys.argv[1], encoding="utf-8") if l.strip() and not l.startswith("#")]
except FileNotFoundError:
    sel = []
done = set()
for line in open(sys.argv[2], encoding="utf-8", errors="replace"):
    if line.startswith("== FILE END") and "GROUP" not in line:
        m = re.search(r"path=(\S+)", line)
        if m:
            done.add(m.group(1))
skipped = set()
try:
    for l in open(sys.argv[3], encoding="utf-8"):
        if l.strip():
            skipped.add(l.split("\t")[0].strip())
except FileNotFoundError:
    pass
for p in sel:
    if p not in done and p not in skipped:
        print(p)
PYPEND
  mv "$OUT/files.tmp" "$OUT/files.run"
  N=$(wc -l < "$OUT/files.run")
  echo "== RESUME $N path(s) pending by exact identity against the frozen manifest"
else
  write_manifest
fi
RUN_TOTAL=$(manifest_paths | grep -c . || true); RUN_TOTAL=${RUN_TOTAL:-0}
# A FILE THAT NEEDS MORE THAN ONE SLICE CAN NEVER COMPLETE UNDER A 120 s BASH CAP, so it must be SKIPPED BY NAME
# rather than stall the run for ever. THE SKIP IS PERSISTED (item 4): it is written to the run's skipped ledger, a
# later invocation reads it back, and the RESULT line reports it as skipped rather than letting it leave the total.
if [ "${SKIP_FIRST:-0}" -gt 0 ]; then
  head -n "$SKIP_FIRST" "$OUT/files.run" | while read -r f; do printf '%s\t%s\n' "$f" "exceeds the slice budget (a single run cannot finish it under a 120 s cap)" >> "$SKIPPED_FILE"; done
  tail -n +$((SKIP_FIRST+1)) "$OUT/files.run" > "$OUT/files.tmp" && mv "$OUT/files.tmp" "$OUT/files.run"
  echo "== SKIPPED $SKIP_FIRST file(s), recorded in $SKIPPED_FILE and never counted as finished"
fi
N=$(wc -l < "$OUT/files.run")
SKIPPED=$(skipped_in_manifest)
echo "== CORPUS files=$N pending of $RUN_TOTAL selected, skipped=$SKIPPED batch=$BATCH"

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
  # --no-patch-update IS NOT AN OPTIMISATION (measured 2026-12-19): patch_boot.gd:106 enables the updater unless the
  # user args carry it, and the manifest-url above points at port 1, so every batch process started the fetch and
  # retried it with backoff (5,10,20,40,60,60...) inside a ~600 s window - `PATCHFETCH retry_in=60s attempt=8
  # window_left=345s` - while the corpus produced no cells at all. Two thirds of this batch's 900 s clock went there,
  # and the gate read that as a slow corpus rather than as a fetch that cannot succeed. Same switch the ui_kitab rig
  # already passes (autoload/patch_boot.gd:42).
  timeout 900 stdbuf -o0 xvfb-run -a "$GODOT" --path "$GAME" \
    --manifest-url=http://127.0.0.1:1/manifest.json res://tests/duel_harness/duel_harness.tscn -- \
    --data="$DATA" --game=yugi --no-patch-update --scenarios="$BATCH_LIST" >> "$OUT/run.log" 2>&1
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
read -r GREEN RED UNM REC REF CTL BRK CELLS_SEEN FIN PF21N SCOPE_CHANGED ROSTER_MISS ROSTER_EXTRA ROSTER_COUNT ROSTER_EMPTY REJ <<< $(python3 - "$OUT/run.log" "$CELL_VERDICT_RE" "$OUT/cell_parse.py" "$OUT/red_list.txt" "$MANIFEST" "$OUT/roster.txt" "$OUT/roster_empty.txt" "$OUT/roster_missing.txt" "$SKIPPED_FILE" <<'PY3'
import re, sys, os, collections
exec(open(sys.argv[3], encoding="utf-8").read())
log, pat_s, redlist, manifest = sys.argv[1], sys.argv[2], sys.argv[4], sys.argv[5]
roster_f, empty_f, missing_out = sys.argv[6], sys.argv[7], sys.argv[8]
skipped_f = sys.argv[9] if len(sys.argv) > 9 else ""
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
# IDENTITY BY EXACT PATH, AGAINST THE FROZEN MANIFEST (item 4). This was a bare-basename subset test, so two
# different directories or trees holding the same selected file names passed it - the review demonstrated a
# wrong-directory run returning scope_changed=0 that would have gone green. The manifest holds the exact paths the
# run froze, and the log holds the exact paths the harness printed, so the comparison is string-for-string. The
# tree, driver and pack identity is checked separately, at run start, where a resume can be stopped before it runs.
scope_changed = 0
sel = set()
try:
    for l in open(manifest, encoding="utf-8"):
        l = l.strip()
        if l and not l.startswith("#"):
            sel.add(l)
except FileNotFoundError:
    pass
for p in paths:
    if p not in sel:
        scope_changed = 1
# THE CELL ROSTER (items 1 and 7). A path is FINISHED when its FILE END appears; that says the file ended, not that
# every cell it declares produced a verdict. The expected names come from the fixture (static pass), the observed
# names from the map above, and the difference is named. declared != executed is the same defect one level up.
roster = {}
try:
    for l in open(roster_f, encoding="utf-8"):
        l = l.rstrip("\n")
        if "|" in l:
            b, nm = l.split("|", 1)
            roster.setdefault(b, set()).add(nm)
except FileNotFoundError:
    pass
empty_files = set()
try:
    for l in open(empty_f, encoding="utf-8"):
        if l.strip():
            empty_files.add(l.strip())
except FileNotFoundError:
    pass
declared_exec = {}
for line in open(log, encoding="utf-8", errors="replace"):
    if line.startswith("== FILE END") and "GROUP" not in line:
        m = re.search(r"path=(\S+)", line)
        d = re.search(r"declared=(\d+)", line)
        e = re.search(r"executed=(\d+)", line)
        if m and d and e:
            declared_exec[m.group(1)] = (int(d.group(1)), int(e.group(1)))
roster_miss = roster_extra = count_bad = empty_hit = 0
miss_lines = []
# A SKIPPED PATH IS EXEMPT, AND THE EXEMPTION IS THE RUN'S OWN STATEMENT: skipped=N on the RESULT line already says
# those cells were not measured, and a skip is a named non-measurement by design. Charging it again would turn every
# skip into a hard INCOMPLETE and make the ledger unusable - so the roster names cells that SHOULD have run, and a
# skip says why one did not.
# THE EXEMPTION DEPENDS ON THE LEDGER STAYING NAMED (parent ruling 2026-12-17): skipped.txt holds "<path>\t<reason>",
# one named path per skip, so an exemption can always be traced to a path and a stated reason. If a skip ever becomes
# a number with no names behind it - a counter, a subset, an "N skipped" that names nothing - this exemption has to go
# with it, because then it would be hiding an arbitrary subset instead of honouring a declared one.
skipped = set()
try:
    for l in open(skipped_f, encoding="utf-8"):
        if l.strip():
            skipped.add(l.split("\t")[0].strip())
except (FileNotFoundError, OSError):
    pass
for p in sel:
    if p in skipped:
        continue
    b = p.rsplit("/", 1)[-1]
    if b in empty_files:
        empty_hit += 1
        miss_lines.append("EMPTY %s: the fixture declares no cell, so a green over it measures nothing" % p)
        continue
    if b in roster:
        exp = roster[b]
        obs = set(nm for (pp, nm) in state if pp == p)
        for nm in sorted(exp - obs):
            roster_miss += 1
            miss_lines.append("MISSING %s: '%s' never reached a verdict" % (p, nm))
        for nm in sorted(obs - exp):
            roster_extra += 1
            miss_lines.append("EXTRA %s: '%s' is not a cell of the frozen fixture" % (p, nm))
    de = declared_exec.get(p)
    if de and de[0] != de[1]:
        count_bad += 1
        miss_lines.append("COUNT %s: declared=%d executed=%d - the file did not run the cells it declares" % (p, de[0], de[1]))
try:
    open(missing_out, "w", encoding="utf-8").write("\n".join(miss_lines) + ("\n" if miss_lines else ""))
except OSError:
    pass
print(c["GREEN"], c["RED"], c["UNMEASURED"], c["RECORD"], c["REFUSED"], c["CONTROL"],
      c["CONTROL BROKEN"], sum(c.values()), len(paths), pf21, scope_changed, roster_miss, roster_extra, count_bad, empty_hit, c["KNOWN RED VALUE MISMATCH"])
PY3
)
# AN EMPTY MAP IS NOT ALWAYS A BROKEN RUN (item 5, parent order 2026-12-16). This check used to fire BEFORE
# INCOMPLETE was computed and exit 2, so the one case INCOMPLETE exists for - every selected path lost to the clock,
# no file ever reaching its FILE END - was reported as an instrument error, and the run that most needed to say
# "nothing here was measured" said "the gate is broken" instead. The empty map is an ERROR only when nothing is
# missing: a run whose paths are all cut has an INCOMPLETE outcome to report, and it must reach the exit that says so.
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
# A REJECTED CLAIM IS A JUDGED CLAIM (2026-12-18): KNOWN RED VALUE MISMATCH is a cell whose mark was checked and
# refused, so a run whose only judgement is one rejection measured something. Before this, JUDGED counted GREEN and
# RED only and that run reported GATE: NO JUDGED CLAIMS - the instrument saying it measured nothing after measuring.
JUDGED=$(( GREEN + RED + REJ ))
# INCOMPLETE IS ITS OWN OUTCOME (parent order 2026-12-16). A selected path that never reached its own FILE
# END is neither a pass nor a fail, and "the clock took it" must not be readable as success. A cut that is
# later recovered stops counting, because FIN is counted from run.log: only paths still missing at the end
# make the run INCOMPLETE. A path recorded SKIPPED is neither finished nor missing - it is named, and it is
# subtracted here so it can never pay for a green. PF21 is the RUN's total, summed from run.log's own trailers,
# so a resumed batch is not blind to a warning the earlier one emitted.
INCOMPLETE=$(( RUN_TOTAL - FIN - SKIPPED )); [ "$INCOMPLETE" -lt 0 ] && INCOMPLETE=0
CUTS=$INCOMPLETE
  if [ "$ROSTER_EMPTY" != "0" ]; then echo "GATE ERROR: a selected fixture declares no cell ($ROSTER_EMPTY path(s)) - a green over an empty fixture measures nothing" >&2; sed -n '1,40p' "$OUT/roster_missing.txt" >&2; exit 2; fi
if [ "$CELLS_SEEN" = "0" ]; then
  if [ "$RUN_TOTAL" -gt 0 ] && [ "$SKIPPED" = "$RUN_TOTAL" ]; then
    echo "GATE ERROR: every selected path was SKIPPED ($SKIPPED of $RUN_TOTAL) - a skip is not a pass and this run measured nothing" >&2
    exit 2
  fi
  if [ "$INCOMPLETE" = "0" ]; then
    echo "GATE ERROR: the run produced no CELL verdicts at all - an empty run is not a pass" >&2
    exit 2
  fi
fi
if [ "$JUDGED" = "0" ] && [ "$CELLS_SEEN" != "0" ]; then
  echo "== NO JUDGED CLAIMS: 0 cells carried a judged pass or fail ($REC record, $REF refused, $UNM unmeasured, $BRK control-broken) - this run measured fixture states and validated nothing" >&2
fi
# A SCRIPT ERROR IS A FACT ABOUT THE INSTRUMENT, NOT ABOUT A CELL (2026-12-18). A throw cannot be caught in GDScript:
# the function aborts and the caller reads its default, so a cell whose evaluator threw can still print a verdict. The
# count is taken from the batch logs the gate already writes, kept SEPARATE from the process status above (RED /
# INCOMPLETE / NO JUDGED CLAIMS still decide the exit for their own reasons), and printed on the RESULT line so a
# reader sees it without opening a log.
# SCOPED TO THIS RUN: scan_script_errors reads only batch_<RUNID>_*.log, because a broad batch_*.log glob counts a
# stale run's errors (or misses this run's) and a wrong count in the quiet direction is worse than no count. An
# unreadable expected log is named, never counted as zero.
. "$HD/script_error_scan.sh" 2>/dev/null || SCRIPT_SCAN_MISSING=1
SCRIPT_SCAN_OUT=$(scan_script_errors "$OUT" "$RUNID" 2>/dev/null) || SCRIPT_SCAN_RC=$?
SCRIPT_ERR=$(printf '%s' "$SCRIPT_SCAN_OUT" | sed -n 's/.*script_errors=\([0-9]*\).*/\1/p')
SCRIPT_UNREAD=$(printf '%s' "$SCRIPT_SCAN_OUT" | sed -n 's/.*unreadable=\([0-9]*\).*/\1/p')
SCRIPT_LOGS=$(printf '%s' "$SCRIPT_SCAN_OUT" | sed -n 's/.*logs=\([0-9]*\).*/\1/p')
[ -z "$SCRIPT_ERR" ] && SCRIPT_ERR=0
[ -z "$SCRIPT_UNREAD" ] && SCRIPT_UNREAD=0
[ -z "$SCRIPT_LOGS" ] && SCRIPT_LOGS=0
# WHOSE ERROR IT IS DECIDES WHAT IT COSTS (parent order 2026-12-19). An error that arrives while a cell is executing
# means a cell may have printed a verdict on state an aborted call left behind: that is not a green run, and it gets
# its own named outcome below (GATE: SCRIPT ERRORS, exit 1). An error before the first FILE START is the project
# failing to load - a cold import cache produces thousands - which is not a finding about this tree; it is printed
# with its count as an allowance, never swallowed, and it cannot turn a good run red by itself.
SCRIPT_CLASSES=$(scan_script_error_classes "$OUT" "$RUNID" 2>/dev/null)
CELL_ERR=$(printf '%s' "$SCRIPT_CLASSES" | sed -n 's/.*cell_errors=\([0-9]*\).*/\1/p')
ENV_ERR=$(printf '%s' "$SCRIPT_CLASSES" | sed -n 's/.*env_errors=\([0-9]*\).*/\1/p')
[ -z "$CELL_ERR" ] && CELL_ERR=0
[ -z "$ENV_ERR" ] && ENV_ERR=0
[ -n "${SCRIPT_SCAN_MISSING:-}" ] && SCRIPT_UNREAD=$((SCRIPT_UNREAD + 1))
[ "$SCRIPT_ERR" != "0" ] && echo "== SCRIPT ERRORS: $SCRIPT_ERR line(s) in this run's own batch logs - $CELL_ERR arrived while a cell was executing (decides this run), $ENV_ERR before the first FILE START (environment, allowlisted)"
[ "$SCRIPT_UNREAD" != "0" ] && echo "== SCRIPT SCAN INCOMPLETE: $SCRIPT_UNREAD expected batch log(s) could not be read (of $SCRIPT_LOGS seen); an unreadable log is not a zero"
echo "== GATE RESULT run=$RUNID files=$RUN_TOTAL finished=$FIN incomplete=$INCOMPLETE skipped=$SKIPPED scope_changed=$SCOPE_CHANGED identity_changed=0 script_errors=$SCRIPT_ERR cell_errors=$CELL_ERR env_errors=$ENV_ERR script_scan_unreadable=$SCRIPT_UNREAD cells_green=$GREEN cells_red=$RED unmeasured=$UNM record=$REC refused=$REF control=$CTL broken=$BRK known_red_rejected=$REJ cuts=$CUTS pf21=$PF21N static_problems=$STATIC_PROBLEMS static_new=$STATIC_NEW static_stale=$STATIC_STALE roster_missing=$ROSTER_MISS roster_extra=$ROSTER_EXTRA count_mismatch=$ROSTER_COUNT empty_roster=$ROSTER_EMPTY secs=$elapsed"
if [ "$RED" != "0" ] || [ "$BRK" != "0" ] || [ "$REJ" != "0" ] || [ "$INCOMPLETE" != "0" ] || [ "$SCOPE_CHANGED" != "0" ] || [ "$STATIC_NEW" != "0" ] || [ "$STATIC_STALE" != "0" ] || [ "$PF21N" != "0" ] || [ "$ROSTER_MISS" != "0" ] || [ "$ROSTER_EXTRA" != "0" ] || [ "$ROSTER_COUNT" != "0" ] || [ "$ROSTER_EMPTY" != "0" ]; then
  # A KNOWN RED IS NOT MASKED BY A MISSING PATH (item 5). The reds are findings about the tree; incompleteness is a
  # fact about the run. Both are printed, and the exit code is the one a reader acts on: RED. Before this, an
  # INCOMPLETE run with a real RED in it exited 3 and printed no red list at all, so the finding disappeared behind
  # the missing path.
  if [ "$RED" != "0" ] || [ "$BRK" != "0" ]; then
    echo "== RED - the list (the whole run, from the map):"
    sed -n '1,200p' "$OUT/red_list.txt"
    [ "$INCOMPLETE" != "0" ] && echo "== INCOMPLETE TOO: $INCOMPLETE of $RUN_TOTAL selected path(s) never reached FILE END ($FIN finished, $SKIPPED skipped) - the reds above are known, and this run did not measure everything either"
    [ "$SCOPE_CHANGED" != "0" ] && echo "== INCOMPLETE TOO: identity - a path in run.log is not in the frozen manifest by exact path"
  fi
  [ "$PF21N" != "0" ] && echo "== PF21 - the run carries $PF21N warning(s) across its batches (a batch total; not yet apportioned by path)"
  [ "$STATIC_NEW" != "0" ] && echo "== STATIC - $STATIC_NEW NEW problem(s) this run introduced, not in the baseline"
  [ "$STATIC_STALE" != "0" ] && echo "== STATIC - $STATIC_STALE baselined problem(s) no longer appear: the baseline is out of date"
  if [ "$RED" != "0" ] || [ "$BRK" != "0" ]; then echo "GATE: RED"; exit 1; fi
  # A KNOWN RED MARK THAT DOES NOT DESCRIBE ITS OWN CELL IS NOT A PASS (parent ruling 2026-12-18). It is not a
  # card finding either, so it does not join RED: the run is non-green, the cells are named, and the exit line says
  # which kind of outcome this is. Placed after RED/BRK so a run carrying a real red still reports RED first.
  if [ "$REJ" != "0" ]; then
    echo "== KNOWN RED REJECTED - the list:"
    grep -E "^== CELL .*KNOWN RED VALUE MISMATCH" "$OUT/run.log" 2>/dev/null | head -50
    echo "GATE: KNOWN RED REJECTED - $REJ cell(s) carry a known_red mark that does not describe its own cell (listed above): the mark names keys or values the cell did not fail, so the mark is wrong or the cell changed, and neither is a pass"
    exit 1
  fi
  if [ "$SCOPE_CHANGED" != "0" ]; then echo "GATE: INCOMPLETE - identity: a path in run.log is not in the frozen manifest by exact path (the selection, the tree or the directory changed between invocations)"; exit 3; fi
  if [ "$INCOMPLETE" != "0" ]; then
    # A RUN-LEVEL CHARGE IS NAMED ON THE EXIT LINE (residual R5, parent ruling 2026-12-16). PF21 does NOT win the exit
    # the way a RED does - a run that never finished has not measured anything, so it cannot carry a finding about a
    # cell - but it must be visible here, because a reader who sees INCOMPLETE and nothing else has to go digging for
    # the charges the run already made. The exit line says three things: the code, the reason, and what made it so.
    INC_EXTRA=""
    [ "$PF21N" != "0" ] && INC_EXTRA=" - and the run carries $PF21N PF21 charge(s) (a cell asserts a player its declarations never gave the card to): a charge against the run, printed here rather than in the exit code"
    echo "GATE: INCOMPLETE - cut: $INCOMPLETE of $RUN_TOTAL selected path(s) never reached FILE END ($FIN finished, $SKIPPED skipped)$INC_EXTRA"
    exit 3
  fi
  if [ "$ROSTER_EXTRA" != "0" ]; then echo "GATE: INCOMPLETE - identity: a cell in run.log is not a cell of the frozen fixture ($ROSTER_EXTRA)" >&2; sed -n '1,40p' "$OUT/roster_missing.txt" >&2; exit 3; fi
  if [ "$ROSTER_MISS" != "0" ]; then echo "GATE: INCOMPLETE - roster: $ROSTER_MISS selected cell(s) never reached a verdict" >&2; sed -n '1,60p' "$OUT/roster_missing.txt" >&2; exit 3; fi
  if [ "$ROSTER_COUNT" != "0" ]; then echo "GATE: INCOMPLETE - roster: $ROSTER_COUNT selected path(s) did not run the cells they declare" >&2; sed -n '1,40p' "$OUT/roster_missing.txt" >&2; exit 3; fi
  echo "GATE: RED"
  exit 1
fi
if [ "$JUDGED" = "0" ]; then echo "GATE: NO JUDGED CLAIMS (not a green)"; exit 2; fi
# A GREEN MUST ANNOUNCE ITSELF (review, 2026-12-16). This line was dropped when the exit block was rewritten for
# item 5, leaving `exit 0` alone at the end: a green run then printed only "== GATE RESULT ..." and no GATE: token
# at all, while every failure path still named itself. Green became the one outcome a reader - or a workflow - had
# to infer from a missing line, which is the same shape as a run that judged nothing reading as a pass.
# A THROW MUST NEVER READ AS A PASS (2026-12-18, parent order). Placed last so every existing outcome keeps its own
# name and code: this only refuses to call a run GREEN while its own logs carry script errors.
# WHOSE ERROR IT IS (parent order 2026-12-19). The refusal above fires on the COUNT; the count cannot tell a cell-time
# error from the project failing to load. A cell-time error stays a refusal, unchanged. An error that arrives before
# the first FILE START - a cold import cache produces thousands - is not a finding about this tree, so it no longer
# refuses a run by itself; it is printed with its count as an allowance so a reader sees both numbers rather than a
# green that hides them. If the two cannot be told apart the count lands in cell_errors and the run is refused, which
# is the safe direction: a false red is cheaper than a green that was false.
if [ "$CELL_ERR" != "0" ]; then
  echo "== SCRIPT ERRORS - the list (errors that arrived while a cell was executing):"
  list_script_error_cells "$OUT" "$RUNID" | head -50
  echo "GATE: NON-GREEN - $CELL_ERR script error(s) arrived while cells were executing (of $SCRIPT_ERR in this run's own logs, listed above); a cell whose evaluator threw may still have printed a verdict, so this run is not a pass"
  exit 1
fi
if [ "$ENV_ERR" != "0" ]; then
  echo "== SCRIPT ERRORS ALLOWLISTED (environment): $ENV_ERR line(s) arrived before the first FILE START - the project failing to load, not a finding about this tree; they do not decide this run"
fi
if [ "$SCRIPT_UNREAD" != "0" ]; then
  echo "GATE: NON-GREEN - $SCRIPT_UNREAD batch log(s) this run was supposed to produce could not be read, so its script-error count is unknown rather than zero"
  exit 1
fi
echo "GATE: GREEN"
exit 0
}

finish_census
