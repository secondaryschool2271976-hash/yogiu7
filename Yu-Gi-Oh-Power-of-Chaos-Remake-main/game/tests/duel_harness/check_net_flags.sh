#!/bin/bash
# Guard for net_client.gd: the unknown-argument whitelist must accept every flag the client reads
# (_arg("x")) AND every flag this repo's own scripts pass to it. A missing name makes the client exit 6
# at startup, which killed every net cell while the harness itself still looked fine.
F="$(dirname "$0")/net_client.gd"
reads=$(grep -o '_arg("[A-Za-z0-9_]*"' "$F" | sed 's/_arg("//; s/"$//' | sort -u)
passed=$(grep -rhoE '\-\-[A-Za-z0-9_]+=' "$(dirname "$0")"/../.. --include=*.sh --exclude=check_net_flags.sh | sed 's/^--//; s/=$//' | sort -u)
listed=$(sed -n '/var known := \[/,/\]/p' "$F" | grep -o '"[A-Za-z0-9_]*"' | sed 's/"//g' | sort -u)
need=$(printf '%s\n%s\n' "$reads" "$passed" | sort -u)
missing=$(comm -23 <(printf '%s\n' "$need") <(printf '%s\n' "$listed"))
if [ -n "$missing" ]; then
  echo "!! net_client.gd would exit 6 on flags that are read or passed but not whitelisted:"
  printf '   %s\n' $missing
  exit 1
fi
echo "OK: $(printf '%s\n' "$reads" | wc -l) flags read, $(printf '%s\n' "$passed" | wc -l) passed by scripts, all whitelisted"
