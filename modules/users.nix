{ pkgs, pkgsUnstable, primaryUser, ... }:

{
  users.groups.ideapad_laptop = {};

  users.users.${primaryUser} = {
    isNormalUser = true;
    home = "/home/${primaryUser}";
    description = "Abhi";
    extraGroups = [
      "networkmanager"
      "wheel"
      "podman"
      "video"
      "render"
      "input"
      "i2c"
      "ideapad_laptop"
    ];
    packages = [
      # 26.05's tg_owt is built against ffmpeg_6 while telegram-desktop links
      # ffmpeg 8, which aborts on incoming video in calls (nixpkgs#563356,
      # fixed in unstable by PR #563373 but not backported).
      pkgsUnstable.telegram-desktop
      pkgs.watui
    ];
  };
}
