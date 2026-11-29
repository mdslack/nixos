_: {
  flake.modules.nixos.media-video =
    { pkgs, pkgsUnstable, ... }:
    {
      environment.systemPackages = [
        pkgs.kdePackages.kdenlive
        # nixos-26.05's deno (pulled in by yt-dlp) fails to build its rusty-v8
        # dependency and isn't cached; unstable's mpv/yt-dlp/deno are.
        pkgsUnstable.mpv
      ];
    };
}
