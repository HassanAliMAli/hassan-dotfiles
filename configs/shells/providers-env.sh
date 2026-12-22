# shellcheck shell=sh
# Generated provider keys for POSIX shells (bash, zsh, sh).
#
# `python3 scripts/providers sync` writes ~/.config/hdf/providers.map with one
# `ENV_KEY<TAB>absolute-key-path` line per provider. This file only reads that
# map and exports the values; it never writes or prints a key.
#
# Safe to source: missing map or key files are ignored, and an environment
# variable that is already set is never overwritten.

if [ -r "${HOME:-}/.config/hdf/providers.map" ]; then
  while IFS="$(printf '\t')" read -r env_key key_file _rest || [ -n "$env_key" ]; do
    case "$env_key" in
      '' | '#'*) continue ;;
    esac

    # ENV_KEY must be uppercase; anything else in the map is ignored.
    case "$env_key" in
      *[!A-Z0-9_]* | [0-9_]*) continue ;;
    esac

    case "$key_file" in
      /*) ;;
      *) continue ;;
    esac

    [ -r "$key_file" ] || continue

    eval "hdf_current=\${$env_key:-}"
    if [ -n "$hdf_current" ]; then
      unset hdf_current
      continue
    fi
    unset hdf_current

    hdf_value="$(tr -d '\r\n' < "$key_file")" || {
      unset hdf_value
      continue
    }
    if [ -n "$hdf_value" ]; then
      export "$env_key=$hdf_value"
    fi
    unset hdf_value
  done <"${HOME:-}/.config/hdf/providers.map"
fi

unset env_key key_file _rest hdf_current hdf_value 2>/dev/null || true
