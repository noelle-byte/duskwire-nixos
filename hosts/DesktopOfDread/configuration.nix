{ lib, pkgs, ... }:
let
  vars = import ./variables.nix;
in
{
  imports = [
    ./hardware-configuration.nix
    ./host-packages.nix
    ../../modules/profiles/nightmares-desktop.nix
  ] ++ lib.optional (vars.videoDriver != null)
    ../../modules/hardware/video/${vars.videoDriver}.nix;

  # Dread boots in UEFI mode from its own NVMe ESP.
  boot.loader.timeout = lib.mkForce 3;
  boot.loader.grub.enable = lib.mkForce false;
  boot.loader.systemd-boot.enable = true;

  # Keep the older Pascal GPU on the supported 580 branch and an LTS kernel.
  boot.kernelPackages = pkgs.linuxPackages_6_18;
}
