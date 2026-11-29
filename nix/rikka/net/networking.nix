{ ... }:

{
  networking.networkmanager.enable = true;
  networking.modemmanager.enable = false;

  networking.firewall = {
    enable = true;
    allowedTCPPorts = [];
    allowedUDPPortRanges = [];
    trustedInterfaces = [ "virbr0" ];
  };
}
