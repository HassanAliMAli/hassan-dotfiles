#!/bin/sh
# Print the Token Harbor API key from the protected key file.
# Used by Claude Code (apiKeyHelper) and the th-* wrapper scripts.
set -eu

key_file="${TOKENHARBOR_KEY_FILE:-$HOME/.config/secrets/tokenharbor.key}"
if [ ! -r "$key_file" ]; then
  printf 'Token Harbor key not found or unreadable: %s\n' "$key_file" >&2
  exit 1
fi

key="$(tr -d '\r\n' < "$key_file")"
if [ -z "$key" ]; then
  printf 'Token Harbor key file is empty: %s\n' "$key_file" >&2
  exit 1
fi

printf '%s\n' "$key"
