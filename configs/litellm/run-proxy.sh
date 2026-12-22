#!/usr/bin/env bash
# Launch the loopback LiteLLM proxy.
#
# systemd cannot pass a bare key file: Environment= cannot read a file and
# EnvironmentFile= needs KEY=VALUE. This launcher is the smallest thing that
# works, and it keeps --host 127.0.0.1 inside the command so a 0.0.0.0 bind
# (LiteLLM's default) cannot happen by forgetting a flag.
set -euo pipefail

secrets="${LITELLM_SECRETS_DIR:-$HOME/.config/secrets}"

read_key() {
  local name="$1" file value
  file="$secrets/$name"
  if [[ ! -r "$file" ]]; then
    printf 'litellm: missing key file: %s\n' "$file" >&2
    exit 1
  fi
  value="$(tr -d '\r\n' < "$file")"
  if [[ -z "$value" ]]; then
    printf 'litellm: empty key file: %s\n' "$file" >&2
    exit 1
  fi
  printf '%s' "$value"
}

# Optional upstream keys. A machine that only has the 100MilionSeek key (a
# small VM, for example) can still serve claude-100milionseek and the
# OpenAI-compatible alias; only the models that need the missing key fail.
# LiteLLM resolves every os.environ/ reference in the config at startup, so
# the variable must be non-empty even when the key is absent. The placeholder
# is never sent upstream because no model here points at it without the key.
read_optional_key() {
  local name="$1" file value
  file="$secrets/$name"
  if [[ ! -r "$file" ]]; then
    return 0
  fi
  value="$(tr -d '\r\n' < "$file")"
  printf '%s' "$value"
}

LITELLM_MASTER_KEY="$(read_key litellm.key)"
TOKENHARBOR_KEY="$(read_optional_key tokenharbor.key)"
if [[ -z "$TOKENHARBOR_KEY" ]]; then
  printf 'litellm: tokenharbor.key is empty; claude-sonnet-5 will fail, claude-100milionseek still works\n' >&2
  TOKENHARBOR_KEY="unused-no-tokenharbor-key"
fi
MILIONSEEK_KEY="$(read_key milionseek.key)"
# LiteLLM runs web searches itself (websearch_interception) because the
# 100MilionSeek upstream has no server-side search tool. Without the key only
# web search is unavailable.
BRAVE_SEARCH_KEY="$(read_optional_key brave.key)"
if [[ -z "$BRAVE_SEARCH_KEY" ]]; then
  printf 'litellm: brave.key is empty; web search interception is unavailable\n' >&2
  BRAVE_SEARCH_KEY="unused-no-brave-key"
fi
export LITELLM_MASTER_KEY TOKENHARBOR_KEY MILIONSEEK_KEY BRAVE_SEARCH_KEY

# Without this LiteLLM fetches the model cost map from raw.githubusercontent.com
# on every start: ~22 s when the network is up, and a timeout when it is not.
# Measured on this machine: 13 s with the flag, 22 s without.
export LITELLM_LOCAL_MODEL_COST_MAP=True

litellm_bin="${LITELLM_BIN:-$HOME/.local/bin/litellm}"
if [[ ! -x "$litellm_bin" ]]; then
  printf 'litellm: not installed at %s\n' "$litellm_bin" >&2
  exit 1
fi

exec "$litellm_bin" \
  --config "${LITELLM_CONFIG:-$HOME/.config/litellm/config.yaml}" \
  --host 127.0.0.1 \
  --port "${LITELLM_PORT:-8787}"
