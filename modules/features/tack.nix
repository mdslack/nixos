{ inputs, ... }:
{
  # Inputs for this flake are pinned with tack (.tack/pins.toml). Install it on
  # every system, including bootstrap modes, so pins can be updated from first boot.
  flake.modules.nixos.tack =
    { pkgs, ... }:
    let
      upstream = inputs.tack.packages.${pkgs.stdenv.hostPlatform.system}.default;
    in
    {
      # tack queries the GitHub API for every pin and quickly hits the anonymous
      # rate limit. Borrow the GitHub CLI's token per invocation when none is set,
      # rather than exporting it into every shell.
      environment.systemPackages = [
        (pkgs.symlinkJoin {
          name = "tack-${upstream.version}";
          paths = [ upstream ];
          nativeBuildInputs = [ pkgs.makeWrapper ];
          postBuild = ''
            wrapProgram $out/bin/tack --run '
              if [ -z "''${GH_TOKEN:-}''${GITHUB_TOKEN:-}" ] && command -v gh >/dev/null; then
                GH_TOKEN="$(gh auth token 2>/dev/null || true)"
                [ -n "$GH_TOKEN" ] && export GH_TOKEN
              fi
            '
          '';
          inherit (upstream) meta;
        })
      ];

      nix.settings = {
        extra-substituters = [ "https://cache.manic.systems" ];
        extra-trusted-public-keys = [
          "cache.manic.systems-1:s6OZanN8Us8vRi0jVivP3qlMn0cYHBjBALKrNe5nH8s="
        ];
      };
    };
}
