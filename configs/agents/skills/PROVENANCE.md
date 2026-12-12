# Vendored agent skills — provenance and licensing

These skills are third-party work, copied here verbatim so a fresh machine gets
the same set with no network access. Each one is the property of its upstream
author and is used under that project's license. This repository does not
relicense them.

| Skills | Upstream | License |
| --- | --- | --- |
| `agents-sdk`, `basin`, `cf-cli`, `cloudflare`, `cloudflare-app-bootstrap`, `cloudflare-email-service`, `cloudflare-one`, `cloudflare-one-migrations`, `durable-objects`, `frameworks-on-cloudflare`, `gateway-workers`, `k2`, `nextjs-on-cloudflare`, `sandbox-migrate-to-next`, `sandbox-next`, `sandbox-stable`, `turnstile-spin`, `web-perf`, `workers-best-practices`, `workers-development`, `workers-profiling`, `wrangler` | [cloudflare/skills](https://github.com/cloudflare/skills) | Apache-2.0 |
| `openui` | [thesysdev/skills](https://github.com/thesysdev/skills) | No license file upstream; installed via the skills CLI. Treated as proprietary reference material — do not redistribute this directory outside a personal setup without checking with the authors. |
| `banner-design`, `brand`, `design`, `design-system`, `slides`, `ui-styling` | [mrgoonie/claudekit-skills](https://github.com/mrgoonie/claudekit-skills) (`design`, `design-system`, `banner-design`, `ui-styling` declare MIT in their frontmatter; `brand` and `slides` carry `author: claudekit` with no license field) | MIT for the declared ones; confirm with upstream for `brand` and `slides` |
| `ui-ux-pro-max` | [nextlevelbuilder/ui-ux-pro-max-skill](https://github.com/nextlevelbuilder/ui-ux-pro-max-skill) | MIT |
| `awesome-design-md` | [wearescientist/awesome-design-md](https://github.com/wearescientist/awesome-design-md) | MIT |
| `reverse-engineer-anything` | [morluto/rea](https://github.com/morluto/rea) via the `rea-agents` npm package | MIT |

`ui-styling/canvas-fonts/` contains font files and `ui-ux-pro-max/data/` contains
Google Fonts metadata and Phosphor icon data. Those retain their own upstream
licenses; see `ui-ux-pro-max/data/google-font-licenses.json` and the font files'
embedded license metadata.

`.skill-lock.json` is the skills CLI's record of where each skill came from and
at which upstream commit or folder hash. It is the machine-readable companion to
this table; keep them consistent when adding a skill.

To update a skill, reinstall from upstream and re-vendor:

```bash
python3 scripts/sync-skills --from-home
python3 scripts/sync-skills --check
```
