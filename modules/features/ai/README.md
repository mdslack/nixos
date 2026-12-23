# AI Tools

The AI feature installs Claude Code, Codex and Google Antigravity CLI.

All three are pinned with tack (the `ai` group), so `tack update ai` bumps
them; rebuild to install.

## Antigravity CLI

Run `agy` to start its interactive terminal interface and sign in.

Nix patches the Linux executable and supplies Bubblewrap and ripgrep.
Automatic updates are disabled, so new versions come through tack.

agy's download path carries a build id (`1.6.3-6436761342181376`), so the
`agy` pin takes its tag from the manifest agy's own auto-updater polls:

```bash
curl -s https://antigravity-cli-auto-updater-974169037036.us-central1.run.app/manifests/linux_amd64.json
```

The locked version is the whole `<version>-<buildid>` segment;
`antigravity.nix` strips the build id for the package version. The manifest is
undocumented, so if `tack look ai` starts failing on `agy`, check that URL
first.
