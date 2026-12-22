# Security policy

## Supported versions

This project tracks `main`. A fix lands on `main` and in the next tag; there are
no maintained release branches.

## Reporting a vulnerability

**Please do not open a public issue for a security problem.**

Use GitHub's private reporting instead: on the repository, open **Security** →
**Report a vulnerability** (GitHub private vulnerability reporting). That opens a
private advisory only you and the maintainer can see.

Helpful in the report:

- what the problem is and which file or step it is in;
- how to reproduce it, ideally with the menu choice or command;
- what an attacker gains (a key read, a file overwritten, a command run as
  root);
- whether it needs a hostile manifest, a hostile repository, or only a local
  user.

You will get an acknowledgement, and a fix or a clear decision, as soon as I can
manage. Credit in the release notes if you want it.

## What this project already does, and what it does not

Security here means **not surprising the person running it**:

| Property | How it is enforced |
| --- | --- |
| Every change is previewable | `p` in the menu, or **Preview (dry run)** in the window, prints each package, link and backup and writes nothing |
| Existing files are backed up | a timestamped `.bak.<time>` beside the original; `--no-backup` is explicit |
| Keys are never committed | `secrets/` is gitignored; only `README.md` and `*.example` templates are tracked |
| Keys are never printed | scripts read key files, they do not echo values; `secrets_ensure` creates empty `600` placeholders |
| Services stay local | every daemon binds `127.0.0.1`, not `0.0.0.0` |
| Uninstall is bounded | it never removes keys, backups, Docker data or the checkout |
| Root is scoped | the sudoers drop-in allows only the commands this repo's manifest runs, not blanket passwordless `sudo` |

**What it does not do.** This is a dotfiles project, not a hardened distribution:

- It links configuration files **into** your home directory. Editing a link edits
  this repository. That is by design and it is why the preview exists.
- Third-party skills, MCP servers and Docker images are fetched from upstream at
  install time. They are not audited here. Review a skill before you rely on it.
- The bootstrap runs `apt`, `npm`, `pipx` and GitHub release binaries. Those
  installers have their own trust chain.
- `--no-backup` deletes. Do not combine it with an unfamiliar manifest.

If a report is about a third-party tool rather than this repo's own scripts,
report it upstream as well.
