#!/bin/bash
# Guard for net_client.gd: the unknown-argument whitelist must accept every flag the client actually
# reads AND every flag this repo's own scripts pass to it. A missing name makes the client exit 6 at
# startup, which kills every net cell while the harness itself still looks fine.
#
# Flags are read by more than one idiom, so all of these count as "read":
#   _arg("x")            the helper used almost everywhere
#   begins_with("--x")   hand-rolled parsing
#   "--x="               a literal flag prefix in a comparison
# Usage: check_net_flags.sh [--fix]
set -u
F="$(dirname "$0")/net_client.gd"
fix=0
[ "${1:-}" = "--fix" ] && fix=1
reads=$(
  { grep -o '_arg("[A-Za-z0-9_]*"' "$F" | sed 's/_arg("//; s/"$//'
    grep -o 'begins_with("--[A-Za-z0-9_]*"' "$F" | sed 's/begins_with("--//; s/"$//'
    grep -o '"--[A-Za-z0-9_]*="' "$F" | sed 's/"--//; s/="$//'
  # A name ending in _ is a dynamic prefix (_arg("atkid_" + role)), not a flag of its own.
  } | sort -u | grep -v '_$'
)
# Only the scripts that actually launch net_client.tscn. A --flag= that belongs to another tool is not a
# net_client flag, and scanning every script made this guard fail on fifteen names it could not act on.
passed=$(grep -rlE 'net_client\.tscn' "$(dirname "$0")"/../.. --include=*.sh --exclude=check_net_flags.sh \
  | xargs -r grep -hoE '\-\-[A-Za-z0-9_]+=' | sed 's/^--//; s/=$//' | sort -u)
listed=$(sed -n '/var known := \[/,/\]/p' "$F" | grep -o '"[A-Za-z0-9_]*"' | sed 's/"//g' | sort -u)
need=$(printf '%s\n%s\n' "$reads" "$passed" | sort -u)
missing=$(comm -23 <(printf '%s\n' "$need") <(printf '%s\n' "$listed"))
if [ -n "$missing" ] && [ $fix -eq 1 ]; then
  all=$(printf '%s\n%s\n' "$listed" "$missing" | sort -u)
  python3 - "$F" <<'PY' "$all"
import sys, re
f, allnames = sys.argv[1], sys.argv[2].split('\n')
src = open(f).read()
names = sorted(set(n for n in allnames if n))
m = re.search(r'\n(\t+)var known := \[(.*?)\]', src, re.S)
ind = m.group(1)
out = [ind + 'var known := [']
cur = ind + '\t'
for i, n in enumerate(names):
    piece = '"%s"' % n + (', ' if i < len(names) - 1 else ']')
    if len(cur) + len(piece) > 108:
        out.append(cur.rstrip()); cur = ind + '\t'
    cur += piece
out.append(cur)
open(f, 'w').write(src[:m.start()] + '\n' + '\n'.join(out) + src[m.end():])
PY
  echo "added $(printf '%s\n' "$missing" | wc -l) flag(s): $(printf '%s ' $missing)"
  listed=$(sed -n '/var known := \[/,/\]/p' "$F" | grep -o '"[A-Za-z0-9_]*"' | sed 's/"//g' | sort -u)
  missing=$(comm -23 <(printf '%s\n' "$need") <(printf '%s\n' "$listed"))
  [ -z "$missing" ] && { echo "OK after --fix: $(printf '%s\n' "$reads" | wc -l) read, $(printf '%s\n' "$passed" | wc -l) passed, all whitelisted"; exit 0; }
fi
if [ -n "$missing" ]; then
  echo "!! net_client.gd would exit 6 on flags that are read or passed but not whitelisted:"
  printf '   %s\n' $missing
  echo "   (re-run with --fix to add them)"
  exit 1
fi
echo "OK: $(printf '%s\n' "$reads" | wc -l) flags read, $(printf '%s\n' "$passed" | wc -l) passed by scripts, all whitelisted"
