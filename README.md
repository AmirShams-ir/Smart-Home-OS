# Smart Home OS

Custom Home Assistant Operating System build pipeline and a standalone Buildroot-based USB installer.

## Components
- **HAOS image builder**: builds custom Home Assistant OS for generic x86-64, with optional Intel Centrino Wireless-N 1000 firmware.
- **Smart Home OS Installer**: minimal standalone Linux kernel + BusyBox + util-linux + xz environment built with Buildroot.

## Build HAOS
1. Open Actions → Smart Home OS Build.
2. Select generic-x86-64.
3. Keep Intel 1000 firmware enabled for Foxconn NT-535.
4. Download the image artifact and its SHA-256 sidecar.

## Build installer
1. Open Actions → Smart Home OS Installer Build.
2. Run the workflow and download the `smart-home-os-installer-buildroot-*` artifact.
3. Write the ISO to an installer USB drive.
4. Put the HAOS `.img` or `.img.xz` on a data partition of a source USB drive. SHA-256 verification is optional: the installer recognizes standard `SHA256SUMS` manifests and image-specific `.sha256` / `.sha256sum` sidecars. If no matching checksum is found, it requires explicit confirmation before continuing.
5. Boot the installer USB. At the shell prompt run, for example:

   ```sh
   installer.sh /dev/sdb /dev/sda
   ```

   The first disk is the source containing HAOS; the second is the destination disk to be erased.

The installer verifies the image checksum when a matching entry exists, requests an extra confirmation if no checksum is available, checks the destination, requests the exact target device path as destructive-write confirmation, and writes HAOS to the complete destination disk.

## Safety
The destination disk is overwritten completely. Use whole-disk paths, never partition paths, and verify device names before confirming. Test with disposable disks until hardware validation is complete.
