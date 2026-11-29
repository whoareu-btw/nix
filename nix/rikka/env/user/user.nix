{ ... }:

{
  networking.hostName = "tsuyu";

  users.users.haru = {
    extraGroups = [ "wheel" "video" "render" "networkmanager" ];
    isNormalUser = true;
  };

  time.timeZone = "Asia/Jakarta";
}
