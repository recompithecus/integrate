# Add a fork

1. Fork the upstream repository into a GitHub organization or user account.
2. Give the hub write access to the fork. See [set up access](#set-up-access).
3. Add the `fork-integration` topic to the public fork.
4. Push each change for upstream to `pr/<topic>`. Open its PR yourself.
5. Push changes that stay in the fork to `local/<topic>`.
6. Run **Fork integration** in the hub's Actions tab with both inputs blank. Or wait for the nightly run.
7. After the first successful rebuild, set the fork's default branch to `integration` in GitHub settings.

GitHub shows `.github/README.md` on the fork's home page. The upstream README stays in the tree. For an example, see [MegaMan8Recomp](https://github.com/recompithecus/MegaMan8Recomp).

## Set up access

The hub scans its own owner by default. To scan other owners, set the hub's Actions variable `FORK_OWNERS` to a space-separated list. Include the hub owner if you still want its forks in the scan. The workflow accepts both users and organizations. Each matrix job requests an App token for that fork's owner and repository.

1. Create a GitHub App with the webhook off. If it needs installations on other accounts, allow those accounts to install it.
2. Give the App read and write access to Contents and Workflows. Give it read access to Pull requests, Checks and Commit statuses.
3. Install the App on each owner you scan. Select the forks you want it to manage.
4. Add the numeric App ID and full private key as `APP_ID` and `APP_PRIVATE_KEY` in the hub's Actions secrets. Do not commit the key.
5. Allow the hub workflow to write contents, issue digests and dispatch continuation runs. Permit pushes by the workflow token to the hub's default branch.
6. On each fork, allow leased force-pushes to `integration`, deletions on `pr/*`, and creation of `integration/*` tags.

The App need not have access to the hub. The hub uses its own workflow token for the heartbeat and digest. Review inherited workflows before enabling Actions on a fork. An App or PAT push can trigger them.

If the App cannot read public upstream PRs or cannot get a token, the workflow can use the `INTEGRATE_TOKEN` secret. Use a classic PAT with an expiry and the `public_repo` and `workflow` scopes. The account needs write access to the enrolled forks. Use the App where it works, since a PAT can reach more repositories.
