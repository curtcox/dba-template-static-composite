#!/usr/bin/env bash
# One-time setup, run by the account owner on a machine with an enrolled dba device and the gh CLI:
#   1. creates the devicebasedauth.org trust policy (dba/trust-policy.json, plus this repository's
#      numeric ids and the sites you chose) that lets the publish workflow get a credential;
#   2. optionally routes this repository's pushes to a subetha topic (needs the DBA GitHub App);
#   3. sets the repository variables the publish workflow reads (DBA_POLICY, CRONLY_JOB, SUBETHA_TOPIC).
# --dry-run prints the requests and changes nothing.
set -euo pipefail
here="$(cd "$(dirname "$0")/.." && pwd)"
usage() { echo "usage: setup.sh [--dry-run] [--job CRONLY_JOB] [--topic SUBETHA_TOPIC] [--route] [--repository-id N --owner-id N] [--origin URL]" >&2; exit 2; }
dry=false; job=""; topic=""; route=false; repo_id=""; owner_id=""; origin="https://devicebasedauth.org"
while (( $# )); do
  case "$1" in
    --dry-run) dry=true ;;
    --job) job="${2:?}"; shift ;;
    --topic) topic="${2:?}"; shift ;;
    --route) route=true ;;
    --repository-id) repo_id="${2:?}"; shift ;;
    --owner-id) owner_id="${2:?}"; shift ;;
    --origin) origin="${2%/}"; shift ;;
    *) usage ;;
  esac
  shift
done
[[ -z "$job" || "$job" =~ ^[a-z0-9-]{1,64}$ ]] || { echo "--job must be a cronly job name" >&2; exit 2; }
[[ -z "$topic" || "$topic" =~ ^(@[a-z0-9_-]+/[A-Za-z0-9._-]+|t_[0-9a-z]{26})$ ]] || { echo "--topic must be a subetha topic such as @me/site" >&2; exit 2; }
if [[ -z "$repo_id" || -z "$owner_id" ]]; then
  read -r repo_id owner_id < <(gh api "repos/{owner}/{repo}" --jq '"\(.id) \(.owner.id)"')
fi

# The policy: the template's file, this repository's ids, and a grant per site you chose.
# shellcheck disable=SC2016 # JavaScript, not shell, inside the quotes
policy="$(node -e '
  const [file, repo, owner, job, topic] = process.argv.slice(1);
  const p = JSON.parse(require("fs").readFileSync(file, "utf8"));
  p.match = { repository_id: repo, repository_owner_id: owner, ...p.match };
  if (job) { p.aud.push("cronly.org"); p.grants.push({ actions: ["cronly:run"], resources: [`job:${job}`] }); }
  if (topic) { p.aud.push("subetha.us"); p.grants.push({ actions: ["subetha:publish"], resources: [topic] }); }
  console.log(JSON.stringify(p));
' "$here/dba/trust-policy.json" "$repo_id" "$owner_id" "$job" "$topic")"
routebody=""
if $route && [[ -n "$topic" ]]; then
  routebody="$(node -e 'const [repo, topic] = process.argv.slice(1); console.log(JSON.stringify({ events: ["push"], filters: { repository_ids: [repo], refs: ["refs/heads/main"] }, destination: { kind: "subetha", topic } }))' "$repo_id" "$topic")"
fi

if $dry; then
  echo "POST $origin/api/v1/workload/trust-policies"; echo "$policy"
  [[ -n "$routebody" ]] && { echo "POST $origin/api/v1/github/routes"; echo "$routebody"; }
  echo "gh variable set DBA_POLICY${job:+ CRONLY_JOB=$job}${topic:+ SUBETHA_TOPIC=$topic}"
  exit 0
fi

answer="$(dba curl -sS --fail-with-body -X POST -H 'Content-Type: application/json' --data "$policy" "$origin/api/v1/workload/trust-policies")" || { echo "devicebasedauth.org refused the trust policy: $answer" >&2; exit 1; }
id="$(node -e 'console.log(JSON.parse(process.argv[1]).id)' "$answer")"
echo "Trust policy $id created."
gh variable set DBA_POLICY --body "$id"
[[ -n "$job" ]] && gh variable set CRONLY_JOB --body "$job"
[[ -n "$topic" ]] && gh variable set SUBETHA_TOPIC --body "$topic"
if [[ -n "$routebody" ]]; then
  if r="$(dba curl -sS --fail-with-body -X POST -H 'Content-Type: application/json' --data "$routebody" "$origin/api/v1/github/routes")"; then echo "Route created: $r"
  else echo "The push route was not created (is the DBA GitHub App installed on this repository?): $r" >&2; fi
fi
echo "Done. Push to main to publish."
