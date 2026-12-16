# NIXOS CONFIGURATION

{ lib, config, pkgs, ... }:

{
  imports = [       
    ./hardware-configuration.nix
    ./rikka/default.nix
  ];

  # Bootloader and some boot stuff
  boot = {
    loader = {
      limine = {
        enable = true;
        efiSupport = true;
        secureBoot = {
          enable = true;
          autoGenerateKeys = true;
          autoEnrollKeys.enable = true;
          signAdditionalFiles.enable = true;
        };

        additionalFiles = {
          "efi/edk2-shell/shell.efi" = "${pkgs.edk2-uefi-shell}/shell.efi";
        };

        extraEntries = ''
          /EDK2 UEFI Shell
          protocol: efi
          path: boot():/efi/edk2-shell/shell.efi
        '';

        style = {
          wallpapers = lib.mkForce [ ];
          backdrop = "000000";
          interface = {
            brandingColor = "ffffff";
            helpColor = "ffffff";
            helpColorBright = "ffffff";
          };
          graphicalTerminal = {
            background = "000000";
            foreground = "ffffff";
            brightBackground = "ffffff";
            brightForeground = "000000";
            palette = "000000;cccccc;ffffff;cccccc;cccccc;cccccc;cccccc;ffffff";
            brightPalette = "555555;ffffff;ffffff;ffffff;ffffff;ffffff;ffffff;ffffff";
          };
        };
      };

      efi.canTouchEfiVariables = true;
    };

    tmp.cleanOnBoot = true;
  };
  
  #services.fwupd.enable = true;

  environment.systemPackages = with pkgs; [
    efibootmgr
    mokutil
    findutils
    sbsigntool
    sbctl
  ];

  # Nix settings and Nix config
  nix.settings.experimental-features = [ "nix-command" "flakes" ];

  nixpkgs.config.allowUnfree = true;

  # GPG 
  programs.gnupg.agent = {
    enable = true;
  };
  
  # Locale
  i18n.defaultLocale = "en_US.UTF-8";

  # system.copySystemConfiguration = true; # can't be use along side flake

  system.nixos.tags = [ "linux-${config.boot.kernelPackages.kernel.modDirVersion}" ];

  # FUUUUUUCCKKKKKK!!
  systemd.services."home-manager-haru".environment.GIO_USE_VFS = "local";
 
  # DONT CHANGE THIS UNLESS YOU KNOW WHAT WILL DO!
  system.stateVersion = "26.11"; # Did you read the comment?

}
