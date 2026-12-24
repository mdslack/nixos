{ inputs, ... }:
{
  # Hermes Desktop from upstream's flake (`hermes-agent` in .tack/pins.toml),
  # remote-only: it runs Hermes on a host over SSH and never on this machine.
  # The `hermes` CLI is left off PATH, and the gateway and backend services
  # (services.hermes-agent) stay off.
  flake.modules.homeManager.ai-hermes =
    { config, pkgs, ... }:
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
    in
    {
      imports = [ inputs.hermes-agent.homeManagerModules.default ];

      programs.hermes-agent.desktop = {
        enable = true;
        package = agent.hermesDesktop.override { installStampFile = lightStamp; };
      };
    };
}
