#!/usr/bin/env bash
# bootstrap.sh — entrypoint for hassan-dot-files.
#
# Derives the repo root from its own location, parses the full flag set, sources
# the libraries under lib/, and runs the bootstrap steps. Steps are stubs until
# later tasks implement them.
set -euo pipefail

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# --- Defaults -----------------------------------------------------------------
DRY_RUN=0        # 1 => print actions, change nothing
ASSUME_YES=0     # 1 => skip interactive confirmations
NO_BACKUP=0      # 1 => remove existing files instead of backing them up
UPDATE=1         # 1 => update outdated tools (default), 0 => install missing only
ONLY=''          # comma-separated package allow-list
SKIP=''          # comma-separated package deny-list
RUN_PACKAGES=0   # subset: run only the packages step
RUN_LINKS=0      # subset: run only the links step
RUN_PROVIDERS=0  # subset: run only the providers step
RUN_ALL=1        # default: everything except providers

# --- Libraries ----------------------------------------------------------------
for _lib in "$REPO_ROOT"/lib/*.sh; do
  # shellcheck source=/dev/null
  . "$_lib"
done
unset _lib

# --- Usage --------------------------------------------------------------------
usage() {
  cat <<'EOF'
hassan-dot-files — declarative machine configuration bootstrap

Usage: bootstrap.sh [OPTIONS]

With no options, runs every step except providers.

Options:
  --dry-run        Print actions without changing anything
  --yes            Assume yes; skip interactive confirmations
  --no-backup      Do not back up existing files; remove them instead
  --update         Update outdated tools (default)
  --no-update      Do not update; install only tools that are missing
  --only LIST      Only process these packages (comma-separated)
  --skip LIST      Skip these packages (comma-separated)
  --packages       Run only the packages step
  --links          Run only the links step
  --providers      Run only the providers step
  --all            Run everything except providers (default)
  -h, --help       Show this help and exit
EOF
}

# --- Argument parsing ---------------------------------------------------------
while [ "$#" -gt 0 ]; do
  case "$1" in
    --dry-run)    DRY_RUN=1 ;;
    --yes)        ASSUME_YES=1 ;;
    --no-backup)  NO_BACKUP=1 ;;
    --update)     UPDATE=1 ;;
    --no-update)  UPDATE=0 ;;
    --only)
      [ "$#" -ge 2 ] || { usage >&2; exit 2; }
      ONLY="$2"; shift ;;
    --only=*)     ONLY="${1#--only=}" ;;
    --skip)
      [ "$#" -ge 2 ] || { usage >&2; exit 2; }
      SKIP="$2"; shift ;;
    --skip=*)     SKIP="${1#--skip=}" ;;
    --packages)   RUN_PACKAGES=1; RUN_ALL=0 ;;
    --links)      RUN_LINKS=1; RUN_ALL=0 ;;
    --providers)  RUN_PROVIDERS=1; RUN_ALL=0 ;;
    --all)        RUN_ALL=1 ;;
    -h|--help)    usage; exit 0 ;;
    *)
      log_err "unknown flag: $1"
      usage >&2
      exit 2 ;;
  esac
  shift
done

# --- Steps (stubs; implemented in later tasks) --------------------------------
step_os() {
  log_info "step_os: not implemented yet"
}

step_packages() {
  local manifest="$REPO_ROOT/manifest/packages.tsv"
  # The manifest lands in a later task; keep the intermediate state runnable.
  if [ ! -f "$manifest" ]; then
    log_warn "no packages manifest at $manifest; skipping packages"
    return 0
  fi
  # A failed package must not abort the whole bootstrap; report it and let the
  # summary surface the failure. The engine sets PKG_INSTALLED/PKG_UPDATED/
  # PKG_SKIPPED/PKG_FAILED.
  if ! pkg_apply_manifest "$manifest"; then
    log_warn "some packages failed; see messages above"
  fi
}

step_secrets() {
  log_info "step_secrets: not implemented yet"
}

step_shims() {
  log_info "step_shims: not implemented yet"
}

step_links() {
  local manifest="$REPO_ROOT/manifest/links.tsv"
  # The manifest lands in a later task; keep the intermediate state runnable.
  if [ ! -f "$manifest" ]; then
    log_warn "no links manifest at $manifest; skipping links"
    return 0
  fi
  # A failed link must not abort the whole bootstrap; report it and let the
  # summary surface the failure. The engine sets LINK_OK/LINK_FAILED.
  if ! link_apply_manifest "$manifest"; then
    log_warn "some links failed; see messages above"
  fi
}

step_providers() {
  log_info "step_providers: not implemented yet"
}

step_summary() {
  log_info "step_summary: not implemented yet"
}

# --- Main ---------------------------------------------------------------------
main() {
  if [ "$RUN_ALL" = 1 ]; then
    step_os
  fi
  if [ "$RUN_ALL" = 1 ] || [ "$RUN_PACKAGES" = 1 ]; then
    step_packages
  fi
  if [ "$RUN_ALL" = 1 ]; then
    step_secrets
    step_shims
  fi
  if [ "$RUN_ALL" = 1 ] || [ "$RUN_LINKS" = 1 ]; then
    step_links
  fi
  if [ "$RUN_PROVIDERS" = 1 ]; then
    step_providers
  fi
  step_summary
}

main "$@"
