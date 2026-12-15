#!/usr/bin/env bash
# A small check that the page is a complete HTML document before it is published.
set -euo pipefail
file="${1:?usage: check-site.sh FILE}"
fail() { echo "FAIL: $file: $*"; exit 1; }
[[ -s "$file" ]] || fail "empty"
grep -qi '^<!DOCTYPE html>' <<< "$(head -c 15 "$file")" || fail "does not start with <!DOCTYPE html>"
grep -qi '<title>[^<]\+</title>' "$file" || fail "has no <title>"
grep -qi '<meta charset="utf-8">' "$file" || fail "has no <meta charset=\"utf-8\">"
size=$(wc -c < "$file")
(( size <= 1048576 )) || fail "is larger than 1 MiB"
echo "site OK: $file ($size bytes)"
