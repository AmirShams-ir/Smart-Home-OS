# Smart Home OS

Custom Home Assistant Operating System build pipeline and a separate bootable USB installer.

## Components
- **HAOS image builder**: builds custom Home Assistant OS for `generic-x86-64`, with optional Intel Centrino Wireless-N 1000 firmware.
- **Smart Home OS Installer**: separate Debian Live x86-64 ISO. It discovers internal SATA/NVMe disks, lets the operator select a target and confirm destructive writing, then installs a raw HAOS image using `dd`.

## Build HAOS
1. Open **Actions → Smart Home OS Build**.
2. Run workflow and choose `generic-x86-64`.
3. Keep Intel 1000 firmware enabled for Foxconn NT-535.
4. Download the image artifact and its SHA-256 file.

## Build Smart Home OS Installer
1. Open **Actions → Smart Home OS Installer Build** and run the workflow.
2. Download the `smart-home-os-installer-*` ISO artifact.
3. Write the ISO to a USB drive.
4. Put the HAOS `.img` or `.img.xz` image and matching SHA-256 sidecar under `haos-images/` on a mounted USB data volume.
5. Boot the installer USB and follow the prompts. Compressed images are unpacked by the installer before `dd` runs.

## Safety
The installer overwrites the entire target disk. It excludes the identified boot USB, removable, read-only and mounted disks and requires two confirmations. It must pass CI and be tested in a VM/on a disposable disk before production use.

HAOS raw images carry their own partition layout and boot components; no separate GRUB installation is performed.
