# Token Harbor — side-by-side profile. Does not change existing defaults.
# Key file: ~/.config/secrets/tokenharbor.key (chmod 600).
if [ -z "${TOKENHARBOR_API_KEY:-}" ] && [ -r "$HOME/.config/secrets/tokenharbor.key" ]; then
  TOKENHARBOR_API_KEY="$(tr -d '\r\n' < "$HOME/.config/secrets/tokenharbor.key")"
  export TOKENHARBOR_API_KEY
fi

: "${TOKENHARBOR_MODEL:=deepseek-v4.1-flash:free}"
export TOKENHARBOR_MODEL
