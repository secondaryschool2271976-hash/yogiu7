#!/bin/bash
# fixture_citation_guard.sh - a commit may not ADD a citation to a harness fixture that does not exist.
#
# WHY: two shipped source comments cite measurements by file name, and neither file has ever existed in any commit -
# duel_port_l.gd cited a one-Tribute probe fixture, custom_effects_monsters_1.gd cited a 2527 lock fixture, and neither
# name was ever committed. (The literal names are in the commit message, not here: this file is itself a citing file,
# and a fixture name in this header would be an unresolvable citation by the guard's own rule.) A comment that
# says "Measured" and points at a file nobody can open stops the next person re-deriving the claim on anything, and it
# reads as evidence. This is the same shape as the zz_* delete guard: a check, not a rule in a doc.
#
# WHAT IT CHECKS: only the lines a commit ADDS, in files that cite fixtures (the harness tree, game/duel, docs/rig-notes).
# A .json name on such a line is fixture-shaped when it starts with zz_ or the line talks about a measurement (measured,
# cell, fixture, scenario). A fixture-shaped name that no tracked file in the tree carries is a RED.
#
# WHAT IT DELIBERATELY DOES NOT DO:
#   - no allowlist. Data catalogs and user:// saves are excluded by SHAPE (res:// and user:// paths, and lines that do
#     not talk about a measurement), because a hand-maintained exception list is the thing that rots.
#   - it does not fire on a line that REMOVES a citation: only added lines are read.
#   - it does not fire on prose that names a .json file for another reason unless the line is a measurement line.
#   - it cannot tell a good citation from a bad one, only a resolvable one from an unresolvable one.
#
# USAGE
#   fixture_citation_guard.sh              # origin/main..HEAD (falls back to HEAD~1..HEAD with no origin ref)
#   fixture_citation_guard.sh <range>      # e.g. 90fc6f1..HEAD, or one commit
#   fixture_citation_guard.sh --all-history
#
# EXIT: 0 nothing unresolved; 1 at least one added citation points at nothing; 2 cannot run.
set -u
RANGE="${1:-}"
GIT=$(command -v git) || { echo "fixture_citation_guard: git not found"; exit 2; }
$GIT rev-parse --is-inside-work-tree >/dev/null 2>&1 || { echo "fixture_citation_guard: not a git tree"; exit 2; }
PY=$(command -v python3) || { echo "fixture_citation_guard: python3 not found"; exit 2; }

if [ -z "$RANGE" ]; then
  if $GIT rev-parse --verify -q origin/main >/dev/null; then RANGE="origin/main..HEAD"; else RANGE="HEAD~1..HEAD"; fi
elif [ "$RANGE" = "--all-history" ]; then
  RANGE=$($GIT rev-list HEAD | tail -1)"..HEAD"
fi
COMMITS=$($GIT rev-list --no-merges "$RANGE" 2>/dev/null)
if [ -z "$COMMITS" ]; then
  echo "fixture_citation_guard: no commits in range '$RANGE' (nothing to check)"
  exit 0
fi

exec "$PY" - "$RANGE" <<'PYG'
import subprocess, re, sys, os
RANGE = sys.argv[1]
def sh(*a):
    return subprocess.run(a, capture_output=True, text=True).stdout
commits = sh('git', 'rev-list', '--no-merges', RANGE).split()
tracked = {os.path.basename(p) for p in sh('git', 'ls-files').split('\n') if p}
# a citing file must live where fixtures are cited
CITE_RE = re.compile(r'(^|/)(game/tests/duel_harness|game/duel|docs/rig-notes)/')
TOKEN = re.compile(r'\b([A-Za-z0-9_][A-Za-z0-9_\-]*\.json)\b')
MEASURE_WORDS = ('measured', 'Measured', 'MEASURED', 'cell', 'Cell', 'CELL', 'fixture', 'Fixture', 'scenario', 'Scenario')
def is_fixture_shaped(tok, line):
    if tok.startswith('zz_'):
        return True
    return any(w in line for w in MEASURE_WORDS)
bad = 0; checked = 0; resolvable = 0; added_considered = 0
for c in commits:
    out = sh('git', 'show', '--unified=0', '--no-color', '--format=', c)
    path = None
    hits = []
    for ln in out.split('\n'):
        if ln.startswith('+++ b/'):
            path = ln[6:]
            continue
        if not ln.startswith('+') or ln.startswith('+++'):
            continue
        if path is None or not CITE_RE.search(path):
            continue
        added_considered += 1
        body = ln[1:]
        if 'res://' in body or 'user://' in body:
            # a resource or save path, not a fixture citation
            for m in TOKEN.finditer(body):
                pass
        for m in TOKEN.finditer(body):
            tok = m.group(1)
            pre = body[:m.start()]
            if pre.endswith('res://') or pre.endswith('user://'):
                continue
            if not is_fixture_shaped(tok, body):
                continue
            if tok in tracked:
                resolvable += 1
                continue
            checked += 1
            hits.append((tok, body.strip()[:160]))
    if hits:
        bad += 1
        short = sh('git', 'log', '-1', '--format=%h %s', c).strip()
        print("== CITATION UNRESOLVED: %s" % short)
        for tok, line in hits:
            print("   %-34s <- %s" % (tok, line))
if bad:
    print("== CITATION GUARD RED: %d commit(s) add a citation to a fixture no tracked file carries; %d unresolvable of %d fixture-shaped citation(s), %d added line(s) in citing files, range %s" % (bad, checked, checked + resolvable, added_considered, RANGE))
    print("   Cite a fixture that exists, or do not write 'measured' next to a name nobody can open.")
    sys.exit(1)
print("== CITATION GUARD GREEN: %d added line(s) in citing files, %d fixture-shaped citation(s), every one resolvable (%d unresolvable) in range %s" % (added_considered, checked + resolvable, checked, RANGE))
sys.exit(0)
PYG
