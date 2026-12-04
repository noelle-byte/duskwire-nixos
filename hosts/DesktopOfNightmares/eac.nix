{ config, lib, pkgs, inputs, ... }:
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

  # The ordinary systemd-boot installation is untouched. A separate firmware
  # entry for this file must be created once; it is not set as the default.
  boot.loader.systemd-boot.extraInstallCommands = ''
    install -Dm644 ${nyx.systemd-boot-cachyos-signed}/systemd-bootx64.efi.signed \
      ${lib.escapeShellArg config.boot.loader.efi.efiSysMountPoint}/EFI/cachyos-eac/systemd-bootx64.efi
  '';

  environment.systemPackages = [
    pkgs.sbctl
    pkgs.sbsigntool
    pkgs.efibootmgr
    pkgs.tpm2-tools
  ];

  specialisation.eac.configuration = { lib, ... }: {
    # The parent explicitly selects Linux 6.18 and the latest proprietary
    # NVIDIA driver. Only override those choices in the EAC boot entry.
    boot.kernelPackages = lib.mkForce nyx.linuxPackages_cachyos-eac-bin;
    hardware.nvidia = {
      open = lib.mkForce true; # GTX 1660 SUPER is Turing
      branch = lib.mkForce "stable";
    };

    boot.kernelParams = lib.mkAfter [
      "lockdown=integrity"
      "module.sig_enforce=1"
      "intel_iommu=on"
      "iommu.passthrough=0"
      "sysctl.kernel.kexec_load_disabled=1"
      "lsm=landlock,lockdown,yama,integrity,bpf"
    ];

    environment.systemPackages = [ (launcherPkgs.callPackage ../../pkgs/epic-games-launcher.nix { }) ];
  };
}
