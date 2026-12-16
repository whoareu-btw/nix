{ pkgs, ... }:

{
  services.displayManager.ly.enable = true;
  
  programs = {
    labwc.enable = true;
  };

  environment.systemPackages = with pkgs; [
    wl-mirror
    wlr-randr
    swaybg
    swayidle
    swaylock
    hyprpicker
    wf-recorder
    wl-clipboard
    cliphist
    grim
    slurp
    nwg-look
  ];
}
