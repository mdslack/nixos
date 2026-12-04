{ inputs, lib, ... }:
{
  # Wooting keyboards: udev rules (TAG+="uaccess" on vendor 31e3 hidraw/usb) so the
  # logged-in user can configure the keyboard without root, plus the Wootility app.
  # The rules also let the browser version at https://wootility.io reach the
  # keyboard over WebHID (Chromium-based browsers such as Brave).
  flake.modules.nixos.input-wooting =
    { pkgs, ... }:
    let
      bgService = pkgs.callPackage ../../../packages/wooting-bg-service.nix {
        # A tack `fixed` pin evaluates to the downloaded file; its version is in the lock.
        src = inputs.wooting-bg-service;
        inherit ((lib.importJSON ../../../.tack/pins.lock.json).wooting-bg-service) version;
      };
    in
    {
      hardware.wooting.enable = true;

      environment.systemPackages = [ bgService ];

      # Wootility's background service, started with the graphical session (it
      # shows a tray icon). `systemctl --user status wooting-bg-service`.
      systemd.user.services.wooting-bg-service = {
        description = "Wooting Background Service";
        partOf = [ "graphical-session.target" ];
        after = [ "graphical-session.target" ];
        wantedBy = [ "graphical-session.target" ];
        environment.DESKTOPINTEGRATION = "false";
        serviceConfig = {
          ExecStart = "${bgService}/bin/wooting-bg-service";
          Restart = "on-failure";
          RestartSec = 5;
        };
      };
    };
}
