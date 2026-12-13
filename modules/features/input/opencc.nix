_: {
  # OpenCC: Simplified/Traditional Chinese conversion CLI, e.g.
  #   echo 软件 | opencc -c s2twp   # -> 軟體
  flake.modules.nixos.input-opencc =
    { pkgs, ... }:
    {
      environment.systemPackages = [ pkgs.opencc ];
    };
}
