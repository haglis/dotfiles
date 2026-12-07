# Dotfiles for macOS and Linux

One shared Home Manager module (`home.nix`) manages CLI tools, the Python 3.14
ML environment, Zsh, Git, Starship, fonts, editor configuration, and agent
instructions. `configuration.nix` contains macOS-only system defaults and
Homebrew apps. Linux uses standalone Home Manager on top of the existing OS;
it does not require NixOS or manage your machine's system services.

## Apply

Clone this repository anywhere. On Linux, install Nix with flakes enabled first.

```sh
git clone <your-repository-url> ~/src/dotfiles
cd ~/src/dotfiles
./rebuild.sh --build  # Build without activating or changing ~/.dotfiles.
./rebuild.sh          # Build and activate.
```

On macOS, the script installs multi-user Nix if needed and bootstraps nix-darwin
from the pinned flake. The `mac` configuration targets Apple Silicon and the
`jianhual` account. The first run needs internet access and administrator
credentials. Build-only mode can also install Nix if it is missing.
On Linux (x86_64 or ARM64), it detects your login username and `$HOME`, builds
with the pinned Linux package source, and activates only your user environment.
Run it as your normal user, without sudo. The first Nix installation may require
an administrator to provision `/nix` on a work machine.

Activation creates `~/.dotfiles` as a symlink to this checkout, unless the
checkout already lives there. It refuses to replace a different existing
ordinary directory. Managed dotfiles point back into the checkout, so edits
remain editable in place. Linux activation backs up pre-existing shell/config
files with the suffix `.dotfiles-backup`; it refuses to overwrite an existing
backup. You can select another suffix using `HOME_MANAGER_BACKUP_EXT`.

Start a new login shell after activation. To use Zsh immediately:

```sh
~/.nix-profile/bin/zsh -l
```

Changing your account's default login shell is a separate, host-specific step.
Bash also receives Home Manager session variables and the Starship prompt on
Linux. The shared aliases and Zsh completions are configured for Zsh.

## Linux identity and home directory

The named Linux profiles default to username `jianhua.lu` and
`/home/jianhua.lu`. `rebuild.sh` instead detects the current username and `$HOME`,
so it automatically follows a future change to your account's home directory.
For an explicit build preview, both values can be configured:

```sh
DOTFILES_USERNAME=jianhua.lu DOTFILES_HOME=/work/home/jianhua.lu ./rebuild.sh --build
```

For activation, use the actual account home: `DOTFILES_HOME` must match `$HOME`.
The script configures dotfiles in that home; it does not move an OS account.
When moving an existing account, also migrate any Nix profile symlinks that
contain the old absolute home path (for example, `~/.nix-profile`).
A machine-specific flake can also set the `homeDirectory` argument of
`lib.mkLinuxHome` explicitly. The home path is never inferred from the username
when using `rebuild.sh`.

## Platform differences

| Setting | macOS | Linux |
| --- | --- | --- |
| CLI tools, Python, Git identity, Zsh, Starship | Shared | Shared |
| Neovim, WezTerm, Herdr config and agent instructions | Shared symlinks | Shared symlinks |
| macOS appearance, Dock, Finder, keyboard, trackpad | nix-darwin | Omitted |
| Homebrew apps and formulae | Existing configuration | Omitted |
| Terminal apps | Existing Homebrew casks | Install through the host distro when needed |
| Clipboard tools | Host tools | wl-clipboard and xclip |
| Claude startup hooks | Run installed helpers | Missing helpers are skipped |

Ghostty and WezTerm support Linux, but Nix-installed GUI apps on non-NixOS can
need graphics-driver integration. The Linux profile therefore works on headless
servers without installing terminal GUI apps. Install a terminal via your
Linux distro on desktop machines; WezTerm will use the shared config. The
macOS-only blur option is conditional. Claude Code and Codex are installed from
Nixpkgs on Linux. Herdr, Hermes Agent, and the local `*-axi` helpers are not
available in the pinned Nixpkgs and are not installed by the Linux profile;
the available shared configuration is carried over. Install those tools
separately if needed.

Python remains 3.14 with the same ML packages on both systems. This does not
configure NVIDIA drivers or CUDA. Use a machine/project-specific environment
for GPU workloads. The isolated `nix develop .#python315` environment is exposed
on all supported architectures; see `PYTHON.md` for its separate purpose.

## Inputs and machine-specific settings

macOS uses the stable `nixpkgs-26.05-darwin` channel; Linux uses stable
`nixos-26.05`. Home Manager and nix-darwin use their matching 26.05 branches.
Exact revisions live in `flake.lock`. Update deliberately with
`nix flake update` and build before applying.

For a reproducible configuration using `jianhua.lu` and `/home/jianhua.lu`, the flake also
exports `homeConfigurations.jianhua.lu-x86_64-linux` and
`homeConfigurations.jianhua.lu-aarch64-linux`. Other flakes can call
`lib.mkLinuxHome { system = "x86_64-linux"; username = "...";
homeDirectory = "/home/..."; modules = [ ... ]; }` to override settings such
as your work Git email. `rebuild.sh` uses this same function with the current
user's identity, so a work username need not match the macOS username.

Do not raise `home.stateVersion` or `system.stateVersion` just to update packages;
these preserve configuration compatibility defaults.

## Verify

On a disposable Linux account or VM, activate the configuration and run:

```sh
./tests/smoke-linux.sh
```

This checks installed tools, managed symlinks, Git identity, Zsh settings,
Python imports, tensor operations, function serialization, Datasets mapping,
headless plotting, and optional hooks. Re-run `./rebuild.sh` to check that
activation is repeatable. GUI rendering and work-specific GPU drivers require
testing on the actual desktop/work machine.

Validation on 2026-11-16: the macOS system build passed without activation.
Ubuntu 26.04 ARM64 was built and activated in a disposable VM as `jianhua.lu`;
smoke tests and repeat activation passed at both `/home/jianhua.lu` and
`/work/home/jianhua.lu`, after migrating the existing Nix profile symlink during
the account move. Claude Code, Codex, and the shared Neovim configuration also
started successfully. The x86_64 Linux profile was evaluated, but has not yet
been run on an x86_64 machine. Desktop GUI rendering was not tested.
