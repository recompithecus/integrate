# Add a fork

## Enroll a fork

1. Create a public fork under a GitHub user or organization. Give it a code name with `gh repo fork UPSTREAM_OWNER/UPSTREAM_REPO --fork-name NAME` or `gh repo rename`. Pick an oblique word related to the project (a translation, synonym or image of it). Do not use its title, franchise terms, character or place names, publisher, console or words like `recomp`. Set a neutral description. Use `OWNER/REPO` for the fork in the commands below.
2. Add the `fork-integration` topic with `gh repo edit OWNER/REPO --add-topic fork-integration`.
3. Check [access](#set-up-access) and confirm that the nightly scan includes the fork's owner. Check the [branch rules](#check-branch-rules) for the rebuild and the branches you plan to push.
4. If the fork tracks a non-default upstream branch, [declare its base branch](MAINTAINING.md#choose-the-upstream-base-branch) before the first rebuild. The upstream default branch is used otherwise.
5. Push each change for upstream to `pr/<topic>` and open its PR. If an open PR already exists from another fork, [mirror its exact head SHA](MAINTAINING.md#match-a-pr) instead. Do not open a second PR for a mirror.
6. Push changes that stay in the fork to `local/<topic>`.
7. Run `scripts/rebuild OWNER/REPO` from a full checkout of the hub, including `.github/icons`. See [local runs](MAINTAINING.md#run-locally) for Nix and `gh` setup. Or dispatch **Fork integration** in the hub's Actions tab. Set `fork` to `OWNER/REPO` and leave `after` and `cycle` blank. Check that the rebuild succeeded before you continue.
8. Set the fork's default branch with `gh repo edit OWNER/REPO --default-branch integration`. The App does not set the default branch because it would need `Administration: write`.

GitHub shows `.github/README.md` on the fork's home page. This status page shows the code name and the fork's description. Upstream links use neutral labels. The upstream README stays in the tree. Pin builds to an immutable `integration/<UTC date>-<12-char integration commit SHA>` tag, not the moving branch. For an example, see [octet](https://github.com/recompithecus/octet).

For a full scan, leave `fork`, `after`, and `cycle` blank. Set `dry_run` to skip the hub status push and digest. This option still allows pushes to forks.

## Set up access

The hub scans its own owner by default. To scan other owners, set the hub's Actions variable `FORK_OWNERS` to a space-separated list. Include the hub owner if you still want its forks in the scan. The workflow accepts both users and organizations. Each matrix job requests an App token for that fork's owner and repository.

1. Create a GitHub App with the webhook off. If it needs installations on other accounts, allow those accounts to install it.
2. Give the App read and write access to Contents and Workflows. Give it read access to Pull requests, Checks and Commit statuses.
3. Install the App on each owner you scan. Select the forks you want it to manage.
4. Add the numeric App ID and full private key as `APP_ID` and `APP_PRIVATE_KEY` in the hub's Actions secrets. Do not commit the key.
5. Allow the hub workflow to write contents, issue digests and dispatch continuation runs. Permit pushes by the workflow token to the hub's default branch.

The App need not have access to the hub. The hub uses its own workflow token for the heartbeat and digest. Review inherited workflows before enabling Actions on a fork. An App or PAT push can trigger them.

If the App cannot read public upstream PRs or cannot get a token, the workflow can use the `INTEGRATE_TOKEN` secret. Use a classic PAT with an expiry and the `public_repo` and `workflow` scopes. The account needs write access to the enrolled forks. Use the App where it works, since a PAT can reach more repositories.

## Check branch rules

Replace `<branch>` with each branch name. Encode `/` as `%2F`, as in `meta%2Frerere` or `pr%2Ftopic`.

```sh
gh api 'repos/OWNER/REPO/rules/branches/<branch>'
gh api --paginate 'repos/OWNER/REPO/rulesets?includes_parents=true'
gh api --paginate 'repos/OWNER/REPO/branches?protected=true'
```

The first command shows active rules, even for branches that do not exist yet. Use the ruleset list to find inherited rulesets and tag rules. Open each relevant ruleset to check its conditions and bypass list. Check legacy branch protection in **Settings → Branches**, including patterns for branches that do not exist yet.

Check that the rebuild credential can make these changes:

- Create `integration` and `meta/rerere` on the first run. Allow leased force-pushes to `integration` and updates to `meta/rerere` on later runs.
- Fast-forward `pr/*` and delete retired `pr/*` branches. Allow creation of `local/*` when a closed PR moves there.
- Create `integration/*` tags.
