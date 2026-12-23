{ inputs, ... }:
{
  # Rex Rune: unofficial native Linux client for Rex (desktop app only; it
  # never starts the server).
  flake.modules.nixos.terminal-rex =
    { pkgs, ... }:
    let
      system = pkgs.stdenv.hostPlatform.system;
    in
    {
      environment.systemPackages = [ inputs.rex-rune.packages.${system}.default ];

      # Rex's ssh guard: stops TERM=xterm-rex from reaching hosts without the
      # terminfo entry. Included from the system ssh_config, as upstream's NixOS
      # module does, so home-manager doesn't have to own ~/.ssh/config.
      programs.ssh.extraConfig = ''
        Include ${inputs.rex.packages.${system}.rex}/share/rex/ssh_config.d/50-rex.conf
      '';
    };

  # Rex server: a personal server as a systemd user service named `rex`, plus
  # the rex CLI and its xterm-rex terminfo entry. The server stops at logout
  # unless lingering is on (`loginctl enable-linger`).
  flake.modules.homeManager.terminal-rex = {
    imports = [ inputs.rex.homeManagerModules.default ];

    services.rex.enable = true;
    # The guard is included system-wide in the NixOS module above.
    programs.rex.sshGuard = false;
  };
}
