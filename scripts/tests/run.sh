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
  jq -n --arg sha "$1" --arg state "$2" --arg merged "${3:-}" '[{number: 1, state:$state, url:"https://github.com/test/upstream/pull/1", createdAt:"2020-01-01T00:00:00Z", mergedAt:(if $merged == "" then null else $merged end), headRefName:"pr/topic", headRefOid:$sha, headRepository:{name:"fork"}, headRepositoryOwner:{login:"test"}, reviewDecision:"APPROVED", statusCheckRollup:[]}]' > "$work/prs.json"
}

rc=0
rebuild bad > "$work/invalid.out" 2> "$work/invalid.err" || rc=$?
[[ $rc == 2 && ! -s "$work/invalid.out" ]]
grep -Fxq 'Usage: rebuild [--integration-only] OWNER/REPO' "$work/invalid.err"
RUSTFLAGS='-D warnings' rust-script --test "$root/scripts/rebuild"

printf '%s\n' '{"id":42,"name":"fork","owner":{"login":"test"},"full_name":"test/fork","default_branch":"main","fork":true,"private":false,"archived":false,"topics":["fork-integration"],"parent":{"full_name":"test/upstream","default_branch":"main"}}' > "$work/repo.json"

unset GH_TOKEN GITHUB_TOKEN FORK_OWNERS
export FORK='' DEFAULT_OWNER=test AFTER=0 CYCLE=1 GITHUB_OUTPUT="$work/outputs"
discover() (cd "$work" && bash "$root/scripts/discover-forks")
publish() { bash "$root/scripts/publish-status" "$work/scan" "$work/status"; }
auth_message='GH_TOKEN and GITHUB_TOKEN are unset or empty, and gh auth status --hostname github.com failed.'
auth_fix="From an authenticated gh, run: export GH_TOKEN=\$(gh auth token)"
for script in rebuild discover publish; do
  if FIXTURE_AUTH_STATUS=1 "$script" test/fork > "$work/auth.out" 2> "$work/auth.err"; then
    echo "Expected $script to reject missing auth" >&2
    exit 1
  fi
  [[ ! -s "$work/auth.out" ]]
  grep -Fxq "$auth_message" "$work/auth.err"
  grep -Fxq "$auth_fix" "$work/auth.err"
done

expected='[{"id":42,"name":"fork","owner":"test","repo":"test/fork"}]'
FORK=test/Fork GH_TOKEN=fixture FIXTURE_AUTH_STATUS=1 discover
printf 'matrix=%s\nmore=\ncycle=1\n' "$expected" > "$work/expected"
cmp "$work/expected" "$GITHUB_OUTPUT"
[[ $(jq -c . "$work/inventory.json") == "$expected" ]]
: > "$GITHUB_OUTPUT"
discover
cmp "$work/expected" "$GITHUB_OUTPUT"
: > "$GITHUB_OUTPUT"
FORK='' FORK_OWNERS=test AFTER=42 discover
printf 'matrix=[]\nmore=\ncycle=1\n' > "$work/expected"
cmp "$work/expected" "$GITHUB_OUTPUT"
: > "$GITHUB_OUTPUT"
if FORK='test/fork?bad' discover 2> "$work/input.err"; then exit 1; fi
grep -Fxq 'Expected FORK in OWNER/REPO form.' "$work/input.err"
if FORK=test/fork AFTER=1 discover 2> "$work/input.err"; then exit 1; fi
grep -Fxq 'Leave the continuation cursor blank when you select one fork.' "$work/input.err"
mv "$work/repo.json" "$work/eligible.json"
jq '.topics = []' "$work/eligible.json" > "$work/repo.json"
if FORK=test/fork discover 2> "$work/input.err"; then exit 1; fi
grep -Fxq 'Not an eligible fork: test/fork' "$work/input.err"
[[ ! -s "$GITHUB_OUTPUT" ]]
mv "$work/eligible.json" "$work/repo.json"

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

GITHUB_TOKEN=fixture FIXTURE_AUTH_STATUS=1 FIXTURE_PR_PAGES=1 rebuild test/fork > "$work/once.json" 2> "$work/once.err"
grep -Fq 'retrying in 1s' "$work/once.err"
first=$(branch integration)
first_tag=$(fork tag --list 'integration/*' --points-at "$first")
[[ $first_tag == integration/????-??-??-"${first:0:12}" ]]
status | grep -Fq "upstream base: ${upstream:0:12}"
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
# Changed inputs on the same upstream base get another immutable tag.
resolved=$(branch integration)
[[ $(fork rev-parse "$first_tag") == "$first" ]]
[[ $(fork tag --list 'integration/*' --points-at "$resolved") == integration/????-??-??-"${resolved:0:12}" ]]
[[ $(fork tag --list 'integration/*' | wc -l) == 2 ]]

closed=$(branch pr/topic)
pr "$closed" CLOSED
rebuild test/fork > "$work/closed.json"
[[ $(branch local/topic) == "$closed" ]]
if fork show-ref --verify --quiet refs/heads/pr/topic; then exit 1; fi
status | grep -Fq 'Moved to local/topic'
status | grep -Fq '**Topic** · <code>local/topic</code>'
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

# A fork-local override uses a named branch on the immediate parent.
seed switch -qc release/mm8 main
put runtime 'alternate upstream base'
alternate=$(seed rev-parse HEAD)
seed push -q "$work/upstream.git" release/mm8
seed switch --orphan meta/upstream-base
put branch release/mm8
seed push -q "$work/fork.git" meta/upstream-base
rebuild test/fork > "$work/override.json"
fork merge-base --is-ancestor "$alternate" integration
[[ $(fork show integration:runtime) == 'alternate upstream base' ]]
status | grep -Fq "upstream base: ${alternate:0:12}"
if status | grep -Fq 'release/mm8'; then
  echo 'Expected no upstream branch name on the fork page' >&2
  exit 1
fi
status | grep -Fq 'This fork combines its upstream base branch with selected changes'
before_bad_base=$(branch integration)
put branch nonexistent
seed push -q "$work/fork.git" meta/upstream-base
if rebuild test/fork > "$work/base.out" 2> "$work/base.err"; then exit 1; fi
grep -Fq 'refs/heads/nonexistent' "$work/base.err"
put branch 'main:refs/remotes/fork/integration'
seed push -q "$work/fork.git" meta/upstream-base
if rebuild test/fork > "$work/base.out" 2> "$work/base.err"; then exit 1; fi
grep -Fq 'meta/upstream-base:branch must name one upstream branch' "$work/base.err"
[[ $(branch integration) == "$before_bad_base" ]]
seed push -q "$work/fork.git" :meta/upstream-base
rebuild test/fork > "$work/fallback.json"
status | grep -Fq "upstream base: ${upstream:0:12}"

# A description edit on a code-named fork refreshes the page without ref changes.
jq '.description = "Integration fork." | .parent.description = "Upstream game description."' "$work/repo.json" > "$work/described.json"
mv "$work/described.json" "$work/repo.json"
rebuild test/fork > "$work/described-report.json"
status | grep -Fxq '<h1 align="center">fork</h1>'
status | grep -Fxq '<p align="center">Integration fork.</p>'
jq '.description = "Updated integration fork."' "$work/repo.json" > "$work/described.json"
mv "$work/described.json" "$work/repo.json"
rebuild test/fork > "$work/updated-report.json"
status | grep -Fxq '<p align="center">Updated integration fork.</p>'

# A PR merged upstream retires its branch and leaves no row on the fork page.
seed push -q "$work/fork.git" :local/a-conflict :local/z-clean :local/topic
seed switch -qC pr/topic main
put patch merged
merged_pr=$(seed rev-parse HEAD)
seed push -qf "$work/fork.git" pr/topic
pr "$merged_pr" MERGED "$(date -u +%FT%TZ)"
rebuild test/fork > "$work/merged.json"
if fork show-ref --verify --quiet refs/heads/pr/topic; then exit 1; fi
jq -e '.merged == [{url: "https://github.com/test/upstream/pull/1", at: .merged[0].at}] and .left_out == []' "$work/merged.json" > /dev/null
if status | grep -Fq -e 'pr/topic' -e 'Merged' -e 'merged upstream'; then
  echo 'Expected no row for a branch merged upstream' >&2
  exit 1
fi
status | grep -Fxq 'This fork carries no changes.'
if status | grep -Fq -e 'Upstream changes' -e 'No branches in this group.'; then
  echo 'Expected no empty branch groups on a fork that carries no changes' >&2
  exit 1
fi
mkdir -p "$work/empty-page/.github"
fork archive integration .github/README.md .github/assets .github/icons | tar -x -C "$work/empty-page"
python3 "$root/scripts/lint-readme" "$work/empty-page/.github/README.md"
rebuild test/fork > "$work/merged-again.json" 2> "$work/merged-again.err"
grep -Fq 'no-op (same inputs)' "$work/merged-again.err"

# A page from an older renderer version re-renders even with unchanged inputs.
fork cat-file commit integration | sed '1,/^$/d; s/^fork-integration-v6$/fork-integration-v5/' > "$work/old-message"
grep -Fxq fork-integration-v5 "$work/old-message"
old_page=$(fork commit-tree -p integration^ -F "$work/old-message" "integration^{tree}")
fork update-ref refs/heads/integration "$old_page"
rebuild test/fork > "$work/rerendered.json" 2> "$work/rerendered.err"
if grep -Fq 'no-op (same inputs)' "$work/rerendered.err"; then exit 1; fi
[[ $(branch integration) != "$old_page" ]]
fork log -1 --format=%B integration | grep -Fxq fork-integration-v6
[[ $(fork rev-parse integration^) == $(fork rev-parse "$old_page^") ]]

page_fixture="$root/scripts/tests/fixtures/fork-page.json"
render_fork() { python3 "$root/scripts/update-readme" fork "$work/fork-page"; }
fork_page="$work/fork-page/.github/README.md"
render_fork < "$page_fixture"
cmp "$root/scripts/tests/fixtures/fork-page.md" "$fork_page"
grep -Fxq '<h1 align="center">kyanite</h1>' "$fork_page"
grep -Fxq '<p align="center">Integration fork.</p>' "$fork_page"
grep -Fq 'href="https://github.com/test/ExampleGame">Upstream project</a>' "$fork_page"
sed 's/ href="[^"]*"//g' "$fork_page" > "$work/fork-page-body"
if grep -Fq -e 'ExampleGame' -e 'Upstream game description.' -e 'release/mm8' "$work/fork-page-body"; then
  echo 'Expected no upstream name, description or base branch on the code-named fork page' >&2
  exit 1
fi
jq '.fork_name = "ExampleGame"' "$page_fixture" | render_fork
grep -Fxq '<p align="center">Integration fork.</p>' "$fork_page"
jq '.fork_description = null' "$page_fixture" | render_fork
if grep -Fq -e 'Integration fork.' -e 'Upstream game description.' -e 'No upstream description.' -e '<p align="center"></p>' "$fork_page"; then
  echo 'Expected no description paragraph when a code-named fork has no description' >&2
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
