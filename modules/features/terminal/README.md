# Terminal Stack

## Herdr Desktop and Core

The terminal stack installs Herdr Desktop (`herdr-app`) and its runtime
(`herdr-core`, also available as `hc`). Launch **Herdr Desktop** from the
application menu, or run:

```bash
herdr-app
hc server status
```

The pinned releases live in `packages/herdr-app.nix` and
`packages/herdr-core.nix`; update their versions and hashes and rebuild to
upgrade. Build or launch them separately with:

```bash
nix build .#herdr-app .#herdr-core
nix run .#herdr-app
```

Desktop's wrapper supplies Core and its native libraries on NixOS. The desktop
icon is installed separately from the executable so the app does not enable its
standalone self-updater; Core recognizes its Nix installation.

Desktop preferences live in `~/.config/herdr-app`; Core's optional configuration
is `~/.config/herdr-core/config.toml`. Home Manager links Desktop's
`settings.json`, `keys.json`, and `themes/catppuccin-mocha.json` out of the store
to `~/dotfiles/herdr-app/`. The theme is Catppuccin Mocha from the
[community Desktop theme](https://github.com/suree33/herdr-app). Generated assets
and session state stay in `~/.config/herdr-app`.

The Home Manager user service `herdr-notifications` (`herdr-notifications.py`)
forwards new Desktop agent completion, attention, and error events to the
desktop notification service (Noctalia in the Noctalia session). Initial
snapshots and repeated status reports do not replay old alerts. Herdr's own
sounds are disabled in the linked settings.

If a Core shell has inherited `NO_COLOR` from an agent's environment
([upstream issue](https://github.com/herdrdev/herdr-core/issues/20)),
`~/dotfiles/zsh/.zshrc` clears it in interactive Core shells; in an already open
shell, run `unset NO_COLOR` before reopening affected programs.

## Moshi Hook

The companion hook for the Moshi SSH/Mosh client is pinned in
`packages/moshi-hook.nix` and runs as the Home Manager user service
`moshi-hook.service`. `~/.config/moshi/config.toml` is an out-of-store link to
`~/dotfiles/moshi/config.toml`, with self-updates disabled so Nix manages the
binary version. Only the settings file is linked; pairing and other runtime
files stay local to the host.

After rebuilding, pair with the token from Moshi's Settings → Hooks:

```bash
moshi-hook pair --token '<token from Moshi>'
moshi-hook doctor
```

Every rebuild reinstalls the hooks for Claude Code, Codex, OpenCode and agy,
because they store the Nix path of the current build. To cover another agent,
add it to `agentTargets` in `moshi.nix`. Restart existing agent sessions after
installing hooks. Use `moshi-hook set --first-run` to choose discovery and usage
collection settings. Build the package separately with `nix build .#moshi-hook`.
