# NIXOS CONFIGURATION

{ config, pkgs, ... }:

{
  imports = [       
    ./hardware-configuration.nix
    ./rikka/default.nix
  ];

  # Bootloader, kernel, kernel parameters and kernel modules
  boot = {
    loader = {
      grub = {
        enable = true;
        device = "nodev";
        efiSupport = true;
        extraFiles."shell.efi" = "${pkgs.edk2-uefi-shell}/shell.efi";
        extraEntries = ''
          menuentry "EDK2 UEFI Shell" {
            chainloader /shell.efi
          }
          menuentry "UEFI Firmware Settings" {
            fwsetup
          }
        '';
        #extraInstallCommands = ''
        #  ${pkgs.sbctl}/bin/sbctl sign -s /boot/EFI/NixOS-boot/grubx64.efi
        #'';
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

  # Disabled light or something I dont want
  #services.udev.extraRules = ''
  # ACTION=="add", SUBSYSTEM=="leds", KERNEL=="platform::micmute|platform::mute", ATTR{trigger}="none", ATTR{brightness}="0"
  #  ACTION=="add", SUBSYSTEM=="leds", KERNEL=="input*::capslock|input*::numlock::input*scrolllock", ATTR{trigger}="none", ATTR{brightness}="0"
  #'';

  #environment.etc."libinput/local-overrides.quirks".text = ''
  #  [Disable TrackPoint Motion]
  #  MatchName=*TrackPoint*
  # AttrEventCode=-REL_X;-REL_Y
  #'';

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
 
  # DONT CHANGE THIS UNLESS YOU KNOW WHAT WILL DO!
  system.stateVersion = "26.11"; # Did you read the comment?

}
