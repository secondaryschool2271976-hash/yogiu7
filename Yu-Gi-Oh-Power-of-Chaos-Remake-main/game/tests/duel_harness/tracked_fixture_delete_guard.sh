#!/bin/bash
# tracked_fixture_delete_guard.sh - a tracked zz_* fixture may only be deleted by a commit that NAMES it.
#
# WHY: zz_* is a shared namespace, not any one lane's scratch space. On 2026-12-18 a lane ran
# `rm -f <harness dir>/zz_*.json` to clear four of its own probes; the glob took 374 tracked files, and 122 of
# those names are cited by surviving files (NOTES.md, README.md, RIG-NOTES.md, WITNESS_LEDGER.md, patches/INDEX.md,
# eight source files, gate_falsify.sh). Nothing was lost only because it was caught first. A note in a doc did not
# stop it; this does.
#
# WHAT IT CHECKS: for every commit in the range, every tracked file it DELETES whose basename matches zz_* must have
# that basename somewhere in the same commit's message. A deletion that says what it is deleting passes. A glob that
# sweeps up files the author never mentioned fails, and the message names every file that was not accounted for.
#
# WHAT IT DOES NOT CATCH: that a deletion is NAMED, not that it is a good idea. A commit that names all 374 files passes.
#
# USAGE
#   tracked_fixture_delete_guard.sh                 # origin/main..HEAD (falls back to HEAD~1..HEAD with no origin ref)
#   tracked_fixture_delete_guard.sh <range>         # e.g. 90fc6f1..HEAD, or a single commit
#   tracked_fixture_delete_guard.sh --all-history   # every commit reachable from HEAD
#
# EXIT: 0 nothing unaccounted for; 1 at least one unnamed zz_* deletion; 2 cannot run (not a git tree, bad range).
set -u
RANGE="${1:-}"
GIT=$(command -v git) || { echo "zz_delete_guard: git not found"; exit 2; }
$GIT rev-parse --is-inside-work-tree >/dev/null 2>&1 || { echo "zz_delete_guard: not a git tree"; exit 2; }

if [ -z "$RANGE" ]; then
  if $GIT rev-parse --verify -q origin/main >/dev/null; then
    RANGE="origin/main..HEAD"
  else
    RANGE="HEAD~1..HEAD"
  fi
elif [ "$RANGE" = "--all-history" ]; then
  RANGE=$($GIT rev-list HEAD | tail -1)"..HEAD"
fi

COMMITS=$($GIT rev-list --no-merges "$RANGE" 2>/dev/null)
if [ -z "$COMMITS" ]; then
  echo "zz_delete_guard: no commits in range '$RANGE' (nothing to check)"
  exit 0
fi

bad=0
checked=0
for c in $COMMITS; do
  # deletions only; --diff-filter=D; name-only gives the path as it was in the parent
  deleted=$($GIT show --diff-filter=D --name-only --format= "$c" 2>/dev/null | grep -E '(^|/)zz_[^/]*$' || true)
  [ -z "$deleted" ] && continue
  msg=$($GIT log -1 --format=%B "$c")
  unnamed=""
  for p in $deleted; do
    checked=$((checked + 1))
    b=$(basename "$p")
    case "$msg" in
      *"$b"*) : ;;
      *) unnamed="$unnamed $b" ;;
    esac
  done
  if [ -n "$unnamed" ]; then
    bad=$((bad + 1))
    short=$($GIT log -1 --format='%h %s' "$c")
    echo "== ZZ DELETE UNACCOUNTED: $short"
    echo "   deleted zz_* file(s) this message does not name:"
    for n in $unnamed; do echo "     $n"; done
  fi
done

if [ "$bad" -gt 0 ]; then
  echo "== ZZ DELETE GUARD RED: $bad commit(s) delete zz_* files without naming them; $checked deletion(s) checked in $RANGE"
  echo "   A tracked zz_* fixture is shared: name each one you delete in the commit message, or do not delete it."
  exit 1
fi
echo "== ZZ DELETE GUARD GREEN: $checked zz_* deletion(s) checked in $RANGE, every one named in its commit message"
exit 0
