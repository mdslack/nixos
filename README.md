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

All combinations are built as `.#<host>-<mode>`.

### Umbriel with Noctalia Greeter

`umbriel-noctalia` is a separate desktop profile using Umbriel, the existing
Noctalia shell, and Noctalia Greeter. Existing Niri and Hyprland profiles remain
available. For example, select it on meerkat with:

```bash
sudo nixos-rebuild boot --flake ~/nixos#meerkat-umbriel-noctalia
```

This prepares the profile for the next boot without replacing the live desktop.
Reboot when ready, then select **Umbriel** on the login screen. Its scrolling layout uses
Ghostty for Super+T/Return, Super+V for floating, and Super+Ctrl+V for Voxtype.
The bindings mirror the Niri dotfiles where Umbriel provides equivalent actions;
the four unmatched operations are documented beside the keybind table. The BenQ
RD280U monitor identity uses 150% scale at its preferred native resolution.

Home Manager creates out-of-store links for:

- `~/.config/umbriel/config.toml` → `~/dotfiles/umbriel/config.toml`
- `~/.config/noctalia-greeter/greeter.toml` → `~/dotfiles/noctalia-greeter/greeter.toml`

Umbriel reloads valid config edits live. The greeter runs before login and cannot
read a private user home: system activation and greetd startup deploy its dotfiles
config to `/var/lib/noctalia-greeter/greeter.toml`, readable by the greeter without
opening the home directory. Rebuild to deploy greeter changes. No autologin or
passwordless appearance sync is enabled.

Umbriel and its portal are pinned together using the upstream cached revision
and its own nixpkgs lock; the profile enables the project's signed Cachix cache.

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

Noctalia is pinned to v5.4.1 and runs as the Home Manager `noctalia.service`.
Its baseline is `~/dotfiles/noctalia/config.toml`; GUI overrides live separately
in `~/.local/state/noctalia/settings.toml`. Niri bindings use `noctalia msg`.
See `~/dotfiles/noctalia/README.md` for configuration and migration notes;
out-of-store dotfiles must be restored separately when rolling back NixOS.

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

Pins are grouped as `channels` (nixpkgs), `core`, `desktop` and `ai`, so a group
name works anywhere a pin name does (`tack look desktop`, `tack update ai`).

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

## Antigravity CLI

The shared AI bundle installs Google Antigravity CLI alongside Claude Code and
Codex. Run `agy` to start its interactive terminal interface and sign in.

The pinned binary and upstream checksum live in
`modules/features/ai/antigravity.nix`. Nix patches the Linux executable and supplies
Bubblewrap and ripgrep. Automatic updates are disabled; update the version, release
URL, and hash in that module and rebuild NixOS to upgrade. The release manifest has
all three for the current version:

```bash
curl -s https://antigravity-cli-auto-updater-974169037036.us-central1.run.app/manifests/linux_amd64.json
nix hash convert --hash-algo sha512 --to sri <sha512 from the manifest>
```

Claude Code and Codex are pinned with tack instead (the `ai` group), so
`tack update ai` bumps them.

## Herdr Desktop and Core

The terminal stack installs Herdr Desktop (`herdr-app`) and its runtime
(`herdr-core`, also available as `hc`). The legacy Herdr TUI is no longer installed.
Launch **Herdr Desktop** from the application menu after rebuilding, or run:

```bash
herdr-app
hc server status
```

The pinned release packages live in `packages/herdr-app.nix` and
`packages/herdr-core.nix`. Build or launch them separately:

```bash
nix build .#herdr-app .#herdr-core
nix run .#herdr-app
```

Desktop's wrapper supplies Core and its native libraries on NixOS. Nix owns
both binaries: update their versions and hashes and rebuild to upgrade. The
desktop icon is installed separately from the executable so the app does not
enable its standalone self-updater; Core recognizes its Nix installation.

Desktop preferences live in `~/.config/herdr-app`; Core's optional configuration
is `~/.config/herdr-core/config.toml`. Home Manager links Desktop's `settings.json`,
`keys.json`, and `themes/catppuccin-mocha.json` out of the store to
`~/dotfiles/herdr-app/`. Settings select Catppuccin Mocha from the
[community Desktop theme](https://github.com/suree33/herdr-app). Generated assets
and session state stay in `~/.config/herdr-app`.

The Home Manager user service `herdr-notifications` forwards new Desktop agent
completion, attention, and error events to the desktop notification service
(Noctalia in the Noctalia session). Initial snapshots and repeated status
reports do not replay old alerts. Herdr's own sounds are disabled in the linked
settings; Noctalia controls how desktop notifications appear.

Desktop is pinned to 0.1.16 and Core to 0.1.21. Desktop includes the fix for
reclaiming a terminal's size when selecting it after another device resized it.
Rebuild both machines and reopen Desktop to use the updated client.

Core 0.1.19 and newer preserve the original environment across updates and
restarts, fixing accidental `NO_COLOR` inheritance from an agent's command
environment ([upstream issue](https://github.com/herdrdev/herdr-core/issues/20)).
The first upgrade from an older Core can still inherit the updater's environment.
`~/dotfiles/zsh/.zshrc` also clears `NO_COLOR` in interactive Core shells. In an
already open shell, run `unset NO_COLOR` before reopening affected programs.

The former TUI configuration, sidebar icon font, and agent hooks have been removed.

## Monitoring

Hosts that import `monitoring` (currently `framework13`) run Grafana on
`127.0.0.1:3000`, backed by Prometheus and VictoriaMetrics. Grafana is not
started at boot; run `sudo systemctl start grafana` when you want it. Prometheus
and VictoriaMetrics still start at boot, so metrics keep being collected.

Grafana's `secret_key` is never stored in this repo or the Nix store. The config
points at a systemd credential, and systemd refuses to start `grafana.service`
until the encrypted credential exists. Until then, `nixos-rebuild switch` on that
host reports `grafana.service` as failed; everything else activates normally.

Provide it once per machine, from a shell logged in to Doppler:

```bash
# first time only: create the key in Doppler
doppler secrets set GRAFANA_SECRET_KEY "$(openssl rand -hex 32)"

sudo mkdir -p -m 0700 /etc/credstore.encrypted
printf %s "$(doppler secrets get GRAFANA_SECRET_KEY --plain)" \
  | sudo systemd-creds encrypt - /etc/credstore.encrypted/grafana-secret-key
sudo systemctl restart grafana
```

To check that the credential decrypts (and that its embedded name matches):

```bash
sudo systemd-creds decrypt /etc/credstore.encrypted/grafana-secret-key - >/dev/null && echo ok
```

Worth knowing:

- **Bound to this machine.** `systemd-creds` encrypts with the host key in
  `/var/lib/systemd/credential.secret` (and the TPM, when there is one), so a
  copied file is useless elsewhere. After a reinstall or TPM reset, run the
  commands above again.
- **Keep the names identical.** The credential name (`grafana-secret-key` in
  `modules/features/monitoring/grafana.nix`) is embedded in the encrypted file,
  and systemd refuses to decrypt it under a different name. `systemd-creds
  encrypt` takes the name from the output file name, which is why the two match.
- **Rebuilds before setup.** Until the credential exists, `nixos-rebuild switch`
  on that host exits non-zero, reporting `grafana.service` as failed. The rest of
  the system activates and boots normally.
- **Rotating the key.** Replacing it makes anything Grafana already encrypted in
  its database (datasource passwords, API tokens) unreadable. The provisioned
  datasources here hold no credentials, so this only matters if you add some.

## Voice dictation

Voxtype is installed from the pinned `nixpkgs-unstable` input and runs as the
Home Manager user service `voxtype`. Its configuration is linked out of the
store to `~/dotfiles/voxtype/config.toml`.
The package enables Vulkan GPU acceleration; the dictation config enables
short-recording context optimization for lower latency. This optimization can
affect recognition accuracy; set `whisper.context_window_optimization = false`
to retain full-context decoding while keeping GPU acceleration.

In Niri, **Super+Ctrl+V** starts recording; press it again to stop, transcribe
offline with the English `base.en` model, and insert the result at the cursor.
Voxtype types into the focused application, with clipboard fallback if
typing fails. A 300 ms delay allows shortcut modifiers to release first.
Niri is pinned to upstream revision `9955d92`, which includes the virtual-input
rewrite and subsequent fcitx5/wtype fixes. After rebuilding, log out and back
in before using automatic typing; a system switch does not replace the
running compositor. `niri msg version` compares the live compositor and CLI.
Recording is capped at 60 seconds. Noctalia shows recording and processing
notifications, including when the transcription completes.
The existing Super+V floating-window bindings are unchanged.

Models live in `~/.local/share/voxtype/models`. On a fresh installation, download
the configured model with `voxtype setup --download --model base.en` before
starting the service. To cancel a recording, run `voxtype record cancel`.

## Terminal Browser

Browser-enabled modes install `terminal-browser` from the pinned Linux release in
`packages/terminal-browser.nix`. Launch it in a terminal with Kitty graphics
support, such as Kitty or Ghostty:

```bash
terminal-browser open https://example.com
```

Build it separately with `nix build .#terminal-browser`. Update the version, URL,
and SHA-256 hash in the package and rebuild NixOS to upgrade it.

## Moshi Hook

The terminal stack includes the Moshi SSH/Mosh client's companion hook, pinned
in `packages/moshi-hook.nix`. Home Manager runs `moshi-hook.service` as a user
service. Settings use an out-of-store link from `~/.config/moshi/config.toml`
to `~/dotfiles/moshi/config.toml`, with self-updates disabled so Nix manages
the binary version. Only the settings file is linked; pairing and other runtime
files stay local to the host.

After rebuilding, pair with the token from Moshi's Settings → Hooks:

```bash
moshi-hook pair --token '<token from Moshi>'
moshi-hook doctor
```

Every rebuild reinstalls the hooks for Claude Code, Codex, OpenCode and agy, because
they store the Nix path of the current build. To cover another agent, add it to
`agentTargets` in `modules/features/terminal/moshi.nix`.

Restart existing agent sessions after installing hooks. Use
`moshi-hook set --first-run` to choose discovery and usage collection settings.
Build the package separately with `nix build .#moshi-hook`.

## Dev Environment

Available dev shells on `x86_64-linux`:

- `default`, `go`, `rust`, `python`, `web`, `docs`, `nix`, `proto`, `full`

Example:

```bash
nix develop .#full
```

Hosts can install these tools permanently through `permanentDevShells` in
`modules/hosts/toggles.nix`. Enabled profiles include a C compiler, development
outputs, and pkg-config search paths. The `rust`, `python`, and `full` profiles
also configure the native runtime libraries used by the development shells.
The `rust` and `full` profiles include Wayland headers and libraries, the
`wayland-scanner` tool, and protocol XML files, with pkg-config paths available
in both development shells and the permanent host environment.
The Rust toolchain includes the `wasm32-unknown-unknown` target for browser
WebAssembly, plus `wasm-pack` and `wasm-bindgen-cli`. These are also installed
globally on hosts with the permanent `rust` or `full` profile enabled. Projects
still declare `wasm-bindgen` as a Cargo dependency; `wasm-pack` obtains the
matching bindings generator when its version differs from the global CLI.

After rebuilding, start a new shell (or run `exec zsh`) before running project
commands such as `just test-rust` without a development shell. Shell startup
restores the pkg-config and native library paths even inside an older Herdr or
tmux session. Custom paths are preserved, and explicit Nix development shells
keep their own environment.

CI workflow lives in `.github/workflows/eval.yml` and runs lint/eval/critical
builds.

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
├── .github/workflows/
└── docs/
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
