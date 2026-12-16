{ pkgs, ... }:

{
  hardware = {
    graphics = {
      enable = true;
      enable32Bit = true;
      extraPackages = with pkgs; [
        intel-media-driver
        intel-vaapi-driver
      ];
    };

    intel-gpu-tools.enable = true;

    enableRedistributableFirmware = true;
  };

  environment.sessionVariables = {
    LIBVA_DRIVER_NAME = "iHD";
  };

  boot.kernelParams = [ "i915.enable_guc=2" ];
  
  environment.systemPackages = with pkgs; [
    libva
    libva-utils
    powertop
    pciutils
  ];
}
