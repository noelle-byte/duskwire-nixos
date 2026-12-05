{ lib, pkgs, ... }:
let
  vars = import ./variables.nix;
  storageLayout = pkgs.writeText "dread-storage.conf" ''
    d /srv/storage/games       0755 ${vars.username} users - -
    d /srv/storage/games/steam 0755 ${vars.username} users - -
    d /srv/storage/games/other 0755 ${vars.username} users - -
    d /srv/storage/media       0755 ${vars.username} users - -
    d /srv/storage/media/movies 0755 ${vars.username} users - -
    d /srv/storage/media/shows  0755 ${vars.username} users - -
    d /srv/storage/media/music  0755 ${vars.username} users - -
    d /srv/storage/general     0700 ${vars.username} users - -
  '';
in
{
  imports = [
    ./hardware-configuration.nix
    ./host-packages.nix
    ./eac.nix
    ../../modules/profiles/nightmares-desktop.nix
  ] ++ lib.optional (vars.videoDriver != null)
    ../../modules/hardware/video/${vars.videoDriver}.nix;

  # Dedicated 1 TB Seagate HDD; keep the OS and Nix store on the NVMe.
  fileSystems."/home" = {
    device = "/dev/disk/by-uuid/c0535694-a058-4c24-872e-a191c560b332";
    fsType = "ext4";
  };

  # Optional bulk storage on the 4 TB Toshiba HDD, separate from /home.
  fileSystems."/srv/storage" = {
    device = "/dev/disk/by-uuid/e6b5a0a4-76ef-4a45-92d4-61ebe0bf6405";
    fsType = "ext4";
    options = [ "nofail" "x-systemd.device-timeout=10s" ];
  };

  # Only initialise the directory tree on the mounted disk, never on the NVMe.
  systemd.services.dread-storage-layout = {
    description = "Initialise DesktopOfDread bulk storage directories";
    wantedBy = [ "srv-storage.mount" ];
    unitConfig = {
      RequiresMountsFor = "/srv/storage";
      ConditionPathIsMountPoint = "/srv/storage";
    };
    serviceConfig = {
      Type = "oneshot";
      ExecStart = "${pkgs.systemd}/bin/systemd-tmpfiles --create ${storageLayout}";
    };
  };

  # Dread boots in UEFI mode from its own NVMe ESP.
  boot.loader.timeout = lib.mkForce 3;
  boot.loader.grub.enable = lib.mkForce false;
  boot.loader.systemd-boot.enable = true;

  # Keep the older Pascal GPU on the supported 580 branch and an LTS kernel.
  boot.kernelPackages = pkgs.linuxPackages_6_18;
}
