{ lib, ... }:

let
  leds = [ "platform::micmute" "platform::mute" ];
  ledMatch = lib.concatStringsSep "|" leds;

  ledOff = lib.concatMapStringsSep "\n" (l: ''
    echo 0 > /sys/class/leds/${l}/brightness
  '') leds;
in
{
  services.udev.extraRules = ''
    ACTION=="add", SUBSYSTEM=="leds", KERNEL=="${ledMatch}", ATTR{trigger}="none", ATTR{brightness}="0"
  '';

  systemd.services.led = {
    description = "turn off light";
    wantedBy = [ "multi-user.target" ];
    serviceConfig.Type = "oneshot";
    script = ledOff;
  };

  environment.etc."libinput/local-overrides.quirks".text = ''
    [Disable TrackPoint Motion]
    MatchName=*TrackPoint*
    AttrEventCode=-REL_X;-REL_Y
  '';
}
