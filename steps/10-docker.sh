# shellcheck shell=bash
# Docker Engine + Compose plugin from Docker's official apt repository.
# Follows https://docs.docker.com/engine/install/ubuntu/

STEP_DESCRIPTION="Docker Engine, Buildx and the Compose plugin"

step_run() {
  if have docker && docker compose version >/dev/null 2>&1; then
    log_ok "Already installed: $(docker --version), $(docker compose version --short 2>/dev/null || true)"
  else
    _docker_remove_conflicts
    _docker_add_repo
    log_info "Installing Docker packages"
    apt_install docker-ce docker-ce-cli containerd.io docker-buildx-plugin docker-compose-plugin
  fi

  as_root systemctl enable --now docker >/dev/null 2>&1 \
    || log_warn "Could not enable the docker service (no systemd?)"

  _docker_add_user_to_group
  log_info "$(docker --version)"
  log_info "Docker Compose $(as_root docker compose version --short)"
}

_docker_remove_conflicts() {
  local pkgs=(docker.io docker-doc docker-compose docker-compose-v2 podman-docker containerd runc)
  local installed=() p
  for p in "${pkgs[@]}"; do
    dpkg -s "$p" >/dev/null 2>&1 && installed+=("$p")
  done
  if [[ ${#installed[@]} -gt 0 ]]; then
    log_info "Removing conflicting packages: ${installed[*]}"
    as_root apt-get remove -y "${installed[@]}"
  fi
}

_docker_add_repo() {
  log_info "Adding Docker's apt repository"
  as_root apt-get update -y
  apt_install ca-certificates curl

  as_root install -m 0755 -d /etc/apt/keyrings
  as_root curl -fsSL https://download.docker.com/linux/ubuntu/gpg -o /etc/apt/keyrings/docker.asc
  as_root chmod a+r /etc/apt/keyrings/docker.asc

  # An older one-line docker.list would clash with the deb822 file below.
  as_root rm -f /etc/apt/sources.list.d/docker.list

  local codename
  # shellcheck disable=SC1091
  codename="$(. /etc/os-release && echo "${UBUNTU_CODENAME:-$VERSION_CODENAME}")"
  as_root tee /etc/apt/sources.list.d/docker.sources >/dev/null <<EOF
Types: deb
URIs: https://download.docker.com/linux/ubuntu
Suites: ${codename}
Components: stable
Architectures: $(dpkg --print-architecture)
Signed-By: /etc/apt/keyrings/docker.asc
EOF

  as_root apt-get update -y
}

# Let the user run docker without sudo.
# https://docs.docker.com/engine/install/linux-postinstall/
_docker_add_user_to_group() {
  local u; u="$(target_user)"
  [[ "$u" == "root" ]] && return 0
  if id -nG "$u" | tr ' ' '\n' | grep -qx docker; then
    return 0
  fi
  as_root groupadd -f docker
  as_root usermod -aG docker "$u"
  log_ok "Added $u to the docker group"
  add_note "Log out and back in (or run 'newgrp docker') so $u can use docker without sudo."
}
