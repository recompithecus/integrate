# Fork integration

Use `integration` as the default branch of a public recomp fork. Its home page shows the latest build of the branch, not the upstream README. See [MegaMan8Recomp](https://github.com/recompithecus/MegaMan8Recomp) for an example.

## Add a fork

1. Fork the upstream repo into `recompithecus`. Add the `recomp-integration` topic.
2. Push each patch for upstream to `pr/<topic>`. Open its PR from that branch yourself. Push fork-only changes to `local/<topic>`.
3. Run **Actions → Fork integration → Run workflow** with both inputs blank, or wait for the nightly run. After the first successful rebuild, set the fork's default branch to `integration` in its GitHub settings. The workflow does not need repository admin access.

Do not commit to `integration`. It starts from the upstream default branch. The rebuild merges open PR branches oldest first, then `local/*` in alphabetical order. A conflict leaves that branch out, not the ones after it. The last commit writes `.github/README.md` with the result.

The rebuild deletes a `pr/*` branch when its upstream PR is merged. It moves a closed, unmerged branch to `local/<topic>`. If that name is taken by different work, it leaves both refs alone and reports the collision. It will not delete a branch whose tip no longer matches the terminal PR's head SHA. For an open PR from the org fork, it merges the upstream default branch into the PR branch if needed and if the merge succeeds. That push is a fast-forward, never a force-push.

**Migration from a personal fork:** Push the exact head commit of the existing PR to `pr/<topic>` in the org fork. If the PR does not come from the org fork, a unique open PR with the same head SHA counts. The rebuild does not advance this mirror: that would break the SHA match and would not update the real PR. If the personal PR head changes, mirror the new head. Once the rebuild has seen the match, it can retire the mirror when that PR closes at the same SHA. No mapping file is needed.

### Conflicts, tags, and no-ops

Git remembers resolutions in `meta/rerere`. The branch tree contains only `rr-cache/` with Git's `preimage` and `postimage` files. To teach a resolution, reproduce the conflict in a scratch clone with `rerere.enabled=true` and with the existing cache copied into `.git/rr-cache`. Resolve the conflict and run `git rerere`. In a separate checkout of `meta/rerere`, add the resulting `preimage*` and `postimage*` files under `rr-cache/`, commit, and push that branch normally. The next run uses the new cache. Do not add `thisimage*` or other files.

With the same upstream SHA, managed branch heads, PR associations and states, and cache, the fork gets no push. The README's review decision, checks, and days open are snapshots, not live counters. Changes to those fields alone do not rebuild the branch.

A rebuild creates `integration/<UTC date>-<12-char upstream SHA>`. If another rebuild uses the same date and upstream SHA, the branch still updates but the immutable tag stays on the first rebuild. Permit leased force-pushes to `integration`, branch deletions on `pr/*`, and creation (but not changes) of `integration/*` tags in any fork rulesets. The rebuild sends fork changes in one atomic push.

## Set up Actions (Simon)

**Preferred: create an organization GitHub App.**

1. In `recompithecus`, go to **Settings → Developer settings → GitHub Apps → New GitHub App**. Give it a name and the `integrate` repo URL. Turn off the webhook. Choose **Only on this account**.
2. Under **Repository permissions**, set **Contents** and **Workflows** to **Read and write**. Set **Pull requests**, **Checks**, and **Commit statuses** to **Read-only**. GitHub gives **Metadata** read access automatically. No organization permissions are required. Workflows write access lets Git push trees that contain `.github/workflows` files.
3. On the App's settings page, copy the numeric **App ID** and choose **Generate a private key**. Do not commit the downloaded `.pem`.
4. Open **Install App** and install it in `recompithecus`. Choose **All repositories** if adding a topic must be the only enrollment step; this grants the App access to the entire org. The workflow mints a token limited to one opted-in fork at a time. For narrower App access, choose **Only select repositories**, select `MegaMan8Recomp`, and add new forks to the installation as you enroll them. The App does not need access to `integrate` for reporting.
5. In [`integrate` → Settings → Secrets and variables → Actions](https://github.com/recompithecus/integrate/settings/secrets/actions), add repository secrets `APP_ID` (numeric ID) and `APP_PRIVATE_KEY` (the full PEM).
6. In **Settings → Actions → General**, make sure the workflow's actions are allowed and the repository token can request `actions: write`, `contents: write`, and `issues: write` for the status job. Make sure Issues are enabled. Review workflows inherited by the forks before enabling Actions there. An App or PAT push can trigger a fork workflow.
7. Run **Fork integration** with blank inputs. Check the fork job and the `automation-status` branch. If the App cannot read PR data from a public upstream outside its installation, use the PAT fallback below.

**Fallback:** In your personal GitHub settings, go to **Developer settings → Personal access tokens → Tokens (classic)**. Create a token with an expiry and the `public_repo` and `workflow` scopes. Authorize it for the org if required. Add it as the `INTEGRATE_TOKEN` repository secret in `integrate`. The account needs push access to the forks. The workflow tries the App first. It falls back to the PAT if there is no App token or the App rebuild fails. The PAT has the account's public repo access, so prefer the App where it works.

The workflow lists all public org repos with API pagination, so it does not depend on the search index or its result cap. Topic matches run in batches of 64. The workflow dispatches the next batch until the scan is done. A run writes a small heartbeat commit to `automation-status` rather than pushing to the default branch. This is intended to keep the schedule active; GitHub's 60-day inactivity behavior has not been verified here. The first finished scan of each UTC week posts a digest issue with merges from the last seven days, branches left out, and forks that did not report in that scan. Large digests link to the full report.

## Run locally

Use Nix and sign in with `gh auth login`, or set `GH_TOKEN`. Run `./rebuild recompithecus/MegaMan8Recomp`. Standard output is a JSON report. Progress goes to standard error. Run `./tests/run.sh` for the local Git fixtures.
