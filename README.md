# Smart Home OS

Custom Home Assistant Operating System build pipeline and a separate bootable USB installer.

## Components

- **HAOS image builder**: builds custom Home Assistant OS for `generic-x86-64`, with optional Intel Centrino Wireless-N 1000 firmware.
- **Smart Home OS Installer**: a separate Debian Live x86-64 ISO. Boot it from USB to discover internal SATA/NVMe disks, choose a target, confirm the destructive action and write a raw HAOS image with `dd`.

## Build HAOS

1. Open **Actions → Smart Home OS Build**.
2. Run workflow and choose `generic-x86-64`.
3. Keep Intel 1000 firmware enabled for Foxconn NT-535.
4. Download the image artifact and its SHA-256 file.

## Build installer

1. Open **Actions → Smart Home OS Installer Build**.
2. Select **Run workflow**.
3. Download the `smart-home-os-installer-*` artifact ISO.
4. Write the ISO to a USB drive using a USB imaging utility.
5. Copy one `haos_generic-x86-64-*.img` or `.img.xz` and its matching `.sha256` file into a `haos-images/` directory on a second USB data partition, or onto a separate USB drive mounted during the live session.
6. Boot the target PC from the installer USB and follow the on-screen prompts.

## Destructive operation warning

The installer overwrites the entire selected disk. It excludes the identified installer USB, removable disks, read-only disks and disks with mounted partitions; it also requires two explicit confirmations. Test in a VM and on a disposable disk before real use. The installer is an initial implementation and must pass end-to-end testing before production deployment.

The HAOS raw disk image contains its own partition layout and boot components. The installer does not run GRUB installation separately.
