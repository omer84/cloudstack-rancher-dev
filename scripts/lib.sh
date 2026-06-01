#!/usr/bin/env bash
# Shared helpers used by every script in this repo.
# Source this from each script: `source "$(dirname "$0")/lib.sh"`

set -euo pipefail

# ---- colors / logging --------------------------------------------------------
if [[ -t 1 ]]; then
  C_RESET="\033[0m"; C_DIM="\033[2m"; C_BOLD="\033[1m"
  C_RED="\033[31m"; C_GREEN="\033[32m"; C_YELLOW="\033[33m"; C_BLUE="\033[34m"
else
  C_RESET=""; C_DIM=""; C_BOLD=""; C_RED=""; C_GREEN=""; C_YELLOW=""; C_BLUE=""
fi

log()  { printf "%b[%s]%b %s\n" "$C_DIM" "$(date +%H:%M:%S)" "$C_RESET" "$*"; }
info() { printf "%b==>%b %s\n" "$C_BLUE$C_BOLD" "$C_RESET" "$*"; }
ok()   { printf "%b✓%b  %s\n" "$C_GREEN" "$C_RESET" "$*"; }
warn() { printf "%b!%b  %s\n" "$C_YELLOW" "$C_RESET" "$*" >&2; }
err()  { printf "%b✗%b  %s\n" "$C_RED" "$C_RESET" "$*" >&2; }

die()  { err "$*"; exit 1; }

# ---- env loading -------------------------------------------------------------
REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
ENV_FILE="${REPO_ROOT}/.env"

load_env() {
  if [[ -f "$ENV_FILE" ]]; then
    set -a; # shellcheck disable=SC1090
    source "$ENV_FILE"
    set +a
  else
    warn ".env not found — copying .env.example → .env (edit if you want non-defaults)"
    cp "${REPO_ROOT}/.env.example" "$ENV_FILE"
    set -a; source "$ENV_FILE"; set +a
  fi
}

# ---- command checks ----------------------------------------------------------
require_cmd() {
  local cmd="$1"
  command -v "$cmd" >/dev/null 2>&1 || die "Required command not found: $cmd"
}

# ---- polling helper ----------------------------------------------------------
# wait_for "<description>" <timeout_seconds> <interval_seconds> <command>
wait_for() {
  local desc="$1" timeout="$2" interval="$3"; shift 3
  local elapsed=0
  info "Waiting for: $desc (timeout ${timeout}s)"
  while ! "$@" >/dev/null 2>&1; do
    sleep "$interval"
    elapsed=$((elapsed + interval))
    if (( elapsed >= timeout )); then
      err "Timed out waiting for: $desc"
      return 1
    fi
    printf "%b…%b " "$C_DIM" "$C_RESET"
  done
  printf "\n"
  ok "Ready: $desc"
}

load_env
