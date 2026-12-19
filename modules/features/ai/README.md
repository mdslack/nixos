# AI Tools

The AI feature installs Claude Code, Codex and Google Antigravity CLI.

Claude Code and Codex are pinned with tack (the `ai` group), so
`tack update ai` bumps them.

## Antigravity CLI

Run `agy` to start its interactive terminal interface and sign in.

The pinned binary and upstream checksum live in `antigravity.nix`. Nix patches
the Linux executable and supplies Bubblewrap and ripgrep. Automatic updates are
disabled; to upgrade, update the version, release URL, and hash in that module
and rebuild. The release manifest has all three for the current version:

```bash
curl -s https://antigravity-cli-auto-updater-974169037036.us-central1.run.app/manifests/linux_amd64.json
nix hash convert --hash-algo sha512 --to sri <sha512 from the manifest>
```
