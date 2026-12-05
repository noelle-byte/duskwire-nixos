{ lib, pkgs, inputs, ... }:
let
  # Use Nyx's own pinned Nixpkgs for the matching signed kernel and its
  # NVIDIA userspace. Do not overlay or update the ordinary system.
  nyx = inputs.chaotic.unrestrictedPackages.x86_64-linux;
  # Use the same Nixpkgs revision as Nyx's original launcher wrapper.
  launcherPkgs = import inputs.chaotic.inputs.nixpkgs {
    system = "x86_64-linux";
    config.allowUnfree = true;
  };
in
{
  imports = [
    inputs.chaotic.nixosModules.nyx-cache
    inputs.chaotic.nixosModules.cachyos-eac
  ];

  # Reuse only the upstream service setup. The full Nyx module would replace
  # systemd itself and the default EFI loader, which we want to preserve.
  chaotic.cachyos-eac.service.enable = true;

  # Track the vendor-signed EFI file in systemd-boot's normal ESP copy step.
  # Register its separate firmware entry manually; leave the default intact.
  boot.loader.systemd-boot.extraFiles."EFI/cachyos-eac/systemd-bootx64.efi" =
    "${nyx.systemd-boot-cachyos-signed}/systemd-bootx64.efi.signed";

  # Expose the public CA from the same verified package as the EFI image.
  # Enrollment is manual and specific to this machine's firmware.
  environment.etc."cachyos-eac/cachyos-eac-ca.crt".source =
    nyx.systemd-boot-cachyos-signed.certificate;

  environment.systemPackages = [
    pkgs.openssl
    pkgs.sbctl
    pkgs.sbsigntool
    pkgs.efibootmgr
    pkgs.tpm2-tools
  ];

  specialisation.eac.configuration = { lib, ... }: {
    # Keep normal Dread on Linux 6.18. Nyx's EAC kernel provides the
    # matching pre-signed 580xx proprietary modules for Pascal.
    boot.kernelPackages = lib.mkForce nyx.linuxPackages_cachyos-eac-bin;
    hardware.nvidia = {
      open = lib.mkForce false; # GTX 1050 is Pascal
      branch = lib.mkForce "legacy_580";
    };

    boot.kernelParams = lib.mkAfter [
      "lockdown=integrity"
      "module.sig_enforce=1"
      "intel_iommu=on"
      "iommu.passthrough=0"
      "sysctl.kernel.kexec_load_disabled=1"
    ];

    security.lsm = lib.mkForce [
      "landlock"
      "lockdown"
      "yama"
      "integrity"
      "bpf"
    ];

    environment.systemPackages = [ (launcherPkgs.callPackage ../../pkgs/epic-games-launcher.nix { }) ];
  };
}
