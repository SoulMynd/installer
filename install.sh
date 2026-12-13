#!/usr/bin/env bash
# Environment installer.
#
# Usage:
#   ./install.sh                 run every step, in order
#   ./install.sh docker git      run only the named steps
#   ./install.sh --list          list available steps
#   ./install.sh --help
#
# Settings are read from ./config.env if it exists (see config.env.example),
# then from the environment. Anything still missing is prompted for.
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
STEPS_DIR="$ROOT_DIR/steps"

# shellcheck source=lib/common.sh
source "$ROOT_DIR/lib/common.sh"

if [[ -f "$ROOT_DIR/config.env" ]]; then
  set -a
  # shellcheck disable=SC1091
  source "$ROOT_DIR/config.env"
  set +a
fi

# Step files are named NN-<name>.sh; NN sets the order, <name> is the step id.
step_name() { local f; f="$(basename "$1" .sh)"; echo "${f#*-}"; }

all_steps() { find "$STEPS_DIR" -maxdepth 1 -name '[0-9]*-*.sh' | sort; }

step_file() {
  local f
  for f in $(all_steps); do
    [[ "$(step_name "$f")" == "$1" ]] && { echo "$f"; return 0; }
  done
  return 1
}

list_steps() {
  local f
  for f in $(all_steps); do
    # shellcheck disable=SC1090
    printf '  %-12s %s\n' "$(step_name "$f")" "$(source "$f"; echo "${STEP_DESCRIPTION:-}")"
  done
}

usage() {
  sed -n '2,11p' "${BASH_SOURCE[0]}" | sed 's/^# \{0,1\}//'
  echo
  echo "Steps:"
  list_steps
}

run_step() {
  local file="$1" name
  name="$(step_name "$file")"
  log_section "$name"
  # Each step runs in a subshell so its variables and functions don't leak.
  (
    # shellcheck disable=SC1090
    source "$file"
    step_run
  )
  log_ok "$name done"
}

main() {
  local files=() arg f

  for arg in "$@"; do
    case "$arg" in
      -h|--help) usage; exit 0 ;;
      -l|--list) list_steps; exit 0 ;;
      -*) die "Unknown option: $arg (see --help)" ;;
      *) f="$(step_file "$arg")" || die "Unknown step: $arg (see --list)"; files+=("$f") ;;
    esac
  done

  if [[ ${#files[@]} -eq 0 ]]; then
    while IFS= read -r f; do files+=("$f"); done < <(all_steps)
  fi

  require_ubuntu

  for f in "${files[@]}"; do
    run_step "$f"
  done

  log_section "all done"
  if [[ -f "$NOTES_FILE" ]]; then
    cat "$NOTES_FILE"
    rm -f "$NOTES_FILE"
  fi
}

main "$@"
