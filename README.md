# installer

Prepares a fresh Ubuntu machine for development.

## Usage

```bash
git clone <this-repo-url> installer
cd installer
cp config.env.example config.env   # optional: fill in to skip the prompts
./install.sh
```

Run it as your normal user. It uses `sudo` when it needs root, and writes per-user
settings (such as git config) for you, not for root.

```bash
./install.sh --list        # show the available steps
./install.sh docker        # run only some steps
./install.sh git
```

Every step is safe to run again: it skips what is already done.

## Steps

| Step     | What it does |
|----------|--------------|
| `docker` | Installs Docker Engine, Buildx and the Compose plugin from Docker's apt repo ([official guide](https://docs.docker.com/engine/install/ubuntu/)), enables the service and adds you to the `docker` group. |
| `git`    | Sets `user.name` / `user.email` globally, and optionally stores an HTTPS access token for `GIT_HOST` (default `github.com`). |

The token is stored with git's `store` helper in `~/.git-credentials`: a plain-text
file, readable only by you (mode 600).

## Configuration

Values come from `config.env` (git-ignored), then from the environment. Anything still
missing is prompted for. Without a terminal (for example in CI) missing values are an error.

```bash
GIT_USER_NAME="Jane Doe" GIT_USER_EMAIL=jane@example.com GIT_TOKEN= ./install.sh git
```

## Adding a step

Create `steps/NN-<name>.sh`. `NN` sets the order and `<name>` is what you pass on the
command line. The file must define:

```bash
STEP_DESCRIPTION="One line shown by --list"

step_run() {
  # helpers from lib/common.sh: as_root, as_user, apt_install, ask, have,
  # log_info, log_ok, log_warn, die, add_note
}
```

Each step runs in its own subshell, so its variables and functions do not leak into
the others. Prefix private helpers with the step name, for example `_docker_*`.
