{ config, ... }:
{
  flake.modules.nixos.base =
    { pkgs, ... }:
    {
      imports = [
        config.flake.modules.nixos.development-tools
        config.flake.modules.nixos.tack
      ];

      nix.settings.experimental-features = [
        "nix-command"
        "flakes"
      ];
      nixpkgs.config.allowUnfree = true;

      time.timeZone = "Asia/Taipei";
      # time.timeZone = "America/Chicago";
      i18n.defaultLocale = "en_US.UTF-8";

      security.polkit.enable = true;
      security.sudo.wheelNeedsPassword = true;

      services.dbus.enable = true;
      services.gvfs.enable = true;

      environment.systemPackages = with pkgs; [
        git
        git-annex
        git-lfs
        gh
        jujutsu
        lazygit
        openssh
        curl
        wget
        btop
        bat
        ripgrep
        fd
        fzf
        jq
        just
        tmux
      ];

      system.stateVersion = "25.11";
    };

  flake.modules.homeManager.base = {
    home.stateVersion = "25.11";
    home.enableNixpkgsReleaseCheck = false;

    # The git-annex package autostarts its assistant, which fails at login when no
    # repositories are configured for it. Hide the entry; the CLI is unaffected.
    xdg.configFile."autostart/git-annex.desktop".text = ''
      [Desktop Entry]
      Type=Application
      Name=Git Annex Assistant
      Hidden=true
    '';
  };
}
