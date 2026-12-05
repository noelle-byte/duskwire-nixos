# DesktopOfDread

Shares the desktop modules, services and host packages with DesktopOfNightmares
through `modules/profiles/nightmares-desktop.nix` and `nightmares-packages.nix`.
Its settings and generated hardware configuration are independent.

## Hardware

- Intel Xeon E3-1275 v5, 16 GB RAM, UEFI.
- NVIDIA GeForce GTX 1050 (Pascal) and Intel HD Graphics P530.
- NVIDIA proprietary 580-series driver (`legacy_580`) with Linux 6.18 LTS.
- 256 GB Micron NVMe: ext4 root, 1 GiB FAT32 ESP at
  `/boot`, and an 8.8 GiB swap partition.
- 1 TB Seagate HDD: dedicated ext4 `/home` (UUID `c0535694-a058-4c24-872e-a191c560b332`).
- 4 TB Toshiba HDD: optional ext4 bulk storage at `/srv/storage` (UUID
  `e6b5a0a4-76ef-4a45-92d4-61ebe0bf6405`).
- MSI G27C4: 1920x1080 at 144 Hz, with a portable fallback for other displays.

The inherited NVIDIA module uses proprietary kernel modules because Pascal does
not support the open NVIDIA kernel module. Connect the main monitor to the GTX
1050 for the initial boot. Dread does not inherit Nightmares' EAC specialisation.

## Deploy on the existing NixOS installation

The hardware file was generated on Dread and refers to its current filesystems.
No repartitioning of the SSD or reinstallation is needed.

**Before deploying the home-drive change**, ensure the Seagate partition has the
configured ext4 UUID and contains a complete copy of the existing `/home`, with
ownership, permissions, ACLs, extended attributes and symlinks preserved. Copy
while the installed system is offline (for example from a live USB). Keep the
original SSD home as a fallback until the new generation is verified. Do not
format or mount the 4 TB Toshiba drive as part of this migration. Prepare it
separately as described below.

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

## Prepare the optional 4 TB bulk storage drive

This is independent of the home migration. Check the physical disk's model,
size, serial number and that none of its partitions are mounted. On the current
installation the Toshiba MD04ACA400 is `/dev/sdb`, but Linux device names can
change. **Repartitioning and formatting will destroy existing data on the
selected disk.** Back up anything needed before continuing. Never apply these
commands to the Seagate home drive, the NVMe or the installation USB.

For the confirmed, unmounted 4 TB Toshiba only:

```bash
lsblk -o NAME,SIZE,MODEL,SERIAL,FSTYPE,UUID,MOUNTPOINTS
nix-shell -p parted --run 'sudo "$(command -v parted)" --script /dev/sdb mklabel gpt mkpart storage ext4 1MiB 100%'
sudo udevadm settle
lsblk -o NAME,SIZE,MODEL,FSTYPE,MOUNTPOINTS /dev/sdb
```

After verifying `/dev/sdb1` is the new single approximately 3.6 TiB partition:

```bash
sudo mkfs.ext4 -m 0 -L dread-storage -U e6b5a0a4-76ef-4a45-92d4-61ebe0bf6405 /dev/sdb1
sudo blkid /dev/sdb1
```

Deploy the Dread configuration with `nixos-rebuild boot` and reboot. Verify:

```bash
findmnt --mountpoint /srv/storage
df -h /srv/storage
ls -l /srv/storage
```

The mount is optional (`nofail`), with a short device timeout, so a missing
bulk disk does not make the system enter emergency mode. The directory setup
service is tied to the mount and only runs on a mounted filesystem. It creates
the following directories, writable by the configured desktop user:

- `/srv/storage/games/steam` and `/srv/storage/games/other`
- `/srv/storage/media/movies`, `shows` and `music`
- `/srv/storage/general` (private to the desktop user)

Add the Steam directory as a library in Steam's storage settings. The media
directories are ready for a future Jellyfin server; no media service or firewall
ports are enabled by this change. Never store files at the mount point when
`findmnt --mountpoint /srv/storage` fails.

Nightmares retains its own disk mounts, kernel override and CUDA Ollama package.
Dread uses ordinary Ollama. No Nightmares UUIDs or extra drive mounts are
inherited.
