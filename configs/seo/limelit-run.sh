#!/usr/bin/env bash
# Run limelit with its provider calls pointed at the local LiteLLM proxy.
#
# Limelit hardcodes https://api.anthropic.com and https://api.openai.com and
# offers no base-URL setting, but its Go HTTP client honours HTTPS_PROXY. This
# wrapper sets that proxy (limelit-llm-proxy.service, a mitmproxy addon that
# forwards to LiteLLM on 127.0.0.1:8787) and the CA it needs to trust.
#
# Every entry point goes through here, not just `serve`: `limelit mcp` runs
# evaluations in-process too, so an MCP-triggered run would otherwise call
# api.anthropic.com directly and be rejected.
#
# The CA file is a bundle, not just the mitmproxy CA: Go replaces its system
# roots entirely when SSL_CERT_FILE is set, so the bundle is the system roots
# plus the mitmproxy CA. Without that, any other TLS call limelit makes would
# fail to verify.
#
# Usage: limelit-run.sh <limelit args...>          (serve, mcp, run, export, ...)
set -euo pipefail

STACK_DIR="${SEO_STACK_DIR:-$HOME/.local/share/hdf/seo-stack}"
PROXY_PORT="${LIMELIT_ROUTE_PORT:-8899}"
CA_BUNDLE="$STACK_DIR/limelit/ca-bundle.pem"
MITM_CA="$HOME/.mitmproxy/mitmproxy-ca-cert.pem"
SYSTEM_CA="${SSL_CERT_FILE_SYSTEM:-/etc/ssl/certs/ca-certificates.crt}"

limelit_bin="${LIMELIT_BIN:-$HOME/.local/bin/limelit}"
if [[ ! -x "$limelit_bin" ]]; then
  printf 'limelit-run: limelit not installed at %s\n' "$limelit_bin" >&2
  exit 1
fi

# Build the bundle on every start: the mitmproxy CA is regenerated whenever
# ~/.mitmproxy is removed, and a stale bundle would fail every TLS handshake
# with a confusing certificate error.
build_bundle() {
  [[ -r "$MITM_CA" ]] || return 1
  mkdir -p "$(dirname "$CA_BUNDLE")"
  {
    [[ -r "$SYSTEM_CA" ]] && cat "$SYSTEM_CA"
    cat "$MITM_CA"
  } > "$CA_BUNDLE.tmp"
  mv -f "$CA_BUNDLE.tmp" "$CA_BUNDLE"
}

if ! build_bundle; then
  printf 'limelit-run: no mitmproxy CA at %s\n' "$MITM_CA" >&2
  printf 'limelit-run: start it once: systemctl --user start limelit-llm-proxy.service\n' >&2
  exit 1
fi

export HTTPS_PROXY="http://127.0.0.1:$PROXY_PORT"
export HTTP_PROXY="$HTTPS_PROXY"
export NO_PROXY="127.0.0.1,localhost,::1"
export SSL_CERT_FILE="$CA_BUNDLE"

exec "$limelit_bin" "$@"
