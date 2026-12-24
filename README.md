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

[Scan complete](https://github.com/recompithecus/integrate/actions/runs/51568363355) · 2026-12-24 10:54:38 UTC

- **[recompithecus/alveolus](https://github.com/recompithecus/alveolus)**<br><sub>Rebuilt 2026-12-19 UTC · Nothing left out</sub>
- **[recompithecus/anhelitus](https://github.com/recompithecus/anhelitus)**<br><sub>Rebuilt 2026-12-24 UTC · Nothing left out</sub>
- **[recompithecus/aprica](https://github.com/recompithecus/aprica)**<br><sub>Rebuilt 2026-12-22 UTC · Nothing left out</sub>
- **[recompithecus/arcanum](https://github.com/recompithecus/arcanum)**<br><sub>Rebuilt 2026-12-21 UTC · Nothing left out</sub>
- **[recompithecus/artifex](https://github.com/recompithecus/artifex)**<br><sub>Rebuilt 2026-12-23 UTC · Nothing left out</sub>
- **[recompithecus/avaritia](https://github.com/recompithecus/avaritia)**<br><sub>Rebuilt 2026-12-06 UTC · Nothing left out</sub>
- **[recompithecus/colla](https://github.com/recompithecus/colla)**<br><sub>Rebuilt 2026-12-10 UTC · Nothing left out</sub>
- **[recompithecus/denial](https://github.com/recompithecus/denial)**<br><sub>Rebuilt 2026-12-24 UTC · Nothing left out</sub>
- **[recompithecus/dragoman](https://github.com/recompithecus/dragoman)**<br><sub>Rebuilt 2026-12-05 UTC · Nothing left out</sub>
- **[recompithecus/ducat](https://github.com/recompithecus/ducat)**<br><sub>Rebuilt 2026-12-18 UTC · Nothing left out</sub>
- **[recompithecus/evigilo](https://github.com/recompithecus/evigilo)**<br><sub>Rebuilt 2026-12-24 UTC · Nothing left out</sub>
- **[recompithecus/exsul](https://github.com/recompithecus/exsul)**<br><sub>Rebuilt 2026-12-24 UTC · Nothing left out</sub>
- **[recompithecus/fenestra](https://github.com/recompithecus/fenestra)**<br><sub>Rebuilt 2026-12-24 UTC · 2 left out</sub>
- **[recompithecus/ferrumen](https://github.com/recompithecus/ferrumen)**<br><sub>Rebuilt 2026-12-14 UTC · Nothing left out</sub>
- **[recompithecus/filum](https://github.com/recompithecus/filum)**<br><sub>Rebuilt 2026-12-24 UTC · Nothing left out</sub>
- **[recompithecus/flavus](https://github.com/recompithecus/flavus)**<br><sub>Rebuilt 2026-12-24 UTC · Nothing left out</sub>
- **[recompithecus/globulus](https://github.com/recompithecus/globulus)**<br><sub>Rebuilt 2026-12-05 UTC · Nothing left out</sub>
- **[recompithecus/halitus](https://github.com/recompithecus/halitus)**<br><sub>Rebuilt 2026-12-24 UTC · Nothing left out</sub>
- **[recompithecus/isohypsa](https://github.com/recompithecus/isohypsa)**<br><sub>Rebuilt 2026-12-19 UTC · Nothing left out</sub>
- **[recompithecus/lampas](https://github.com/recompithecus/lampas)**<br><sub>Rebuilt 2026-12-17 UTC · Nothing left out</sub>
- **[recompithecus/limen](https://github.com/recompithecus/limen)**<br><sub>Rebuilt 2026-12-24 UTC · Nothing left out</sub>
- **[recompithecus/mirum](https://github.com/recompithecus/mirum)**<br><sub>Rebuilt 2026-12-24 UTC · Nothing left out</sub>
- **[recompithecus/nitoryu](https://github.com/recompithecus/nitoryu)**<br><sub>Rebuilt 2026-12-21 UTC · Nothing left out</sub>
- **[recompithecus/nutus](https://github.com/recompithecus/nutus)**<br><sub>Rebuilt 2026-12-23 UTC · Nothing left out</sub>
- **[recompithecus/octet](https://github.com/recompithecus/octet)**<br><sub>Rebuilt 2026-12-05 UTC · Nothing left out</sub>
- **[recompithecus/pavor](https://github.com/recompithecus/pavor)**<br><sub>Rebuilt 2026-12-24 UTC · 1 left out</sub>
- **[recompithecus/perpetuum](https://github.com/recompithecus/perpetuum)**<br><sub>Rebuilt 2026-12-23 UTC · Nothing left out</sub>
- **[recompithecus/phonewave](https://github.com/recompithecus/phonewave)**<br><sub>Rebuilt 2026-12-24 UTC · Nothing left out</sub>
- **[recompithecus/prudentia](https://github.com/recompithecus/prudentia)**<br><sub>Rebuilt 2026-12-05 UTC · Nothing left out</sub>
- **[recompithecus/reditus](https://github.com/recompithecus/reditus)**<br><sub>Rebuilt 2026-12-17 UTC · 2 left out</sub>
- **[recompithecus/speculum](https://github.com/recompithecus/speculum)**<br><sub>Rebuilt 2026-12-22 UTC · 2 left out</sub>
- **[recompithecus/strix](https://github.com/recompithecus/strix)**<br><sub>Rebuilt 2026-12-24 UTC · Nothing left out</sub>
- **[recompithecus/tabula](https://github.com/recompithecus/tabula)**<br><sub>Rebuilt 2026-12-09 UTC · Nothing left out</sub>
- **[recompithecus/tessera](https://github.com/recompithecus/tessera)**<br><sub>Rebuilt 2026-12-10 UTC · Nothing left out</sub>
- **[recompithecus/ultra](https://github.com/recompithecus/ultra)**<br><sub>Rebuilt 2026-12-05 UTC · Nothing left out</sub>
- **[recompithecus/umbra](https://github.com/recompithecus/umbra)**<br><sub>Rebuilt 2026-12-23 UTC · Nothing left out</sub>
- **[recompithecus/venatio](https://github.com/recompithecus/venatio)**<br><sub>Rebuilt 2026-12-24 UTC · Nothing left out</sub>
- **[recompithecus/versipellis](https://github.com/recompithecus/versipellis)**<br><sub>Rebuilt 2026-12-10 UTC · Nothing left out</sub>

<!-- AUTOGEN:STATUS END -->
