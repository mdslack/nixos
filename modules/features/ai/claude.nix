{ inputs, ... }:
let
  # Pinned with tack (`claude-code` in .tack/pins.toml); `tack update claude-code` bumps it.
  inherit ((builtins.fromJSON (builtins.readFile ../../../.tack/pins.lock.json)).claude-code) version;

  mkClaudeLatest =
    pkgs:
    pkgs.stdenv.mkDerivation {
      pname = "claude-code";
      inherit version;
      # A tack `fixed` pin evaluates to the downloaded file.
      src = inputs.claude-code;

      dontUnpack = true;
      # Bun's executable contains an embedded application that stripping can damage.
      dontStrip = true;
      nativeBuildInputs = [
        pkgs.autoPatchelfHook
        pkgs.makeBinaryWrapper
      ];
      buildInputs = [ pkgs.stdenv.cc.cc.lib ];

      installPhase = ''
        runHook preInstall
        install -Dm755 $src $out/bin/claude
        runHook postInstall
      '';

      postFixup = ''
        wrapProgram $out/bin/claude \
          --set DISABLE_AUTOUPDATER 1 \
          --set USE_BUILTIN_RIPGREP 0 \
          --prefix PATH : ${pkgs.lib.makeBinPath [ pkgs.ripgrep ]} \
          --unset DEV
      '';

      meta = {
        description = "Anthropic's coding agent for the terminal";
        homepage = "https://code.claude.com";
        license = pkgs.lib.licenses.unfree;
        platforms = [ "x86_64-linux" ];
        mainProgram = "claude";
      };
    };
in
{
  flake.modules.nixos.ai-claude =
    { pkgs, ... }:
    {
      environment.systemPackages = [
        (mkClaudeLatest pkgs)
      ];
    };
}
