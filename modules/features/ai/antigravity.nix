{ inputs, ... }:
let
  # Pinned with tack (`agy` in .tack/pins.toml); `tack update agy` bumps it.
  # The locked version is "<version>-<buildid>"; keep only the version.
  version = builtins.head (
    builtins.split "-" (builtins.fromJSON (builtins.readFile ../../../.tack/pins.lock.json)).agy.version
  );

  mkAntigravity =
    pkgs:
    pkgs.stdenv.mkDerivation {
      pname = "antigravity-cli";
      inherit version;
      # A tack `fixed` pin evaluates to the downloaded tarball.
      src = inputs.agy;

      dontUnpack = true;
      dontStrip = true;
      nativeBuildInputs = [
        pkgs.autoPatchelfHook
        pkgs.makeBinaryWrapper
      ];

      installPhase = ''
        runHook preInstall
        tar -xzf $src
        install -Dm755 antigravity $out/bin/agy
        runHook postInstall
      '';

      postFixup = ''
        wrapProgram $out/bin/agy \
          --set AGY_CLI_DISABLE_AUTO_UPDATE 1 \
          --prefix PATH : ${
            pkgs.lib.makeBinPath [
              pkgs.bubblewrap
              pkgs.ripgrep
            ]
          }
      '';

      meta = {
        description = "Google Antigravity's coding agent for the terminal";
        homepage = "https://antigravity.google/docs/getting-started?tab=cli";
        license = pkgs.lib.licenses.unfree;
        platforms = [ "x86_64-linux" ];
        mainProgram = "agy";
      };
    };
in
{
  flake.modules.nixos.ai-antigravity =
    { pkgs, ... }:
    {
      environment.systemPackages = [ (mkAntigravity pkgs) ];
    };
}
