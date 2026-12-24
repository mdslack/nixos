{ inputs, ... }:
{
  # Hermes Desktop from upstream's flake (`hermes-agent` in .tack/pins.toml),
  # remote-only: it runs Hermes on a host over SSH and never on this machine.
  # The `hermes` CLI is left off PATH, and the gateway and backend services
  # (services.hermes-agent) stay off.
  flake.modules.homeManager.ai-hermes =
    {
      config,
      lib,
      pkgs,
      ...
    }:
    let
      agent = config.programs.hermes-agent.package;
      # Upstream's Nix build always stamps the app as `bootstrap`, which keeps
      # a local backend warm for the "This device" entry even when an SSH
      # connection is primary. The `light` payload is upstream's remote-only
      # variant: every local backend start fails with "Hermes Light is
      # remote-only" instead of spawning `hermes gateway run` here.
      lightStamp = pkgs.runCommand "hermes-install-stamp-light.json" { } ''
        ${pkgs.jq}/bin/jq '.payload = "light"' ${agent.installStampFile} > $out
      '';

      # Light's first-run screen offers only a gateway URL, not SSH, so the
      # app is seeded with the SSH connection as primary; startup then
      # connects to it and skips first run. `host` is the ~/.ssh/config alias.
      # The app rewrites this file (revision, sign-ins, edits made in
      # Settings, by temp file + rename), so it is copied, never linked, and
      # only when missing or still the app's untouched default (just the local
      # entry), which it writes if launched before the first activation.
      # `importedFrom` marks the app's userData directories (HermesLight for
      # the light build) as already merged, so their empty defaults can't
      # override primary or launchMode.
      hermesHome = "${config.home.homeDirectory}/.hermes";
      seededConnections = pkgs.writeText "hermes-gateway-connections.json" (
        builtins.toJSON {
          version = 2;
          primary = "hermes";
          launchMode = "primary";
          lastUsed = "hermes";
          connections = [
            {
              id = "local";
              kind = "local";
              label = "This device";
            }
            {
              id = "hermes";
              kind = "ssh";
              label = "Hermes";
              host = "hermes";
              user = "hermes";
            }
          ];
          revision = 1;
          importedFrom = {
            "${config.xdg.configHome}/HermesLight".at = 0;
            "${config.xdg.configHome}/Hermes".at = 0;
          };
        }
      );
    in
    {
      imports = [ inputs.hermes-agent.homeManagerModules.default ];

      programs.hermes-agent.desktop = {
        enable = true;
        package = agent.hermesDesktop.override { installStampFile = lightStamp; };
      };

      home.activation.seedHermesDesktopConnections = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
        target=${lib.escapeShellArg "${hermesHome}/gateway-connections.json"}
        if [ ! -e "$target" ] || ${pkgs.jq}/bin/jq -e \
          '.primary == "local" and ([.connections[]?.id] == ["local"])' \
          "$target" >/dev/null 2>&1; then
          run mkdir -p ${lib.escapeShellArg hermesHome}
          run install -m 0600 ${seededConnections} "$target"
        fi
      '';
    };
}
