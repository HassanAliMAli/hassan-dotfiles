# API keys

> Moved from the README. The short version is in the
> [README](../../README.md#safety); this page is the full reference.
> Where keys live, how placeholders work, and what is never committed.

Every key lives inside this repository, in `secrets/`, and is never committed:
`.gitignore` keeps only the README and one `<name>.key.example` per provider. The
familiar path `~/.config/secrets/<name>.key` keeps working through a relative
symlink that `bootstrap.sh` maintains, so scripts, manifests and agent configs
need no change.

```bash
bash bootstrap.sh                        # creates empty placeholders in secrets/, links everything
${EDITOR:-nano} secrets/milionseek.key   # paste the key: one line, no quotes
bash bootstrap.sh                        # re-run: picks up the new key, starts the proxy if ready
```

`bootstrap.sh` creates any missing `<name>.key` as an empty 600 placeholder (plus
its `~/.config/secrets` symlink), so a fresh clone runs cleanly before any key
exists — an empty file just means "not configured yet". See
[secrets/README.md](../../secrets/README.md) for the step-by-step guide and the
table of which key each provider and MCP server reads. `litellm.key` is generated
locally by the LiteLLM installer; do not create it by hand. A missing key is a
warning, never a failed bootstrap: only the features that need it are skipped
(optional MCP servers, provider switching, and starting the LiteLLM proxy).
Provider pricing, model availability and account eligibility can change.
Openference may require an eligible plan or credit balance even for a model
labelled free.
