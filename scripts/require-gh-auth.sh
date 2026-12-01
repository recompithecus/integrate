# shellcheck shell=bash
require_gh_auth() {
  if [[ -z ${GH_TOKEN:-} && -z ${GITHUB_TOKEN:-} ]] && ! gh auth status --hostname github.com >/dev/null 2>&1; then
    printf '%s\n' \
      'GH_TOKEN and GITHUB_TOKEN are unset or empty, and gh auth status --hostname github.com failed.' \
      "From an authenticated gh, run: export GH_TOKEN=\$(gh auth token)" >&2
    return 1
  fi
}
