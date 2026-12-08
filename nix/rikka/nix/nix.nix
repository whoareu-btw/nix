{ ... }:

{
  nix = {
    settings.auto-optimise-store = true;

    optimise = {
      automatic = true;
      dates = [ "weekly" ];
    };

    gc = {
      automatic = true;
      dates = "weekly";
      options = "--delete-older-than 14d";
    };
  };

  services.btrfs.autoScrub = {
    enable = true;
    interval = "monthly";
  };
}
