# NixOS Infrastructure (Dendritic + flake-parts)

This repository is a reusable, host-driven NixOS flake for personal/workstation
systems. It gives you a clean way to compose one or more machines from shared
building blocks while keeping host-specific details isolated.

## What This Is

- A NixOS flake that builds complete systems as `nixosConfigurations` outputs.
- A concern-first module layout using the dendritic pattern.
- A practical setup for running multiple hosts with multiple desktop/WM modes.

## Why This Layout

- Reuse: shared concerns live once in `modules/features/*`.
- Clarity: curated stacks live in `modules/bundles/*`.
- Safety: host hardware and overrides stay in `modules/hosts/*`.
- Predictability: every deploy target has a stable name `<host>-<mode>`.
- Scale: user composition is first-class in `modules/users/*`.

## How It Works (in 60 seconds)

1. `flake.nix` loads `./modules` through `flake-parts` + `import-tree`. Its
   inputs are pinned with [tack](https://docs.manic.systems/tack) in `.tack/`
   rather than in the flake's own `inputs` block (see
   [Day-2 Operations](#day-2-operations)).
2. Feature modules define reusable concerns (`network`, `editor`, `wm`, etc.).
3. Bundle modules compose features into meaningful stacks (`minimal`, `kde`,
   etc.).
4. Host leaves select mode bundles and host-specific hardware settings.
5. A builder converts leaves into outputs named `<host>-<mode>`.

You deploy by selecting one output:

```bash
sudo nixos-rebuild switch --flake .#framework13-minimal
```

## Quick Start (Existing Host)

If you already run one of the defined hosts and just want to apply changes:

```bash
git pull
nix flake show --no-write-lock-file
sudo nixos-rebuild dry-run --flake .#<host>-<mode>
sudo nixos-rebuild switch --flake .#<host>-<mode>
```

List all available outputs:

```bash
nix eval --no-write-lock-file --json .#nixosConfigurations --apply builtins.attrNames
```

## Fresh Install (NixOS Minimal ISO)

These steps assume UEFI + GPT and internet access in the installer.

If the final target depends on `~/dotfiles` out-of-store symlinks, install a
bootstrap mode first, then switch to the full mode after cloning dotfiles. For
Niri hosts, use `niri-bootstrap`, which is intentionally limited to the basics:

- Niri
- Alacritty
- Brave
- Git / GitHub CLI auth support

That gives you enough to sign in, clone `~/dotfiles`, and then switch to the
full desktop/session mode.

1. Bring up networking on the installer:

Wired Ethernet is the easiest path. If a cable or dock is connected and the
link comes up, DHCP should usually configure it automatically. Verify with:

```bash
ip a
ping -c 3 nixos.org
```

If you need Wi-Fi on the ISO, use either `nmtui` or `nmcli`:

```bash
sudo nmtui
```

or

```bash
nmcli radio wifi on
nmcli device wifi list
sudo nmcli device wifi connect "<ssid>" password "<password>"
ping -c 3 nixos.org
```

If you are using a USB-C / Thunderbolt dock for Ethernet, plug it in before
starting the install and confirm the interface appears in `ip a` before
continuing.

2. Partition and format disk (example `/dev/nvme0n1`):

```bash
lsblk
sudo cfdisk /dev/nvme0n1
sudo mkfs.fat -F 32 -n boot /dev/nvme0n1p1
sudo mkswap -L swap /dev/nvme0n1p2
sudo mkfs.ext4 -L nixos /dev/nvme0n1p3
```

3. Mount target filesystem:

```bash
sudo mount /dev/disk/by-label/nixos /mnt
sudo mkdir -p /mnt/boot
sudo mount /dev/disk/by-label/boot /mnt/boot
sudo swapon /dev/disk/by-label/swap
```

4. Clone this repo:

Inputs are locked in the committed `.tack/pins.lock.json`, which plain Nix reads
during evaluation, so the installer needs no extra tooling: the stock ISO's Nix
with flakes enabled is enough, and tack itself is installed on every mode
(including bootstrap modes) for use after first boot.

```bash
sudo mkdir -p /mnt/home/mslack
sudo chown "$(id -u)":"$(id -g)" /mnt/home/mslack
git clone <YOUR_REPO_URL> /mnt/home/mslack/nixos
```

This avoids ending up with a root-owned `~/nixos` checkout after first boot.
If you already cloned with `sudo`, fix it before rebooting:

```bash
sudo chown -R 1000:100 /mnt/home/mslack/nixos
```

5. Generate host fact data:

```bash
sudo nix --extra-experimental-features 'nix-command flakes' \
  run github:numtide/nixos-facter -- \
  -o /mnt/home/mslack/nixos/modules/hosts/<host>/facter.json
```

This flake consumes `facter.json` through `nixos-facter-modules`; that is the
hardware report path wired into each host module.

6. Review the host hardware module before install:

The repo does not import `/etc/nixos/hardware-configuration.nix` directly.
Hardware-specific boot and storage settings live in:

- `modules/hosts/<host>/default.nix`
- `modules/hosts/<host>/facter.json`

For the existing hosts in this repo, the storage config is designed to match the
partitioning commands above:

- root label: `nixos`
- EFI label: `boot`
- swap label: `swap`

If you use those labels during partitioning, you should not need to manually
copy filesystem UUIDs into the repo before installing.

If you are creating a new host, copy an existing host module as a starting
point and update at minimum:

- `networking.hostName`
- `boot.loader.*`
- `boot.initrd.availableKernelModules`
- `boot.kernelModules`
- `fileSystems`
- `swapDevices`

7. (Optional) Generate `hardware-configuration.nix` only as a debugging
reference:

```bash
sudo nixos-generate-config --root /mnt
sudo cp /mnt/etc/nixos/hardware-configuration.nix /tmp/<host>-hardware-configuration.nix
```

In the normal path, you should not need to merge this file into the flake. Use
it only if you are debugging a boot/storage mismatch or creating a brand-new
host definition.

8. (Optional) Update pins before installing:

The checkout installs exactly what was last locked. To pull newer inputs first,
run tack straight from its repo (no install needed), then review the lock diff:

```bash
cd /mnt/home/mslack/nixos
nix --extra-experimental-features 'nix-command flakes' \
  run github:manic-systems/tack -- update
git diff .tack/pins.lock.json
```

9. Install selected host-mode output:

```bash
sudo nixos-install --flake /mnt/home/mslack/nixos#<host>-<mode>
```

If `nixos-install` fails with an error like `opening directory '/nix/store/...':
Too many open files`, rerun it from a root shell with a higher file-descriptor
limit:

```bash
sudo -i
ulimit -n 65536
nixos-install --flake /mnt/home/mslack/nixos#<host>-<mode>
```

For a first install on a host that needs private dotfiles later, prefer the
bootstrap mode first. Example:

```bash
sudo nixos-install --flake /mnt/home/mslack/nixos#meerkat-niri-bootstrap
```

10. Set passwords and reboot:

```bash
sudo nixos-enter --root /mnt -c 'passwd mslack'
sudo nixos-enter --root /mnt -c 'passwd root'
sudo reboot
```

11. First boot update flow:

```bash
cd ~/nixos
git pull
sudo nixos-rebuild switch --flake .#<host>-<mode>
```

Networking after first boot:

- Installed systems in this repo use NetworkManager.
- Wired Ethernet should come up automatically with DHCP when a link is present.
- If you need to join Wi-Fi before the desktop is fully configured, use:

```bash
sudo nmtui
```

or

```bash
nmcli device wifi list
sudo nmcli device wifi connect "<ssid>" password "<password>"
```

12. Bootstrap flow for private dotfiles:

```bash
brave
git clone <YOUR_DOTFILES_URL> ~/dotfiles
sudo nixos-rebuild switch --flake .#<host>-<final-mode>
```

Example:

```bash
sudo nixos-rebuild switch --flake .#meerkat-niri-noctalia
```

## Current Hosts and Modes

Hosts in this repo:

- `framework13`
- `meerkat`
- `elitedesk`

Modes in this repo:

- `minimal`
- `cosmic`
- `gnome`
- `kde`
- `hyprland`
- `hyprland-noctalia`
- `niri`
- `niri-bootstrap`
- `niri-noctalia`
- `umbriel-noctalia`

All combinations are built as `.#<host>-<mode>`. See
[Feature Notes](#feature-notes) for mode-specific details (for example,
`umbriel-noctalia`).

## Configuration Guide

Change system behavior in these files:

- `modules/hosts/modes.nix`: mode-to-bundle mapping.
- `modules/hosts/toggles.nix`: per-host switches (for example eGPU).
- `modules/hosts/<host>/default.nix`: host hardware and local overrides.
- `modules/bundles/*`: compose reusable features into stacks.
- `modules/features/*`: reusable concerns (network, shell, editor, etc.).
- `modules/users/mslack.nix`: user account + Home Manager feature selection.

## Dotfiles Strategy: Home Manager vs Out-of-Store Symlinks

This repo intentionally supports both configuration styles, chosen per concern.

When to prefer Home Manager-managed config (in-repo Nix options):

- You want reproducible, versioned, declarative config.
- You want changes reviewed and deployed via normal Nix rebuilds.
- You want less drift across hosts.
- Example: Neovim is intentionally managed through `nvf` in
  `modules/features/editor/nvf.nix` rather than symlinking `~/.config/nvim`.

When to prefer `mkOutOfStoreSymlink` to `~/dotfiles/*`:

- You want rapid iteration without rebuilding for every config tweak.
- The tool or shell workflow benefits from dynamic/live edits.
- You already maintain mature external dotfiles for that concern.
- Example: Noctalia uses out-of-store linking in
  `modules/features/session/noctalia.nix`.

How out-of-store linking behaves in this system:

- Home Manager creates a symlink into your live `~/dotfiles/*` path.
- After the link exists, editing target files takes effect immediately for most
  tools (no Nix rebuild needed for file content changes).
- You still run `nixos-rebuild`/Home Manager activation when changing module
  wiring, enabling/disabling features, or changing link targets.
- The referenced dotfiles paths must exist on each host where the feature is
  enabled.
- For first installs, use a bootstrap mode if the final target depends on
  private dotfiles that are not yet present.

Working rule of thumb:

- Start with Home Manager-managed config for new features.
- Use out-of-store symlinks when dynamic iteration materially improves the user
  experience for that specific concern.
- Keep the choice explicit and documented in the feature module so users can
  switch approaches case-by-case.

## Important Runtime Notes

- Desktop ownership:
  - GNOME uses GDM.
  - KDE uses SDDM.
  - COSMIC uses cosmic-greeter.
- WM ownership:
  - Hyprland and Niri use greetd-based stacks.
- Networking defaults:
  - firewall is enabled.
  - OpenSSH is enabled with password and keyboard-interactive disabled.
  - Tailscale networking is enabled with Tailscale SSH disabled. SSH and Mosh
    use the host's OpenSSH server over the tailnet.

## Day-2 Operations

Inspect flake outputs:

```bash
nix flake show --no-write-lock-file
```

Dry-run a target:

```bash
sudo nixos-rebuild dry-run --flake .#framework13-minimal
```

Build without switching:

```bash
sudo nixos-rebuild build --flake .#framework13-minimal
```

Switch:

```bash
sudo nixos-rebuild switch --flake .#framework13-minimal
```

Update inputs (pinned with tack):

Flake inputs live in `.tack/pins.toml` (sources, follows, comments) and are
locked in `.tack/pins.lock.json`. `flake.nix` imports them with
`import ./.tack`, so `flake.lock` is effectively empty and `nix flake update`
does nothing. Package upgrades come from updating the tack lock:

```bash
tack look                     # what has moved upstream (add -v for commits)
tack update                   # update every pin
tack update nixpkgs           # or just one pin (or group)
git diff .tack/pins.lock.json
sudo nixos-rebuild switch --flake .#framework13-minimal
```

tack asks the GitHub API for upstream commits and hits the anonymous rate limit
quickly with this many pins, so pass your GitHub CLI token through:
`export GH_TOKEN=$(gh auth token)` before `tack look` / `tack update`.

Pins are grouped as `channels` (nixpkgs), `core`, `desktop`, `terminal` and
`ai`, so a group name works anywhere a pin name does (`tack look desktop`,
`tack update ai`). The `ai` group covers Claude Code, Codex, the Antigravity
CLI (`agy`), Sculta and Hermes Desktop, so `tack update ai` bumps them all.

`tack undo` / `tack redo` walk back through pin changes, and `tack freeze <pin>`
holds a pin until it is named explicitly in `tack update <pin>` (that command
moves it to the newest upstream commit; to land on a specific commit, put
`?rev=<sha>` in its url for that one update).

Add or change inputs by editing `.tack/pins.toml` (or `tack add <name> <url>`),
then `tack update <name>`. Inputs pinned to a commit use the full rev in the
url, and the reasons behind unusual pins (such as skipping `follows` to keep an
upstream binary cache) are recorded as comments in that file. tack is installed by
`modules/features/tack.nix` from its own pin; without it on the PATH, use
`nix run github:manic-systems/tack -- <command>`.

Clean up a stale Home Manager-managed config path:

Sometimes an old file or symlink in `~/.config/<app>` blocks a new Home Manager
layout from being linked. Verify the path is stale, remove it, then rerun Home
Manager activation:

```bash
readlink -f ~/.config/<app>
rm -r ~/.config/<app>
sudo systemctl restart home-manager-mslack.service
```

This is most relevant when changing an app from a whole-directory symlink to
per-file Home Manager management, or the reverse.

Fix a root-owned `~/nixos` checkout:

```bash
sudo chown -R mslack:users ~/nixos
```

Clean up Home Manager backup files:

Home Manager in this flake uses `.hm-bak` as its backup suffix. Review and
remove old backups when you no longer need them:

```bash
find ~ -name '*.hm-bak' -print
find ~ -name '*.hm-bak' -delete
```

List old NixOS system generations:

```bash
sudo nix-env --list-generations --profile /nix/var/nix/profiles/system
```

Delete old NixOS system generations:

```bash
sudo nix-env --delete-generations old --profile /nix/var/nix/profiles/system
sudo nix-collect-garbage -d
```

Keep only recent system generations:

```bash
sudo nix-env --delete-generations 30d --profile /nix/var/nix/profiles/system
sudo nix-collect-garbage
```

These commands remove old deployable system profiles. Run them only after you
are confident you no longer need to roll back to those older generations.

## Feature Notes

Software-specific setup, pinning and usage notes live beside the modules:

- [AI tools](modules/features/ai/README.md): Claude Code, Codex, Antigravity
  CLI, Sculta and Hermes Desktop pins, including how the `agy` pin finds its
  build id.
- [Browsers](modules/features/browser/README.md): terminal-browser.
- [Input](modules/features/input/README.md): Voxtype voice dictation.
- [Monitoring](modules/features/monitoring/README.md): Grafana, including the
  one-time secret key setup (until it is done, `nixos-rebuild switch` on
  monitoring hosts reports `grafana.service` as failed).
- [Session](modules/features/session/README.md): Noctalia shell and greeter.
- [Terminal](modules/features/terminal/README.md): Herdr Desktop/Core, Rex,
  Moshi hook.
- [Window managers](modules/features/wm/README.md): Niri, Umbriel.
- [Dev shells](modules/devshells/README.md): `nix develop` profiles and
  `permanentDevShells`.

## Repository Map

```text
.
├── flake.nix
├── .tack/              # input pins (pins.toml) and their lock (pins.lock.json)
├── modules/
│   ├── flake/          # composition spine, package wiring, builders
│   ├── features/       # reusable concerns
│   ├── bundles/        # feature collections
│   ├── users/          # user identity + HM composition
│   ├── hosts/          # host leaves + host hardware data
│   ├── secrets/        # secret provider modules
│   └── devshells/      # flake dev shells
└── packages/           # pinned upstream releases
```

## Feature Upgrade Path (Open Items)

These are known follow-ups, kept here for transparency:

- Add optional `modules/flake/builders/lib.nix` helper utilities.
- Move `system.stateVersion` and `home.stateVersion` to canonical meta wiring
  (`modules/flake/meta.nix` exists, `modules/features/base.nix` still hardcodes
  values).
- Complete one end-to-end secrets consumer path using
  `modules/secrets/doppler.nix` (provider module exists, but active host paths
  do not consume it yet).
- Add a complete secrets bootstrap runbook for local/host onboarding.

## References

- https://github.com/mightyiam/dendritic
- https://discourse.nixos.org/t/the-dendritic-pattern/61271
- https://github.com/drupol/infra
- https://not-a-number.io/2025/refactoring-my-infrastructure-as-code-configurations/
- https://github.com/Doc-Steve/dendritic-design-with-flake-parts
