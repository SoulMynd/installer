# Shared helpers, sourced by install.sh and available to every step.
# shellcheck shell=bash

if [[ -t 1 ]]; then
  _C_RESET=$'\e[0m'; _C_BOLD=$'\e[1m'; _C_RED=$'\e[31m'
  _C_GREEN=$'\e[32m'; _C_YELLOW=$'\e[33m'; _C_BLUE=$'\e[34m'
else
  _C_RESET=''; _C_BOLD=''; _C_RED=''; _C_GREEN=''; _C_YELLOW=''; _C_BLUE=''
fi

log_section() { printf '\n%s==> %s%s\n' "$_C_BOLD$_C_BLUE" "$*" "$_C_RESET"; }
log_info()    { printf '    %s\n' "$*"; }
log_ok()      { printf '%s ✓  %s%s\n' "$_C_GREEN" "$*" "$_C_RESET"; }
log_warn()    { printf '%s !  %s%s\n' "$_C_YELLOW" "$*" "$_C_RESET" >&2; }
die()         { printf '%s ✗  %s%s\n' "$_C_RED" "$*" "$_C_RESET" >&2; exit 1; }

# Messages collected during the run and printed once at the end.
NOTES_FILE="${TMPDIR:-/tmp}/installer-notes.$$"
export NOTES_FILE
add_note() { echo " •  $*" >> "$NOTES_FILE"; }

have() { command -v "$1" >/dev/null 2>&1; }

# Run a command as root: directly if we already are, otherwise via sudo.
as_root() {
  if [[ $EUID -eq 0 ]]; then "$@"; else sudo "$@"; fi
}

# The real (non-root) user, even when the script was started with sudo.
target_user() { echo "${SUDO_USER:-$USER}"; }

# Run a command as the target user (used for per-user config such as git).
as_user() {
  local u; u="$(target_user)"
  if [[ "$(id -un)" == "$u" ]]; then "$@"; else sudo -u "$u" -H "$@"; fi
}

is_interactive() { [[ -t 0 ]]; }

# ask VAR "Prompt" [default] [secret]
# Keeps VAR if already set (config.env / environment); otherwise prompts.
ask() {
  local var="$1" prompt="$2" default="${3:-}" secret="${4:-}" value
  if [[ -n "${!var:-}" ]]; then return 0; fi
  is_interactive || die "$var is not set and there is no terminal to ask for it (set it in config.env)"
  [[ -n "$default" ]] && prompt="$prompt [$default]"
  if [[ -n "$secret" ]]; then
    read -r -s -p "    $prompt: " value; echo
  else
    read -r -p "    $prompt: " value
  fi
  printf -v "$var" '%s' "${value:-$default}"
}

require_ubuntu() {
  [[ -r /etc/os-release ]] || die "Cannot detect the OS (/etc/os-release missing)"
  # shellcheck disable=SC1091
  . /etc/os-release
  [[ "${ID:-}" == "ubuntu" ]] || die "This installer supports Ubuntu only (found: ${PRETTY_NAME:-unknown})"
  if [[ $EUID -ne 0 ]] && ! have sudo; then
    die "sudo is required when not running as root"
  fi
}

apt_install() {
  as_root env DEBIAN_FRONTEND=noninteractive apt-get install -y --no-install-recommends "$@"
}
