{ config, ... }:
{
  flake.modules.nixos.media = {
    imports = [
      config.flake.modules.nixos.media-audio
      config.flake.modules.nixos.media-graphics
      config.flake.modules.nixos.media-publishing
      config.flake.modules.nixos.media-recording
      config.flake.modules.nixos.media-spotify
      config.flake.modules.nixos.media-video
    ];
  };

  flake.modules.homeManager.media = {
    imports = [
      config.flake.modules.homeManager.media-audio
    ];
  };

  flake.modules.nixos.media-graphics =
    { pkgs, pkgsUnstable, ... }:
    {
      environment.systemPackages =
        (with pkgs; [
          imagemagick
          librsvg
          gimp
          loupe
          inkscape
          krita
          zathura
          freecad
        ])
        ++ [ pkgsUnstable.blender ];
    };
}
