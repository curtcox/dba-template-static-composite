#!/usr/bin/env bash
# Checks what the publish steps sent through the stub dba (CI's wiring job).
set -euo pipefail
log="${1:?usage: check-wiring.sh CALL-LOG}"
fail() { echo "FAIL: $*"; echo "--- calls"; cat "$log"; exit 1; }
grep -q -- '-H Content-Type: text/html --data-binary @site/index.html https://hashbin.org/api/content?retention_months=1' "$log" || fail "the page upload"
grep -q '"site":"hashbin.org"' "$log" || fail "the provenance request"
grep -q 'https://hashbin.org/api/content/AAAAAABPstubcid1/provenance' "$log" || fail "attaching provenance"
grep -q 'https://cronly.org/api/jobs/site-check/run' "$log" || fail "the cronly run"
grep -qF '"url":"https://hashbin.org/AAAAAABPstubcid1"' "$log" || fail "the page URL passed to cronly"
grep -qF '"topic":"@me/site"' "$log" || fail "the subetha topic"
grep -qF '"click":"https://hashbin.org/AAAAAABPstubcid1"' "$log" || fail "the notification link"
[[ "${CID:-}" == "AAAAAABPstubcid1" ]] || fail "cid output: ${CID:-}"
[[ "${URL:-}" == "https://hashbin.org/AAAAAABPstubcid1" ]] || fail "url output: ${URL:-}"
[[ "${PROVENANCE:-}" == "prv_0000000000000001" ]] || fail "provenance output: ${PROVENANCE:-}"
[[ "${RUN_ID:-}" == "acct:site-check:manual:k1" ]] || fail "run-id output: ${RUN_ID:-}"
[[ "${MESSAGE_ID:-}" == "01JSTUBMSG" ]] || fail "message-id output: ${MESSAGE_ID:-}"
echo "wiring OK: $(wc -l < "$log" | tr -d ' ') calls"
