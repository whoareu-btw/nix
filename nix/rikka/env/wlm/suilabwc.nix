{ pkgs, ... }:

let
  customWaylandScript = pkgs.writeShellScript "start-suilabwc" ''
    if [ -f "$HOME/.nix-profile/etc/profile.d/hm-session-vars.sh" ]; then
      . "$HOME/.nix-profile/etc/profile.d/hm-session-vars.sh"
    fi

    exec ${pkgs.labwc}/bin/labwc
  '';

  customWaylandSession = (pkgs.writeTextDir "/share/wayland-sessions/suilabwc.desktop" ''
    [Desktop Entry]
    Name=Suilabwc
    Comment=Kyou mo kawaii
    Exec=${customWaylandScript}
    Type=Application
  '') // { providedSessions = [ "suilabwc" ]; };
in
{
  services.displayManager.sessionPackages = [ customWaylandSession ];
}

