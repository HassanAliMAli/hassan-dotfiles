# API keys

Key values are not stored in this repository. Put each provider key in a
separate file under `~/.config/secrets`, with directory permissions 700 and
file permissions 600. The manifest lists expected file names. Never commit
or paste key values into project files, logs, or chat.

For a new file, create it only if it does not exist, then edit it privately:

```sh
mkdir -p ~/.config/secrets
chmod 700 ~/.config/secrets
umask 077
touch ~/.config/secrets/openrouter.key
chmod 600 ~/.config/secrets/openrouter.key
${EDITOR:-nano} ~/.config/secrets/openrouter.key
```

Replace `openrouter` with the desired provider name. Avoid commands that
truncate an existing key. `bootstrap.sh` checks presence but never creates or
prints key contents. Provider account eligibility, billing and model access
are controlled by the provider and cannot be established by a local check.
