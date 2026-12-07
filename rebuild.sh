#!/usr/bin/env bash
set -euo pipefail
DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd -P)"
mode="${1:-switch}"
case "$mode" in
  switch|--build) ;;
  *) echo "Usage: $0 [switch|--build]" >&2; exit 2 ;;
esac

link_repo() {
  local target_home="${1:-$HOME}"
  if [[ -e "$target_home/.dotfiles" && ! -L "$target_home/.dotfiles" ]]; then
    if [[ "$(cd "$target_home/.dotfiles" && pwd -P)" != "$DIR" ]]; then
      echo "Refusing to replace existing directory $target_home/.dotfiles" >&2
      exit 1
    fi
  else
    ln -sfn "$DIR" "$target_home/.dotfiles"
  fi
}

find_nix() {
  command -v nix >/dev/null 2>&1 && return 0
  local nix_bin
  for nix_bin in /nix/var/nix/profiles/default/bin "$HOME/.nix-profile/bin"; do
    if [[ -x "$nix_bin/nix" ]]; then
      export PATH="$nix_bin:$PATH"
      return 0
    fi
  done
  return 1
}

install_nix() (
  installer="$(mktemp)"
  trap 'rm -f "$installer"' EXIT
  curl --fail --silent --show-error --location --proto '=https' --tlsv1.2 \
    --output "$installer" https://nixos.org/nix/install
  sh "$installer" --daemon
)

case "$(uname -s)" in
  Darwin)
    if ! find_nix; then
      install_nix
      if ! find_nix; then
        echo "The Nix installer finished, but nix could not be found." >&2
        exit 1
      fi
    fi
    system_flake="path:$DIR#darwinConfigurations.mac.system"
    if [[ "$mode" == --build ]]; then
      exec nix --extra-experimental-features 'nix-command flakes' build "$system_flake" --no-link
    fi
    darwin_rebuild=/run/current-system/sw/bin/darwin-rebuild
    if [[ ! -x "$darwin_rebuild" ]]; then
      # Bootstrap from the pinned configuration when nix-darwin isn't active.
      system_path="$(nix --extra-experimental-features 'nix-command flakes' build "$system_flake" --no-link --print-out-paths)"
      darwin_rebuild="$system_path/sw/bin/darwin-rebuild"
    fi
    link_repo
    exec sudo "$darwin_rebuild" switch --flake "path:$DIR#mac"
    ;;
  Linux)
    if [[ "$(id -u)" == 0 ]]; then
      echo "Run as your normal user, without sudo." >&2
      exit 1
    fi
    case "$(uname -m)" in
      x86_64) export DOTFILES_SYSTEM=x86_64-linux ;;
      aarch64|arm64) export DOTFILES_SYSTEM=aarch64-linux ;;
      *) echo "Unsupported Linux architecture: $(uname -m)" >&2; exit 1 ;;
    esac
    export DOTFILES_REPO="$DIR"
    export DOTFILES_USERNAME="${DOTFILES_USERNAME:-$(id -un)}"
    export DOTFILES_HOME="${DOTFILES_HOME:-$HOME}"
    if [[ "$DOTFILES_HOME" != /* ]]; then
      echo "DOTFILES_HOME must be an absolute path." >&2
      exit 1
    fi
    if [[ "$mode" != --build && "$DOTFILES_HOME" != "$HOME" ]]; then
      echo "To activate, DOTFILES_HOME must match the current account's HOME ($HOME)." >&2
      exit 1
    fi
    # Only identity and checkout location come from the environment. Package
    # sources are still pinned by this repository's flake.lock.
    activation="$(nix build --impure --no-link --print-out-paths --expr '
      let flake = builtins.getFlake ("path:" + builtins.getEnv "DOTFILES_REPO");
      in (flake.lib.mkLinuxHome {
        system = builtins.getEnv "DOTFILES_SYSTEM";
        username = builtins.getEnv "DOTFILES_USERNAME";
        homeDirectory = builtins.getEnv "DOTFILES_HOME";
      }).activationPackage
    ')"
    if [[ "$mode" == --build ]]; then
      printf '%s\n' "$activation"
      exit 0
    fi
    link_repo "$DOTFILES_HOME"
    # The standalone activation script records a Home Manager generation.
    # Preserve pre-existing distro shell files on the first activation.
    export HOME_MANAGER_BACKUP_EXT="${HOME_MANAGER_BACKUP_EXT:-dotfiles-backup}"
    exec "$activation/activate"
    ;;
  *) echo "Unsupported operating system: $(uname -s)" >&2; exit 1 ;;
esac
