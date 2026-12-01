<p align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset=".github/assets/integration-hero-dark.svg">
    <img alt="One box per fork on a shelf." src=".github/assets/integration-hero-light.svg">
  </picture><br><sub>Green: reported · Gold: waiting · Notch: needs attention</sub>
</p>

<h1 align="center">Fork integration</h1>

<p align="center">Keep a fork current while its changes wait upstream.</p>

<p align="center"><a href="../../actions/workflows/integrate.yml"><img alt="Fork integration workflow" src="https://img.shields.io/badge/rebuild-nightly-555?style=flat-square&amp;color=555"></a></p>

<p align="center"><a href="#-fork-status">Fork status</a> · <a href="USING.md">Add a fork</a> · <a href="MAINTAINING.md">Maintaining</a></p>

---

## What it does

Each night, the workflow rebuilds `integration` from the upstream default branch or a base branch declared by the fork. It adds open pull requests and fork-only changes. If a branch conflicts, the rebuild leaves it out and tries the next one.

## How a fork joins

Add the `fork-integration` topic to a public fork under an owner that the workflow scans. See [how to add a fork](USING.md) for access and first-run steps.

## Branch convention

- `pr/<topic>` is a change sent upstream.
- `local/<topic>` is a change kept in the fork.
- `integration` is the generated branch. Do not commit to it.
- `meta/rerere` stores Git's saved conflict resolutions.

## <picture><source media="(prefers-color-scheme: dark)" srcset=".github/icons/lucide/layers-dark.svg"><img src=".github/icons/lucide/layers-light.svg" width="20" align="absmiddle" alt="Layers"></picture> Fork status

<!-- AUTOGEN:STATUS START (scripts/update-readme writes this block) -->

No workflow run recorded yet.

- **[recompithecus/MegaMan8Recomp](https://github.com/recompithecus/MegaMan8Recomp)**<br><sub>Waiting for the first workflow report</sub>

<!-- AUTOGEN:STATUS END -->
