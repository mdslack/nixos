# Wooting Background Service: the companion daemon Wootility talks to (tray app).
# Not in nixpkgs; upstream only ships an AppImage. The AppImage is pinned with tack
# (`wooting-bg-service` in .tack/pins.toml); `tack update wooting-bg-service` bumps it.
{
  lib,
  appimageTools,
  src,
  version,
}:
let
  pname = "wooting-bg-service";

  contents = appimageTools.extract { inherit pname version src; };
in
appimageTools.wrapType2 {
  inherit pname version src;

  extraInstallCommands = ''
    install -Dm644 "${contents}/Wooting Background Service.desktop" \
      $out/share/applications/${pname}.desktop
    substituteInPlace $out/share/applications/${pname}.desktop \
      --replace-fail "Categories=" "Categories=Utility;"
    cp -r ${contents}/usr/share/icons $out/share/
  '';

  meta = {
    description = "Wooting Background Service for Wootility";
    homepage = "https://wooting.io/wootility";
    license = lib.licenses.unfree;
    sourceProvenance = [ lib.sourceTypes.binaryNativeCode ];
    platforms = [ "x86_64-linux" ];
    mainProgram = pname;
  };
}
