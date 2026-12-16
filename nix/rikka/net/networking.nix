{ ... }:

{
  networking = {
    networkmanager.enable = true;
    modemmanager.enable = false;
  };

  networking.firewall = {
    enable = true;
    allowedTCPPorts = [];
    allowedUDPPortRanges = [];
    trustedInterfaces = [ "virbr0" ];
  };
}
