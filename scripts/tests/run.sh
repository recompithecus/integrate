#!/usr/bin/env nix
#! nix shell nixpkgs#bash nixpkgs#coreutils nixpkgs#git nixpkgs#jq nixpkgs#rust-script nixpkgs#cargo nixpkgs#rustc nixpkgs#gcc nixpkgs#python3 nixpkgs#diffutils nixpkgs#gnutar nixpkgs#gnused --command bash
# shellcheck shell=bash
set -euo pipefail
root=$(cd -- "$(dirname -- "$0")/../.." && pwd)
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
trap 'exit 130' INT
trap 'exit 143' TERM
trap 'exit 129' HUP
mkdir "$work/tmp"
export TMPDIR="$work/tmp" FIXTURE="$work" PATH="$root/scripts/tests/fixtures:$PATH"
export GIT_CONFIG_COUNT=1 GIT_CONFIG_KEY_0="url.file://$work/.insteadOf" GIT_CONFIG_VALUE_0=https://github.com/test/
export GIT_CONFIG_GLOBAL=/dev/null GIT_CONFIG_SYSTEM=/dev/null
export GIT_AUTHOR_NAME=Fixture GIT_AUTHOR_EMAIL=fixture@example.com GIT_COMMITTER_NAME=Fixture GIT_COMMITTER_EMAIL=fixture@example.com

rebuild() { RUSTFLAGS='-D warnings' rust-script "$root/scripts/rebuild" "$@"; }
fork() { git --git-dir="$work/fork.git" "$@"; }
branch() { fork rev-parse "refs/heads/$1"; }
status() { fork show integration:.github/README.md; }
seed() { git -C "$work/seed" "$@"; }
put() { printf '%s\n' "$2" > "$work/seed/$1"; seed add -- "$1"; seed commit -qm "Write $1"; }
pr() {
  jq -n --arg sha "$1" --arg state "$2" '[{number: 1, state:$state, url:"https://github.com/test/upstream/pull/1", createdAt:"2020-01-01T00:00:00Z", mergedAt:null, headRefName:"pr/topic", headRefOid:$sha, headRepository:{name:"fork"}, headRepositoryOwner:{login:"test"}, reviewDecision:"APPROVED", statusCheckRollup:[]}]' > "$work/prs.json"
}

rc=0
rebuild bad > "$work/invalid.out" 2> "$work/invalid.err" || rc=$?
[[ $rc == 2 && ! -s "$work/invalid.out" ]]
grep -Fxq 'Usage: rebuild [--integration-only] OWNER/REPO' "$work/invalid.err"
RUSTFLAGS='-D warnings' rust-script --test "$root/scripts/rebuild"

printf '%s\n' '{"full_name":"test/fork","default_branch":"main","fork":true,"private":false,"archived":false,"topics":["fork-integration"],"parent":{"full_name":"test/upstream","default_branch":"main"}}' > "$work/repo.json"
git init -q --bare -b main "$work/upstream.git"
git init -q --bare -b main "$work/fork.git"
git init -q -b main "$work/seed"
put overlap initial
seed push -q "$work/fork.git" main
seed switch -qc pr/topic
put patch pr
old_pr=$(seed rev-parse HEAD)
pr "$old_pr" OPEN
seed switch -qc local/a-conflict main
put overlap local
seed switch -qc local/z-clean main
put final clean
seed push -q "$work/fork.git" pr/topic local/a-conflict local/z-clean
seed switch -q main
put overlap upstream
upstream=$(seed rev-parse HEAD)
seed push -q "$work/upstream.git" main

rebuild test/fork > "$work/once.json"
first=$(branch integration)
[[ $(branch pr/topic) != "$old_pr" ]]
fork merge-base --is-ancestor "$old_pr" pr/topic
fork merge-base --is-ancestor "$upstream" pr/topic
status | grep -Fq 'Left out: merge conflict'
status | grep -Fq 'local/z-clean'
status | grep -Fq 'Open · Approved · No checks'
status | grep -Fq '**Topic** · <code>pr/topic</code>'
status | grep -Fq 'Notch: not included'
status | grep -Fq 'git-pull-request-dark.svg'
pr "$(branch pr/topic)" OPEN
rebuild test/fork > "$work/twice.json" 2> "$work/twice.err"
grep -Fq 'no-op (same inputs)' "$work/twice.err"
cmp "$work/once.json" "$work/twice.json"
[[ $(branch integration) == "$first" ]]

# Teach a resolution in a real Git checkout, then publish just its cache.
if seed -c rerere.enabled=true merge --no-edit local/a-conflict >&2; then exit 1; fi
printf '%s\n' resolved > "$work/seed/overlap"
seed -c rerere.enabled=true rerere
seed add -- overlap
seed commit -qm resolved
git clone -qb meta/rerere "$work/fork.git" "$work/cache"
mkdir -p "$work/cache/rr-cache"
for file in "$work"/seed/.git/rr-cache/*/{preimage,postimage}; do
  dir=$(basename -- "$(dirname -- "$file")")
  mkdir -p "$work/cache/rr-cache/$dir"
  cp "$file" "$work/cache/rr-cache/$dir/"
done
git -C "$work/cache" add rr-cache
git -C "$work/cache" commit -qm 'Teach rerere'
git -C "$work/cache" push -q origin meta/rerere
rebuild test/fork > "$work/resolved.json"
status | grep -Fq 'Reason: incompatible · Included'
[[ $(fork show integration:overlap) == resolved ]]
[[ $(fork for-each-ref --format='%(objectname)' refs/tags/integration/) == "$first" ]]

closed=$(branch pr/topic)
pr "$closed" CLOSED
rebuild test/fork > "$work/closed.json"
[[ $(branch local/topic) == "$closed" ]]
if fork show-ref --verify --quiet refs/heads/pr/topic; then exit 1; fi
status | grep -Fq 'Moved to local/topic'
[[ -z $(ls -A "$TMPDIR") ]]
mkdir -p "$work/page/.github"
fork archive integration .github/README.md .github/assets .github/icons | tar -x -C "$work/page"
cmp "$root/.github/icons/lucide/LICENSE" "$work/page/.github/icons/fork-integration/lucide/LICENSE"
python3 "$root/scripts/lint-readme" "$work/page/.github/README.md"
sed -i 's/alt="[^"]*"/alt=""/' "$work/page/.github/README.md"
if python3 "$root/scripts/lint-readme" "$work/page/.github/README.md"; then
  echo 'Expected lint to reject missing alt text' >&2
  exit 1
fi

mkdir "$work/hub"
cp -r "$root/README.md" "$root/.github" "$work/hub"
python3 "$root/scripts/update-readme" hub "$work/hub" < "$root/.github/status/page.json"
cmp "$root/README.md" "$work/hub/README.md"
for theme in light dark; do
  cmp "$root/.github/assets/integration-hero-$theme.svg" "$work/hub/.github/assets/integration-hero-$theme.svg"
done
printf '%s\n' '[{"fork":"team/library-fork","cycle":"1","left_out":[],"rebuilt":"2026-01-01T10:00:00Z"}]' > "$work/reports.json"
printf '%s\n' '{}' > "$work/run.json"
jq -en --slurpfile inventory "$root/scripts/tests/fixtures/inventory.json" \
  --slurpfile reports "$work/reports.json" --slurpfile run "$work/run.json" \
  --arg cycle 1 --arg more '' --arg discovery success -f "$root/scripts/status-page.jq" > "$work/page.json"
jq -e '[.forks[].state] == ["ready", "left-out"]' "$work/page.json" > /dev/null
echo 'Git integration and README fixtures passed.'
