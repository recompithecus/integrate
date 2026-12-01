# Maintaining

A rebuild starts from the upstream default branch. It merges open `pr/*` branches in order of PR age, then `local/*` branches in name order.

```mermaid
flowchart TD
    pr([Open an upstream PR]) --> apply{Branch merges?}
    apply -- yes --> included[In integration]
    apply -- conflict --> blocked[Leaves integration until the conflict is resolved]
    blocked -- refresh branch or teach rerere --> apply
    included -- upstream moves --> apply
    included -- PR merges --> merged[Leaves integration and deletes the source branch]
    included -- PR closes --> closed[Leaves pr/ and moves to local/]
    blocked -- PR merges --> merged
    blocked -- PR closes --> closed
    closed --> local[Next rebuild tries it as a fork-only change]
```

## Match a PR

The rebuild matches an open PR by its fork and `pr/*` branch. If it finds one, it fast-forwards the branch with a merge from upstream when possible.

To mirror a PR from another fork, copy its exact head commit to `pr/<topic>`. A unique open PR with that SHA counts. The rebuild does not advance a mirror. Copy its new head if the PR changes.

A terminal PR can retire only a branch at that PR's head SHA. For a mirror, the rebuild must also have seen the match before. A merged PR retires the branch. A closed PR moves it to `local/<topic>`. If the local name collides with different work, the rebuild keeps both refs and reports the collision.

## Read a branch entry

| Field | Source |
|---|---|
| `Forwarded` | The matched upstream PR, if any. A SHA match identifies a mirror. |
| `Reason` | `temporary` for `pr/*`; `incompatible` for `local/*`, meaning this fork carries the change itself. The prefix does not identify build-only changes. |
| Last rebuild | The page shows the rebuild time and upstream base. Review, checks and days open are snapshots from that run. |
| Applied upstream | The branch row names the merged PR when the rebuild retires it. The weekly digest links to recent merges. |

The shelf uses green for approved PRs with no reported blockers and gold for other included PRs. Purple marks included fork-only changes. A notch marks a branch not included in that rebuild. Use the text for the reason, not the color.

## Resolve a conflict

1. In a scratch clone, enable `rerere` and copy the existing `meta/rerere:rr-cache/` into `.git/rr-cache`.
2. Reproduce and resolve the conflict, then run `git rerere`.
3. In a separate checkout of `meta/rerere`, copy the resulting `preimage*` and `postimage*` files under `rr-cache/`.
4. Commit and push `meta/rerere`. Do not add `thisimage*` or other files.

## Rebuild and report

Run `./scripts/rebuild OWNER/REPO` with Nix and an authenticated `gh`. The script writes JSON to stdout and progress to stderr. With unchanged inputs it does not push. Review, check, or age changes alone do not trigger a rebuild.

A rebuild sends ref changes in one atomic push. It leases `integration`, fast-forwards open PR branches, and tags the result as `integration/<UTC date>-<12-char upstream SHA>`. A second rebuild with the same date and base keeps the first tag. `--integration-only` refuses changes to `pr/*` and `local/*`, and skips tag publication.

Each run commits a heartbeat and the generated fork list to the hub's default branch. The workflow batches discovery at 64 forks per job matrix. It keeps reports from earlier batches for the weekly digest, which lists recent merges, branches left out, and missing reports. GitHub can disable scheduled workflows after 60 days without repository activity. The heartbeat keeps activity on the default branch, but it cannot restart a disabled schedule.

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
