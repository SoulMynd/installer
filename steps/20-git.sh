# shellcheck shell=bash
# Git identity and HTTPS credentials for the target user.
#
# Reads (from config.env or the environment, prompting for anything missing):
#   GIT_USER_NAME    commit author name
#   GIT_USER_EMAIL   commit author email
#   GIT_HOST         host the token is for (default: github.com)
#   GIT_USERNAME     account name on that host
#   GIT_TOKEN        personal access token; leave empty to skip credentials

STEP_DESCRIPTION="Git identity (name/email) and HTTPS token"

step_run() {
  if ! have git; then
    log_info "Installing git"
    as_root apt-get update -y
    apt_install git ca-certificates
  fi

  _git_identity
  _git_credentials
}

_git_identity() {
  local cur_name cur_email
  cur_name="$(as_user git config --global user.name || true)"
  cur_email="$(as_user git config --global user.email || true)"

  ask GIT_USER_NAME  "Git author name"  "$cur_name"
  ask GIT_USER_EMAIL "Git author email" "$cur_email"
  [[ -n "$GIT_USER_NAME" && -n "$GIT_USER_EMAIL" ]] || die "Git author name and email are required"

  as_user git config --global user.name  "$GIT_USER_NAME"
  as_user git config --global user.email "$GIT_USER_EMAIL"
  log_ok "Git identity: $GIT_USER_NAME <$GIT_USER_EMAIL>"
}

_git_credentials() {
  GIT_HOST="${GIT_HOST:-github.com}"

  # An explicitly empty GIT_TOKEN in config.env means "skip".
  if [[ -z "${GIT_TOKEN+set}" ]] && is_interactive; then
    ask GIT_TOKEN "Access token for $GIT_HOST (Enter to skip)" "" secret
  fi
  if [[ -z "${GIT_TOKEN:-}" ]]; then
    log_info "No token given; skipping git credentials"
    return 0
  fi

  ask GIT_USERNAME "Username on $GIT_HOST"
  [[ -n "$GIT_USERNAME" ]] || die "GIT_USERNAME is required when GIT_TOKEN is set"

  # The 'store' helper keeps the token in ~/.git-credentials (mode 600, plain text).
  as_user git config --global credential.helper store
  printf 'protocol=https\nhost=%s\nusername=%s\npassword=%s\n\n' \
    "$GIT_HOST" "$GIT_USERNAME" "$GIT_TOKEN" | as_user git credential approve

  local home; home="$(getent passwd "$(target_user)" | cut -d: -f6)"
  as_user chmod 600 "$home/.git-credentials"
  log_ok "Stored credentials for https://$GIT_USERNAME@$GIT_HOST"
}
