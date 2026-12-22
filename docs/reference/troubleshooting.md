# If something is not working

> Moved from the README. The short version is in the
> [README](../../README.md#reference); this page is the full reference.
> The common symptoms and their fix.

| Symptom | What it means | What to do |
| --- | --- | --- |
| `bash bootstrap.sh` says it needs a terminal | It has no flags and reads the menu from the keyboard | Run it directly in a terminal window, not from a file manager or a script |
| apt rows fail in the summary | No `sudo` password was available | `sudo -v`, then `bash bootstrap.sh` → `3` |
| A dashboard does not answer | The unit stopped or the binary is missing | `systemctl --user status <unit>`; `scripts/install-seo-services --status`; `journalctl --user -u <unit> -n 50` |
| `203/EXEC` in `journalctl` | The unit cannot find its binary | `command -v cnry limelit openserp`; rerun `bash bootstrap.sh` → `3`, then `0` |
| `claude mcp list` shows a server as failed | Its key file is empty, or a daemon it talks to is down | Fill the key in `secrets/`, run `5`; for `openserp`/`limelit`/`canonry`, start their unit |
| `content-integrity` or `aegis-integrity` missing from Desktop | Desktop was not restarted after registration | Quit and reopen Claude Desktop; `scripts/install-desktop-mcp` writes `~/.config/Claude/claude_desktop_config.json` (backup beside it) |
| `content-integrity-mcp: no venv` | The Python runtime was never installed | `bash bootstrap.sh` → `3`, or `scripts/install-content-integrity-mcp` |
| `check_ai_text` reports the 100MilionSeek call failed | The LiteLLM proxy is down or its upstream key is empty | `systemctl --user status litellm-proxy.service`; `bash bootstrap.sh` → `7` |
| `scripts/install-content-integrity` says Docker is missing | No Docker; three of the four apps need it | It still clones and seeds them; after `bash bootstrap.sh` → `3`, run `--up <app>` |
| OpenSERP returns `403 blocked` / `429 captcha` | The search engine refused the scrape | Retry later or use another engine path; the daemon itself is fine |
| `scripts/install-seo-stack` prints “waiting for Docker” | Docker is not installed | `bash bootstrap.sh` → `3` (apt rows), then `0` |
| `--up` fails with a Docker socket permission error | Your user is not in the `docker` group yet | `sudo usermod -aG docker "$USER"`, log out and back in |
| A port is already in use | Another app took it | `ss -lntp \| grep <port>` to see who; change the port in `manifest/seo-stack.tsv` or the app's `.env` |
| Skills look outdated | The fetch follows upstream, but a repo may have failed | `bash bootstrap.sh` → `4`, then read the summary for the failing repo |
| `oracle` says the VM is unreachable | Not on the tailnet, or the VM is off | Check `tailscale status`; `oracle status` |
| Links point into a moved folder | The repo was moved after linking | Move it back, or rerun `bash bootstrap.sh` → `2` to relink |

A run that ends with failures still tells you exactly which rows failed. Nothing
is half-applied silently: a failed package is simply missing, a failed link is
listed, and the next run retries it.
