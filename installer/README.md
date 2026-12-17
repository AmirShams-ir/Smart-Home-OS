# Smart Home OS Installer

Standalone Debian Live x86-64 USB installer for the custom Home Assistant OS raw disk image. This is not Ubuntu Live and is separate from the HAOS runtime.

## Installation flow
1. Boot the installer USB.
2. Identify the physical disk containing the live USB; it is excluded from target choices.
3. Discover fixed SATA/NVMe disks and omit removable, read-only or mounted devices.
4. Select a destination and review its device path, model, serial and capacity.
5. Confirm by typing the exact target device and a second destructive-action phrase.
6. Verify the input image SHA-256 when a sidecar is available.
7. For a compressed .img.xz, unpack it in the installer environment first; only the raw .img is then passed to dd.
8. Flush writes and reboot. Remove the installer USB before booting the destination disk.

Place a haos_generic-x86-64-*.img or .img.xz under haos-images/ on a mounted USB data partition. The installer searches the live medium and common mounted media paths. Place the exact SHA-256 sidecar beside the image, named IMAGE.img.sha256 or IMAGE.img.xz.sha256.

The installer decompresses .xz before selecting/writing the target. HAOS itself does not need xz/unxz. If the image is too large for free RAM-backed /run space, use an already-uncompressed .img on a separate data USB. Do not select the same physical USB as both source and destination.

Writing the raw image overwrites the entire destination disk, including partition tables and filesystems. This initial implementation refuses to proceed if it cannot identify the live USB device. It excludes removable and mounted disks and requires two confirmations. Test in a VM and on a disposable disk before using it with valuable data.

The HAOS raw disk image includes its own partition layout and boot components. The installer does not install GRUB separately.
