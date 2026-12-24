{ inputs, ... }:
let
  # Pinned with tack (`sculta` in .tack/pins.toml); `tack update sculta` bumps it.
  inherit ((builtins.fromJSON (builtins.readFile ../../../.tack/pins.lock.json)).sculta) version;

  mkSculta =
    pkgs:
    pkgs.stdenv.mkDerivation {
      pname = "sculta";
      inherit version;
      # A tack `fixed` pin evaluates to the downloaded tarball.
      src = inputs.sculta;

      # Static musl binaries: nothing to patch or strip.
      dontUnpack = true;
      dontStrip = true;

      installPhase = ''
        runHook preInstall
        mkdir -p build
        tar -xzf $src -C build
        install -Dm755 build/sculta $out/bin/sculta
        install -Dm755 build/sculta-mcp $out/bin/sculta-mcp
        runHook postInstall
      '';

      meta = {
        description = "Headless pure-Rust 3D modeling engine for AI agents (CLI and MCP server)";
        homepage = "https://github.com/wrong-nebula/sculta";
        license = pkgs.lib.licenses.gpl3Plus;
        platforms = [ "x86_64-linux" ];
        mainProgram = "sculta";
      };
    };
in
{
  flake.modules.nixos.ai-sculta =
    { pkgs, ... }:
    {
      environment.systemPackages = [ (mkSculta pkgs) ];
    };
}
