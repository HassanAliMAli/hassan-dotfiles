#!/bin/sh
# Print the local LiteLLM master key.
# Claude Desktop calls this as its helper script; provider-switch writes the same
# path into Claude Code's apiKeyHelper. It is NOT the upstream provider key: see
# ~/.config/tokenharbor/key-helper.sh for that one.
set -eu

key_file="${LITELLM_KEY_FILE:-$HOME/.config/secrets/litellm.key}"
if [ ! -r "$key_file" ]; then
  printf 'LiteLLM key not found or unreadable: %s\n' "$key_file" >&2
  exit 1
fi

key="$(tr -d '\r\n' < "$key_file")"
if [ -z "$key" ]; then
  printf 'LiteLLM key file is empty: %s\n' "$key_file" >&2
  exit 1
fi

printf '%s\n' "$key"
