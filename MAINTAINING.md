# Maintaining

A rebuild starts from the fork's selected upstream base branch, or the upstream default branch if none is selected. It merges open `pr/*` branches in order of PR age, then `local/*` branches in name order.

```mermaid
flowchart TD
    pr([Open an upstream PR]) --> apply{Branch merges?}
    apply -- yes --> included[In integration]
    apply -- conflict --> blocked[Leaves integration until the conflict is resolved]
    blocked -- refresh branch or teach rerere --> apply
    included -- upstream moves --> apply
    included -- PR merges --> merged[Leaves integration and the fork page, and deletes the source branch]
    included -- PR closes --> closed[Leaves pr/ and moves to local/]
    blocked -- PR merges --> merged
    blocked -- PR closes --> closed
    closed --> local[Next rebuild tries it as a fork-only change]
```

## Choose the upstream base branch

For a non-default base, push a `meta/upstream-base` branch to the fork. Commit a plain text file named `branch` at its root. Put only the upstream branch name (for example, `release/v2`) in that file, not a SHA, tag, or `refs/heads/` prefix. A small orphan branch works; the rebuild reads the file without merging that branch into `integration`. Keep `meta/rerere` separate.

The branch must exist on the fork's immediate upstream parent. A malformed file or missing upstream branch stops the rebuild without publishing. Remove `meta/upstream-base` to return to the upstream default branch. Rebuild to apply the change and check that the upstream base badge on the fork page links to the expected commit. The badge shows the commit SHA, not the branch name, which can identify the project.

## Match a PR

The rebuild matches an open PR by its fork and `pr/*` branch. If it finds one, it fast-forwards the branch with a merge from the selected upstream base when possible.

To mirror an open PR from another fork, copy its exact head commit to `pr/<topic>`. In a Git checkout, replace `UPSTREAM_OWNER/UPSTREAM_REPO`, `NUMBER`, `OWNER/REPO`, and `TOPIC`:

```sh
sha=$(gh pr view NUMBER --repo UPSTREAM_OWNER/UPSTREAM_REPO --json headRefOid --jq .headRefOid) &&
  git fetch https://github.com/UPSTREAM_OWNER/UPSTREAM_REPO.git refs/pull/NUMBER/head &&
  test "$(git rev-parse FETCH_HEAD)" = "$sha" &&
  git push https://github.com/OWNER/REPO.git "$sha:refs/heads/pr/TOPIC"
```

If the fetched SHA differs, read the PR head again before you retry. Do not merge or rebase the mirror. A unique open PR with that SHA counts. Check for `SHA match` on the fork page after the rebuild. The rebuild does not advance a mirror. Copy its new head if the PR changes.

A terminal PR can retire only a branch at that PR's head SHA. For a mirror, the rebuild must also have seen the match before. A merged PR retires the branch, and the fork page drops its row. A closed PR moves it to `local/<topic>`. That rebuild shows the old `pr/*` row as `Moved to local/<topic>` next to the new `local/*` row. If the local name collides with different work, the rebuild keeps both refs and reports the collision.

## Read a branch entry

| Field | Source |
|---|---|
| `Forwarded` | The matched upstream PR, if any. A SHA match identifies a mirror. |
| `Reason` | `temporary` for `pr/*`; `incompatible` for `local/*`, meaning this fork carries the change itself. The prefix does not identify build-only changes. |
| Last rebuild | The page shows the rebuild time and the upstream base commit. Review, checks and days open are snapshots from that run. |
| Applied upstream | The fork page shows no row for a branch whose PR merged. The rebuild report keeps each merge for 14 days, and the weekly digest links to recent merges. |

A fork with no `pr/*` or `local/*` branches says that it carries no changes.

The shelf uses green for approved PRs with no reported blockers and gold for other included PRs. Purple marks included fork-only changes. A notch marks a branch not included in that rebuild. Use the text for the reason, not the color.

## Resolve a conflict

1. In a scratch clone, enable `rerere` and copy the existing `meta/rerere:rr-cache/` into `.git/rr-cache`.
2. Reproduce and resolve the conflict, then run `git rerere`.
3. In a separate checkout of `meta/rerere`, copy the resulting `preimage*` and `postimage*` files under `rr-cache/`.
4. Commit and push `meta/rerere`. Do not add `thisimage*` or other files.

## Rebuild and report

The rebuild writes JSON to stdout and progress to stderr. With unchanged inputs, the fork rebuild does not push. Review, check, or age changes alone do not trigger a rebuild. When you change the fork page, bump `MARKER` in `scripts/rebuild`. The next rebuild of each fork then runs once and writes the new page, even with unchanged inputs.

A rebuild sends ref changes in one atomic push. It leases `integration`, fast-forwards open PR branches, and tags the result as `integration/<UTC date>-<12-char integration commit SHA>`. Rebuilds with different results get separate tags even when the upstream base and date are the same. Existing tags are never moved, including tags created under the old upstream-SHA naming scheme. `--integration-only` refuses changes to `pr/*` and `local/*`, and skips tag publication.

A full workflow run still commits a heartbeat and the fork list to the hub, even if no fork changes. Set `dry_run` to skip the hub status push and digest. Fork rebuilds still push when needed. A run with `fork` set leaves the hub status and digest alone. A full scan updates both. A multi-batch `dry_run` passes that setting to each continuation.

The workflow batches discovery at 64 forks per job matrix. It keeps reports from earlier batches for the weekly digest, which lists recent merges, branches left out, and missing reports. GitHub can disable scheduled workflows after 60 days without repository activity. The heartbeat keeps activity on the default branch, but it cannot restart a disabled schedule.

## Run locally

Use Nix and a full checkout of this hub, including `.github/icons`. Run the commands from the checkout root. Use a GitHub account with write access to the fork.

The scripts use `gh` from their Nix shebangs. If neither `GH_TOKEN` nor `GITHUB_TOKEN` has a value, they check `gh auth status --hostname github.com`. If that check fails, export the token from an authenticated `gh` before you retry:

```sh
export GH_TOKEN=$(gh auth token)
```

To discover and rebuild one fork, replace `OWNER/REPO` below. The discovery script writes `inventory.json` in its working directory and appends the matrix to `GITHUB_OUTPUT`.

```sh
hub=$PWD
work=$(mktemp -d)
(
  cd "$work" &&
    FORK=OWNER/REPO AFTER=0 CYCLE=1 GITHUB_OUTPUT="$work/outputs" "$hub/scripts/discover-forks" &&
    repo=$(nix shell nixpkgs#jq -c jq -er '.[0].repo' inventory.json) &&
    "$hub/scripts/rebuild" "$repo"
)
```

Read `matrix` in `$work/outputs` to see the workflow's rebuild inputs. For an owner scan, omit `FORK` and set `DEFAULT_OWNER` to the hub owner. Set `FORK_OWNERS` to override it with a space-separated list. If `more` contains a cursor, pass it as `AFTER` with the same numeric `CYCLE` and a fresh output file.

If you already know the fork, run `scripts/rebuild OWNER/REPO` directly. The scripts in these examples do not publish hub status or a digest.

Optional: `act workflow_dispatch -W .github/workflows/integrate.yml --input fork=OWNER/REPO -s INTEGRATE_TOKEN` needs a container runtime and reads `INTEGRATE_TOKEN` from the environment.

## Scripts

| Script | Job |
|---|---|
| `discover-forks` | List opted-in public forks and prepare the matrix. |
| `rebuild` | Rebuild one fork and emit its report. |
| `update-readme` | Render a README and both hero SVGs from JSON on stdin. |
| `publish-status` | Gather reports and commit the hub's heartbeat and fork list. |
| `add-icon` | Copy a pinned Lucide or Simple Icons icon in both themes. See [licenses](.github/icons/README.md). |
| `lint-readme` | Check README markup, image paths, badges and generated markers. |
| `tests/run.sh` | Run the Git fixtures and README checks. |

The README layout follows [nur-packages](https://github.com/simonwjackson/nur-packages). Edit text outside the `AUTOGEN` blocks. To regenerate the hub page, run `./scripts/update-readme hub . < .github/status/page.json`.
