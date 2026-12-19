# Vendored agent skills — provenance and licensing

These skills are third-party work, copied here verbatim so a fresh machine gets
the same set with no network access. Each one belongs to its upstream author and
is used under that project's license.

The repository's [LICENSE](../../../LICENSE) is plain MIT and covers the bootstrap
scripts, manifests and configuration. It does **not** extend to anything under
this directory: those skills are governed by their own upstream licenses, itemised
below. This paragraph is the scope note; it is kept out of the LICENSE file itself
so GitHub can still detect the license as MIT.

## Skills by upstream

All upstreams were checked against the GitHub API on 18 Dec 2026. Two have no
license file, and they are called out below.

| Skills | Upstream | License |
| --- | --- | --- |
| `agents-sdk`, `basin`, `cf-cli`, `cloudflare`, `cloudflare-app-bootstrap`, `cloudflare-email-service`, `cloudflare-one`, `cloudflare-one-migrations`, `durable-objects`, `frameworks-on-cloudflare`, `gateway-workers`, `k2`, `nextjs-on-cloudflare`, `sandbox-migrate-to-next`, `sandbox-next`, `sandbox-stable`, `turnstile-spin`, `web-perf`, `workers-best-practices`, `workers-development`, `workers-profiling`, `wrangler` (22) | [cloudflare/skills](https://github.com/cloudflare/skills) | Apache-2.0 |
| `banner-design`, `brand`, `design`, `design-system`, `slides`, `ui-styling`, `ui-ux-pro-max` (7) | [nextlevelbuilder/ui-ux-pro-max-skill](https://github.com/nextlevelbuilder/ui-ux-pro-max-skill) | MIT (repository `LICENSE`) |
| `awesome-design-md` | [wearescientist/awesome-design-md](https://github.com/wearescientist/awesome-design-md) | MIT (repository `LICENSE`) |
| `reverse-engineer-anything` | [morluto/rea](https://github.com/morluto/rea), installed via the `rea-agents` npm package | MIT (repository `LICENSE`) |
| `openui` | [thesysdev/skills](https://github.com/thesysdev/skills) | **No license file upstream** — see below |
| `animate`, `animate-expo`, `animation-performance`, `animation-vocabulary`, `apple-design`, `ask-emil`, `ask-sonner`, `break-ui`, `choreograph`, `emil-design-eng`, `find-animation-opportunities`, `fix-layout-shift`, `gestures`, `improve-animations`, `interrupt-ui`, `learn-taste`, `mobile-native`, `pick-ui-library`, `prototype`, `remove-animations`, `review-animations`, `ui-research`, `write-swift` (23) | [emilkowalski/skills](https://github.com/emilkowalski/skills) | MIT |
| `ab-testing`, `ad-creative`, `ads`, `ai-seo`, `analytics`, `aso`, `attribution`, `churn-prevention`, `cold-email`, `co-marketing`, `community-marketing`, `competitor-profiling`, `competitors`, `content-strategy`, `conversion-tracking`, `copy-editing`, `copywriting`, `cro`, `customer-research`, `directory-submissions`, `emails`, `events`, `free-tools`, `image`, `influencer-marketing`, `launch`, `lead-magnets`, `link-building`, `marketing-council`, `marketing-ideas`, `marketing-loops`, `marketing-plan`, `marketing-psychology`, `offers`, `onboarding`, `paywalls`, `popups`, `pricing`, `product-marketing`, `programmatic-seo`, `prospecting`, `public-relations`, `referrals`, `reverse-engineer-marketing`, `revops`, `sales-enablement`, `schema`, `seo-audit`, `signup`, `site-architecture`, `sms`, `social`, `video` (53) | [coreyhaines31/marketingskills](https://github.com/coreyhaines31/marketingskills) | MIT |
| `seed-closer`, `seed-coach`, `seed-dataroom`, `seed-deck`, `seed-investors`, `seed-market`, `seed-model`, `seed-plan`, `seed-scout`, `seed-terms`, `seed-updates` (11) | [Jakeschincariol/seed-skill](https://github.com/Jakeschincariol/seed-skill) | MIT |
| `ponytail`, `ponytail-audit`, `ponytail-debt`, `ponytail-gain`, `ponytail-help`, `ponytail-review`, `ponytail-task-to-pr` (7) | [DietrichGebert/ponytail](https://github.com/DietrichGebert/ponytail) | MIT |
| `humanizer` | [blader/humanizer](https://github.com/blader/humanizer) | MIT |
| `last30days` | [mvanhorn/last30days-skill](https://github.com/mvanhorn/last30days-skill) | MIT |
| `diagram-design` | [cathrynlavery/diagram-design](https://github.com/cathrynlavery/diagram-design) | MIT |
| `hallmark` | [Nutlope/hallmark](https://github.com/Nutlope/hallmark) | MIT |
| `impeccable` | [pbakaus/impeccable](https://github.com/pbakaus/impeccable) | Apache-2.0 |
| `scrapling` | [D4Vinci/Scrapling](https://github.com/D4Vinci/Scrapling) | BSD-3-Clause |
| `graphify` | [Graphify-Labs/graphify](https://github.com/Graphify-Labs/graphify) | Apache-2.0 |
| `taste-skill` | [senlindesign/taste-skill](https://github.com/senlindesign/taste-skill) | **No license file upstream** — see below |

Earlier revisions of this table listed `ui-ux-pro-max` separately and grouped the
other six under `mrgoonie/claudekit-skills`. That was wrong: `SKILL.md` hashes for
all seven match `nextlevelbuilder/ui-ux-pro-max-skill` exactly, and the
`claudekit` string in their frontmatter is the author name inside that repo.
`.skill-lock.json` is authoritative here; this table now matches it.

## The `openui` skill

`thesysdev/skills` publishes `skills/openui/` with no LICENSE file and no license
field in its frontmatter. The MIT-licensed [thesysdev/openui](https://github.com/thesysdev/openui)
is a different repository and does not contain this skill, so it does not grant
rights over it.

It is vendored here because it is part of this machine's working setup and was
installed through the public skills registry (`npx skills add thesysdev/skills`).
No license is asserted over it by this repository. If you intend to rely on this
repo as more than a personal configuration backup, confirm the terms with the
upstream authors first, or remove `configs/agents/skills/openui/` and install it
locally instead:

```bash
npx skills add thesysdev/skills --skill openui
```

## The `taste-skill` skill

`senlindesign/taste-skill` has no LICENSE file at the repository root (checked
via the GitHub API on 18 Dec 2026), so no license is asserted over the vendored
copy. Its `docs/` folder — large screenshots and demo images — is not vendored;
only `SKILL.md`, `README.md`, `references/` and `evals/` are copied.

## Other third-party material

`ui-styling/canvas-fonts/` contains font files, and `ui-ux-pro-max/data/` contains
Google Fonts metadata and Phosphor icon data. These retain their own upstream
licenses; see `ui-ux-pro-max/data/google-font-licenses.json` and the license
metadata embedded in the font files. `ui-styling/LICENSE.txt` is the Apache-2.0
text shipped with that skill's assets.

`.skill-lock.json` records where each skill came from and the upstream commit or
folder hash. It is the machine-readable companion to this table; keep them
consistent when adding a skill.

## Updating a skill

Two sources feed this directory:

- **`manifest/skills.tsv`** lists the 12 upstream repositories that
  `scripts/vendor-skills` clones and copies. This is the reproducible path.
- **The skills CLI** (`npx skills add ...`) installs into `~/.agents/skills`;
  `scripts/sync-skills --from-home` vendors those (the Cloudflare, design,
  OpenUI and REA set). `.skill-lock.json` records both kinds.

```bash
python3 scripts/vendor-skills             # refresh from manifest/skills.tsv
python3 scripts/vendor-skills --check     # report missing manifest skills
python3 scripts/sync-skills --from-home   # vendor new/changed skills-CLI installs
python3 scripts/sync-skills --check       # report drift, exit 1 on any
bash bootstrap.sh --links                 # link both ~/.agents and ~/.claude
```
