# secrets/ — every API key lives here

All provider keys for this machine live in **this folder**, inside the repo.
Nothing is committed: `.gitignore` ignores `secrets/*` and keeps only this README
and the `*.example` templates.

The path every script already uses, `~/.config/secrets/<name>.key`, keeps working
because `bootstrap.sh` creates one relative symlink per file:

```text
~/.config/secrets/openrouter.key  ->  <repo>/secrets/openrouter.key
```

So there is only ever one copy of a key, and it is the one in this repo. Move the
repo folder and the links are repointed on the next `bootstrap.sh` run.

## Step by step (first time on a machine)

1. **Clone the repo and enter it.**

   ```bash
   git clone https://github.com/HassanAliMAli/hassan-dotfiles.git
   cd hassan-dotfiles
   ```

2. **Run the bootstrap once.** This is the only command needed, and it works
   even before any key exists:

   ```bash
   bash bootstrap.sh
   ```

   It fetches the latest `main`, moves any key that still only exists in
   `~/.config/secrets` into this folder, creates an **empty placeholder**
   (`<name>.key`, mode 600) for every key that is still missing, creates the
   `~/.config/secrets/<name>.key` symlinks, fetches skills, links configs,
   writes the provider map and starts the LiteLLM proxy when its keys are
   filled. It never prints or copies a key value.

3. **Fill the keys you use.** Open the placeholder file and paste the key:

   ```bash
   ${EDITOR:-nano} secrets/openrouter.key
   ```

   The file must contain the key only — one line, no quotes, no `KEY=` prefix.
   Repeat for each provider you actually use. You do **not** need all of them;
   an empty file simply means "not configured yet" and only the features that
   need that key are skipped. `secrets/<name>.key.example` shows the format.

4. **Re-run the bootstrap** so the new keys are picked up (LiteLLM starts once
   `tokenharbor.key` and `milionseek.key` are non-empty), then check:

   ```bash
   bash bootstrap.sh
   bash bin/hdf        # menu → "Show key-file presence"
   # or: python3 scripts/providers test openrouter
   ```

   A missing key is a warning, not an error: the agents and MCP servers that do
   not need it still work.

## Which key goes where

| File | Used by |
| --- | --- |
| `tokenharbor.key` | Token Harbor provider; LiteLLM `claude-sonnet-5` alias (Claude Desktop) |
| `milionseek.key` | 100MilionSeek provider; LiteLLM `claude-100milionseek` alias (Claude Code) |
| `litellm.key` | The local LiteLLM proxy password — **generated**, do not create it by hand |
| `openrouter.key`, `openference.key`, `tokenrouter.key`, `orcarouter.key`, `codecraf.key` | The matching `<provider>-<agent>` commands |
| `brave.key` | The `brave-search` MCP server |
| `railway-asiasouth.key`, `sandbase.key` | Their own gateways/tools |
| `figma.key`, `firecrawl.key`, `notion.key`, `perplexity.key` | Optional MCP servers, registered only once the file is non-empty |

`litellm.key` is written by `scripts/install-litellm-proxy` with
`openssl rand -hex 32` on first run. Leave it alone; it is not a provider key.

## Rules

- Never commit a `.key` file, paste a key into chat, or put one in a command that
  ends up in shell history.
- Keep the folder and files private: `chmod 700 secrets` and `chmod 600
  secrets/*.key`. The bootstrap enforces this on every run.
- A key you no longer use can simply be deleted from this folder; the symlink is
  removed on the next run.
- Provider pricing, model availability and account eligibility are controlled by
  the provider. A local presence check proves the file exists, nothing more.
