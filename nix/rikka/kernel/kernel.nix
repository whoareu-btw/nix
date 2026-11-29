{ lib, pkgs, ... }:

let
  blocked = [
    # Nvidia
    "noveau" "nvidia" "nvidia_modest" "nvidia_drm" "nvidiafb"

    # Amd
    "amdgpu" "radeon"

    # Broadcom
    "b43" "b43legacy" "bcma" "ssb" "brcmsmac" "brcmfmac" "brcmutil" "wl"
    "tg3" "bnx2" "bnx2x" "bnxt_en" "btbcm"

    # Realtek
    "r8169" "r8168" "r8125" "r8152"
    "rtl8xxxu" "rtlwifi" "rtw88_core" "rtw88_pci" "rtw88_sub"
    "rtw89_core" "rtw89_pci" "btrtl"

    # Intel ME
    "mei_me" "mei" "mei_hdcp" "mei_pxp" "mei_wdt" "mei_gsc" "mei_vsc" "mei_txe"

    # SD Card
    "mmc_block" "mmc_core"
    "sdhci" "sdhci_pci" "sdhci_acpi" "sdhci_pltfm"
    "rtsx_pci" "rtsx_pci_sdmmc" "rtsx_pci_ms"
    "rtsx_usb" "rtsx_usb_sdmmc" "rtsx_usb_ms"
  ];
in
{
  boot = {
    kernelPackages = pkgs.linuxKernel.packages.linux_6_12;
    #kernelPackages = pkgs.linuxPackages_latest;

    kernelParams = [
      "intel_iommu=on"
      "iommu=force"
      "iommu.passthrough=0"
      "mem_sleep_default=deep"
      "slab_nomerge"
      "init_on_alloc=1"
      "init_on_free=1"
      "page_alloc.shuffle=1"
      "randomize_kstack_offset=on"
      "vsyscall=none"

      "i915.enable_guc=2"

      "module_blacklist=${lib.concatStringsSep "," blocked}"
    ];
    
    extraModprobeConfig = ''
      install bluetooth ${pkgs.coreutils}/bin/false
      install nfc ${pkgs.coreutils}/bin/false
      install ntfs3 ${pkgs.coreutils}/bin/false
      install ntfs ${pkgs.coreutils}/bin/false
    '';

    blacklistedKernelModules = blocked;
  };
}
