# DesktopOfDread

Shares the desktop modules, services and host packages with DesktopOfNightmares
through `modules/profiles/nightmares-desktop.nix` and `nightmares-packages.nix`.
Its settings and generated hardware configuration are independent.

## Hardware

- Intel Xeon E3-1275 v5, 16 GB RAM, UEFI.
- NVIDIA GeForce GTX 1050 (Pascal) and Intel HD Graphics P530.
- NVIDIA proprietary 580-series driver (`legacy_580`) with Linux 6.18 LTS.
- 256 GB Micron NVMe: ext4 root (including home), 1 GiB FAT32 ESP at
  `/boot`, and an 8.8 GiB swap partition.
- 1 TB Seagate and 4 TB Toshiba HDDs are intentionally not mounted or formatted
  by this configuration. Configure their use separately.

The inherited NVIDIA module uses proprietary kernel modules because Pascal does
not support the open NVIDIA kernel module. Connect the main monitor to the GTX
1050 for the initial boot. Dread does not inherit Nightmares' EAC specialisation.

## Deploy on the existing NixOS installation

The hardware file was generated on Dread and refers to its current filesystems.
No repartitioning or reinstallation is needed.

```bash
cd ~/NixOS
git pull
sudo nixos-rebuild boot --flake .#DesktopOfDread
sudo reboot
```

The first command that builds the system may require
`--extra-experimental-features 'nix-command flakes'` if the original
installation has not enabled flakes. Select an older generation from the boot
menu if the new system does not start.

After a disk replacement or fresh installation, regenerate
`hardware-configuration.nix` on Dread and confirm its UUIDs, GPU and boot method.
Do not copy the hardware configuration from another host.

Nightmares retains its own disk mounts, kernel override and CUDA Ollama package.
Dread uses ordinary Ollama. No Nightmares UUIDs or extra drive mounts are
inherited.
