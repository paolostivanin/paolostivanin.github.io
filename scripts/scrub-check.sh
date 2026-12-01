#!/bin/bash
# Fail if anything under content/ points at internal systems.
#
# The patterns committed here are generic. A local, uncommitted list of
# extra patterns (hostnames and the like) is read from private/denylist.txt
# when present, so the pre-commit hook is stricter than CI.
#
# Usage: scripts/scrub-check.sh [path...]   (default: content/)

set -u
root=$(cd "$(dirname "$0")/.." && pwd)
cd "$root" || exit 2
paths=("$@")
[ ${#paths[@]} -eq 0 ] && paths=(content)

# Hard failures: internal hosts, internal build service, incident and job
# group references.
deny=(
    '[a-z0-9.-]+\.suse\.de\b'
    '\bOSD\b'
    '\bIBS\b'
    'Maintenance:/[0-9]+'
    '\bSUSE:Maintenance:[0-9]+'
    '\bgroupid=[0-9]+'
    '\bjob_groups?/[0-9]+'
    '\bincidents?/[0-9]+'
)

# Warnings: things that may be secrets. Reverse-engineering posts must never
# publish keys, tokens or raw captures.
warn=(
    '\b(api[_-]?key|token|psk|secret|passw(or)?d)\b\s*[:=]'
    '\b[0-9a-fA-F]{32,}\b'
    '\b[A-Za-z0-9+/]{40,}={0,2}'
)

private_list="$root/private/denylist.txt"
if [ -r "$private_list" ]; then
    while IFS= read -r p; do
        [[ -z "$p" || "$p" == \#* ]] && continue
        deny+=("$p")
    done < "$private_list"
fi

rc=0
for p in "${deny[@]}"; do
    if out=$(grep -rnIEi --include='*.md' -e "$p" "${paths[@]}" 2>/dev/null); then
        echo "DENY  /$p/"
        echo "$out" | sed 's/^/      /'
        rc=1
    fi
done
for p in "${warn[@]}"; do
    if out=$(grep -rnIE --include='*.md' -e "$p" "${paths[@]}" 2>/dev/null); then
        echo "WARN  /$p/ (check it is not a secret)"
        echo "$out" | sed 's/^/      /'
    fi
done

if [ $rc -ne 0 ]; then
    echo "scrub-check: internal references found, see DENY lines above." >&2
else
    echo "scrub-check: OK"
fi
exit $rc
