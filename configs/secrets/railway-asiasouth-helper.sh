#!/bin/sh
# Reads the Railway asiasouth gateway key from a chmod-600 file and prints it to stdout.
# Used by Claude Code's apiKeyHelper so the secret is never stored in settings.json.
KEY_FILE="${HOME}/.config/secrets/railway-asiasouth.key"
if [ ! -s "$KEY_FILE" ]; then
  exit 1
fi
exec tr -d '\r\n' < "$KEY_FILE"
