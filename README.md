# Smart Home OS

Custom Home Assistant Operating System build pipeline and a standalone Buildroot-based USB installer.

## Components
- **HAOS image builder**: builds custom Home Assistant OS for generic x86-64, with optional Intel Centrino Wireless-N 1000 firmware.
- **Smart Home OS Installer**: minimal standalone Linux kernel + BusyBox + util-linux + xz environment built with Buildroot. It is not Debian Live, Ubuntu Live, or HAOS itself.

## Build HAOS
1. Open Actions → Smart Home OS Build.
2. Select generic-x86-64.
3. Keep Intel 1000 firmware enabled for Foxconn NT-535.
4. Download the image artifact and SHA-256 sidecar.

## Build installer
1. Open Actions → Smart Home OS Installer Build.
2. Run workflow and download the smart-home-os-installer-buildroot-* artifact.
3. Write the ISO to a USB drive.
4. Put the HAOS .img or .img.xz and its matching .sha256 sidecar on a second USB data drive.
5. Boot the installer USB, select the internal disk and confirm the destructive operation.

Compressed images are streamed through xz directly into dd by the standalone installer. No decompression utility is needed in HAOS.

## Safety
The installer overwrites the complete destination disk. It requires two confirmations and excludes the disk holding the source image. It is an initial prototype and must be tested on disposable disks before production use.
