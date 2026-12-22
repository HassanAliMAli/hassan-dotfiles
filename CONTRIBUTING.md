# Contributing

Thanks for reading. This is a personal Ubuntu setup shared in the open, but
patches are welcome — especially ones that make it safer to run on a machine
that is not mine.

## Before you change anything

- Read [`README.md`](README.md) for what the project does, and
  [`docs/reference/repository.md`](docs/reference/repository.md) for the layout.
- The rule the whole repo follows: **declared in a manifest, previewed before
  applied.** Anything that writes outside the checkout belongs in `manifest/`
  and must print in the dry run.
- Run the checks below before opening a pull request. They are the same ones CI
  runs.

## Local checks

```bash
scripts/readme-check                  # README numbers vs manifest row counts
python3 .github/scripts/check-links.py     # relative links and anchors
python3 .github/scripts/check-manifests.py # every manifest row is tab-separated
python3 .github/scripts/check-python.py    # python entry points compile
bash -n bootstrap.sh                       # shell syntax
HDF_DRY_RUN=1 HDF_STEPS=all HDF_NO_PULL=1 HDF_UPDATE=0 bash bootstrap.sh
```

The last one is the important one: the preview must print every change and
write nothing. `git status` has to be clean afterwards.

## What a good change looks like

| Change | Where it goes |
| --- | --- |
| A new tool | `manifest/packages.tsv`, with a check command and an install command |
| A config file to link | `manifest/links.tsv`, then run the links step |
| A new agent skill source | `manifest/skills.tsv` |
| A new MCP server | `manifest/claude-mcp.tsv` or `manifest/mcp-optional.tsv` |
| A new key | `manifest/secrets.tsv` **path only**, never a value |
| A service | `configs/<name>/` plus a unit under `configs/**/systemd/` |
| Documentation | `README.md` for the short version, `docs/reference/` for the long one |

Rules that are not negotiable:

- **No secrets in a commit.** Keys live in `secrets/` (gitignored) or
  `~/.config/secrets`, as empty `600` placeholders. Manifests list paths only.
- **No destructive default.** Uninstall must never remove keys, backups, Docker
  data or the checkout. If a change needs a delete, make it explicit and
  previewable.
- **No numbers you did not count.** If you change a manifest, run
  `scripts/readme-check` and update the README block with the real count.
- **Back up before replacing.** The link step already does this; do not bypass
  it.
- **Keep the preview honest.** If a new step cannot be previewed, it does not
  belong in a step that says it can.

## Commit messages

`type(scope): summary` — for example `fix(installer): keep the status column
visible`. Types in use: `feat`, `fix`, `docs`, `refactor`, `chore`. The body says
what was wrong and what changed; the diff says how.

## Reporting a bug

Open an issue with the template in `.github/ISSUE_TEMPLATE/`. Include:

- Ubuntu version (`lsb_release -ds`) and shell;
- the exact menu choice or command;
- the log from `~/.local/state/hdf/logs/` if a step failed;
- the output of `hdf-installer --check` when the problem is a row state.

**Do not paste key values.** Redact anything from `secrets/` before posting.

## Security

Please do not open a public issue for a vulnerability. See
[`SECURITY.md`](SECURITY.md).
