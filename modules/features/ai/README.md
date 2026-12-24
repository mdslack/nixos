# AI Tools

The AI feature installs Claude Code, Codex, Google Antigravity CLI, Sculta and
Hermes Desktop.

All of them are pinned with tack (the `ai` group), so `tack update ai` bumps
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

## Sculta

[Sculta](https://github.com/wrong-nebula/sculta) is a headless 3D modeling
engine for agents. `sculta.nix` installs the static musl release, which ships
the `sculta` CLI and the `sculta-mcp` MCP server; upstream's flake builds from
source and has no binary cache, so the pin uses the release tarball instead.

```bash
sculta doctor
sculta spec          # the modeling language reference
```

`sculta-mcp` is a stdio MCP server; register it with an agent's MCP
configuration. Set `SCULTA_MCP_ROOT` to restrict the files it can reach
(unset, it is unrestricted).

## Hermes Desktop

`hermes.nix` imports the Home Manager module from upstream's flake and enables
only `programs.hermes-agent.desktop` (Hermes Desktop, an Electron app, with an
application menu launcher named **Hermes**). The `hermes` CLI is not on PATH,
and the gateway and backend services (`services.hermes-agent`) are off.

The app is meant to run Hermes on a remote host over SSH. In its settings, add
a connection of type **SSH** (`user@host` or a `~/.ssh/config` alias) and make
it the primary; the app then launches Hermes there and tunnels to it. SSH must work non-interactively (ssh-agent or an
`IdentityFile`), and the first host key seen is pinned. Set the Hermes path
field if the remote binary isn't auto-detected (for example a Nix store path).

`hermes.nix` builds the app as upstream's remote-only **light** variant by
overriding the `payload` of its install stamp (upstream's Nix build always
stamps `bootstrap`). A bootstrap build keeps a local backend running for the
**This device** entry even with an SSH primary, and restarts it if stopped.
The light build hides that entry and refuses every local start ("Hermes
Light is remote-only"). The override isn't an upstream option, so after a
Hermes update check that **This device** hasn't come back and that
`pgrep -af 'gateway run'` prints nothing while the app is open.

Light's first-run screen offers only a gateway URL, not SSH, so Home Manager
seeds `~/.hermes/gateway-connections.json` with the SSH connection (host alias
`hermes`, user `hermes`) as primary when the file is missing or is still the
app's untouched default (only **This device**, which it writes if it was
launched before the rebuild). The app then connects straight to the host and
skips first run. Once the file holds anything else, the app owns it (it is
copied, not linked, because the app saves by temp file and rename), so
changes made in Settings stick and later edits to the seed in `hermes.nix`
don't reach it. Each machine must be able to run `ssh -l hermes hermes`
without a prompt from the desktop session (the `hermes` alias resolves and
the session's SSH agent holds the key).

The pin is built from source (upstream has no binary cache), so the first
build after `tack update` takes a while. Its tag template is `v1.{version}`
because upstream's older date tags (`v2026.9.24`) sort above the semver
releases; change it to `v2.{version}` when Hermes 2 ships.
