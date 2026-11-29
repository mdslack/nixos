_: {
  flake.meta.hostModes = {
    minimal = [
      "minimal"
    ];
    cosmic = [
      "minimal"
      "bundle-desktop-cosmic"
    ];
    gnome = [
      "minimal"
      "bundle-desktop-gnome"
    ];
    kde = [
      "minimal"
      "bundle-desktop-kde"
    ];
    hyprland = [
      "minimal"
      "bundle-wm-hyprland"
    ];
    hyprland-noctalia = [
      "minimal"
      "bundle-wm-hyprland"
      "bundle-session-noctalia"
    ];
    niri = [
      "minimal"
      "bundle-wm-niri"
    ];
    niri-bootstrap = [
      "bootstrap"
      "bundle-wm-niri-bootstrap"
    ];
    niri-noctalia = [
      "minimal"
      "bundle-wm-niri"
      "bundle-session-noctalia"
    ];
    umbriel-noctalia = [
      "minimal"
      "bundle-wm-umbriel"
      "bundle-session-noctalia"
      "bundle-session-noctalia-greeter"
    ];
  };
}
