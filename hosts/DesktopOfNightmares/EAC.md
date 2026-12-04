# Fortnite / EAC Linux v2 on Nightmares

Experimental boot specialisation, not an anti-cheat bypass. The CachyOS kernel,
NVIDIA open kernel modules and EFI loader retain their upstream signatures.
The ordinary kernel, NVIDIA driver and systemd-boot remain the default.

## Stage 1: build and test with Secure Boot still disabled

From the checkout of this PR:

```sh
sudo nixos-rebuild build --flake .#DesktopOfNightmares \
  --option extra-substituters https://nyx-cache.chaotic.cx/ \
  --option extra-trusted-public-keys nyx-cache.chaotic.cx:dJxTrgMC3V3cFfyIiBQDQorG6k1LsqurH/srpMSq7qk=
```

The first build may take time. Check the build output before installing anything.
If it succeeds:

```sh
sudo nixos-rebuild boot --flake .#DesktopOfNightmares \
  --option extra-substituters https://nyx-cache.chaotic.cx/ \
  --option extra-trusted-public-keys nyx-cache.chaotic.cx:dJxTrgMC3V3cFfyIiBQDQorG6k1LsqurH/srpMSq7qk=
sudo bootctl list
sudo ./result/sw/bin/sbverify --list /boot/EFI/cachyos-eac/systemd-bootx64.efi
```

Hold Space at boot to show the systemd-boot menu. Select the new generation's
EAC specialisation. Keep Secure Boot disabled until the open NVIDIA driver and
normal boot have both been tested. This stage does not yet allow Fortnite.

```sh
uname -r
nvidia-smi
cat /sys/kernel/security/lsm
cat /sys/kernel/security/lockdown
sysctl kernel.kexec_load_disabled
sudo dmesg | grep -Ei 'DMAR|IOMMU|TPM'
```

Return to the normal boot entry afterwards. Check its graphics and kernel too.

## Stage 2: separate firmware entry and Secure Boot

Do not enable Secure Boot or clear/enroll keys before verifying the ordinary
boot path. Take a backup of the EFI partition and keep a NixOS recovery USB.

Create a separate firmware entry **after verifying that /boot is still
/dev/nvme0n1p1**. This does not change the default boot order:

```sh
findmnt /boot
sudo efibootmgr --create-only --disk /dev/nvme0n1 --part 1 \
  --label 'CachyOS EAC' --loader '\EFI\cachyos-eac\systemd-bootx64.efi'
sudo efibootmgr -v
```

Use the firmware boot menu to select CachyOS EAC, then select the NixOS EAC
specialisation. Once the path is verified, the next steps are:

- Confirm motherboard model, Intel VT-d setting and current key state
  (`sudo sbctl status`, `sudo sbctl list-enrolled-keys`).
- Establish an owner-key Secure Boot setup following the vendor-specific
  guidance; preserve Microsoft / firmware keys where necessary.
- Sign the ordinary loader and ordinary kernels with the owner key, including
  new generations on future rebuilds. Never sign the CachyOS EAC loader or
  kernel with the local key. Do not blindly run sbctl sign-all.
- Enroll the authentic CachyOS EAC CA using Nyx's enrollment helper once
  the owner-key setup exists.
- Verify both boot paths before enabling Secure Boot in firmware. If a boot
  fails, disable Secure Boot in firmware and return to the normal generation.

The firmware and ordinary boot signing are intentionally not automated in
this PR because the machine currently has Secure Boot disabled and the
motherboard-specific enrollment procedure has not been checked. A correct
signed normal boot path or deliberate firmware toggling is necessary.

After the EAC entry boots with Secure Boot enabled, install Fortnite with
Epic Games Launcher and complete its own EAC installation. Nyx provides the
socket-activated EAC service in this specialisation.

Upstream references:
- https://www.nyx.chaotic.cx/#signed-cachyos-eac-kernel
- https://wiki.cachyos.org/configuration/easy_anti_cheat/
- https://onlineservices.epicgames.com/news/eac-linux-v2-brings-fortnite-to-linux-in-beta
