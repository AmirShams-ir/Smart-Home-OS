# Smart Home OS Installer

Standalone Debian Live x86-64 USB installer for the custom Home Assistant OS disk image. It is not Ubuntu Live and is separate from the HAOS runtime image.

## Workflow
1. Boot this USB in UEFI or legacy BIOS mode.
2. The installer identifies the source USB and excludes it from target selection.
3. It lists fixed SATA/NVMe disks that have no mounted partitions.
4. You select a target disk and verify its path, model, serial and capacity.
5. You type the complete device path and a second destructive-action phrase.
6. It verifies SHA-256 if a matching checksum file exists, then writes the raw image using dd.
7. It flushes writes and reboots. Remove the installer USB and boot from the target disk.

## Image placement
Place exactly one file matching `haos_generic-x86-64-*.img` or `.img.xz` under `haos-images/` on a USB data partition readable by the live environment. Multiple images trigger an interactive selection. A checksum file named exactly `IMAGE.img.sha256` (or `IMAGE.img.xz.sha256`) is checked when present.

## Safety
The selected disk is completely erased. Do not use this on a disk with valuable data. The installer will not offer the boot USB, removable disks, read-only disks, or disks with mounted partitions. This is an initial implementation: test in a VM and on a disposable disk before production use.

HAOS images already contain their partition layout and boot components. The installer writes the full image and does not install GRUB separately.
