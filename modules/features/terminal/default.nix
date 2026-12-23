{ config, ... }:
{
  flake.modules.nixos.terminal = {
    imports = [
      config.flake.modules.nixos.terminal-fonts
      config.flake.modules.nixos.terminal-alacritty
      config.flake.modules.nixos.terminal-ghostty
      config.flake.modules.nixos.terminal-herdr-desktop
      config.flake.modules.nixos.terminal-kitty
      config.flake.modules.nixos.terminal-rex
    ];
  };

  flake.modules.homeManager.terminal = {
    imports = [
      config.flake.modules.homeManager.terminal-alacritty
      config.flake.modules.homeManager.terminal-ghostty
      config.flake.modules.homeManager.terminal-herdr-desktop
      config.flake.modules.homeManager.terminal-kitty
      config.flake.modules.homeManager.terminal-moshi
      config.flake.modules.homeManager.terminal-rex
    ];
  };
}
