# nix-config - Setup macOS

nix-darwin + home-manager + flakes · Determinate Nix · Homebrew

User `vp` · `aarch64-darwin`.

| Host         | Config                                   | Notes                                                          |
|--------------|------------------------------------------|----------------------------------------------------------------|
| `Seaholly`   | `system.nix`, `home/`, `hosts/seaholly/` | nix-homebrew owns brew                                         |
| `D9PV9Y3FL7` | `system.nix`, `home/`, `hosts/work/`     | Work Mac. No Dock settings, git or ssh; plain Homebrew; kanata |

Determinate manages Nix on both. nix-darwin manages macOS and, through
`brew bundle`, the Homebrew packages. The steps below are for Seaholly. On the
work Mac, steps 5 and 6 only, with `--flake .` (the hostname picks the config).

## Steps

1. **Xcode CLT** - gives you `git`:
   ```bash
   xcode-select --install
   ```

2. **Hostname** - not set by the flake, so do it by hand:
   ```bash
   sudo scutil --set ComputerName Seaholly
   sudo scutil --set HostName Seaholly
   sudo scutil --set LocalHostName Seaholly
   ```

3. **Install Determinate Nix** - flakes are on by default:
   ```bash
   curl --proto '=https' --tlsv1.2 -sSf -L https://install.determinate.systems/nix | sh -s -- install
   ```

4. **Clone** - HTTPS for the first clone, since the SSH key isn't linked yet:
   ```bash
   git clone https://github.com/ypce/nix-config.git ~/Git/nix-config
   cd ~/Git/nix-config
   ```

5. **First switch** - recent nix-darwin activates as root:
   ```bash
   sudo nix run nix-darwin -- switch --flake .#Seaholly
   ```
   If it aborts complaining about existing `/etc` files, move each listed file
   aside and re-run:
   ```bash
   sudo mv /etc/bashrc  /etc/bashrc.before-nix-darwin
   sudo mv /etc/zshrc   /etc/zshrc.before-nix-darwin
   # …whatever else it names, then re-run the switch
   ```
   The first run also installs Homebrew and the casks.

6. **Login shell → fish** - accepted because `/run/current-system/sw/bin/fish` is
   in `/etc/shells` via `environment.shells`:
   ```bash
   chsh -s /run/current-system/sw/bin/fish
   ```
   Open a new terminal for it to take effect.

7. **SSH remote** (optional) - once the switch has copied your keys:
   ```bash
   git -C ~/Git/nix-config remote set-url origin git@github.com:ypce/nix-config.git
   ```

## Daily use

```bash
nh darwin switch           # Build and switch. Works from any directory.
nh darwin switch --update  # Update all inputs, then build and switch.
nix flake check            # Lint and build without a switch.
brew-upgrade               # Upgrade the applications in the active Brewfile.
sudo darwin-rebuild --rollback  # Go back to the previous generation.
```

Routine rebuilds install missing Homebrew applications but do not upgrade existing applications.
After `nh darwin switch --update`, run `brew-upgrade` to apply the updated Homebrew definitions.
All inputs follow nixpkgs-unstable. Keep the existing `stateVersion` values when you update.

The `j` command searches previously visited directories through zoxide.
Use `cd` to visit a new directory before you search for it with `j`.

Notes, tasks and `~/Projects`: [docs/projects.md](docs/projects.md).

## One-time manual macOS bits (not nix-managed)

- Keyboard → Shortcuts → Mission Control: uncheck all.
- Keyboard → Shortcuts → Input Sources: uncheck all.
- Seaholly maps Caps Lock to Escape (`system.keyboard.remapCapsLockToEscape`).
  For Control instead, drop that option and set it under Modifier Keys.
