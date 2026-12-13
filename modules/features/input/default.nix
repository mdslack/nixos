{ config, ... }:
{
  flake.modules.nixos.input = {
    imports = [
      config.flake.modules.nixos.input-fcitx5
      config.flake.modules.nixos.input-opencc
      config.flake.modules.nixos.input-pipewire
      config.flake.modules.nixos.input-wooting
    ];
  };

  flake.modules.homeManager.input = {
    imports = [
      config.flake.modules.homeManager.input-fcitx5
      config.flake.modules.homeManager.input-voxtype
    ];
  };
}
