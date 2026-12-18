# Smart Home OS Installer — Buildroot Edition

A minimal standalone x86-64 installer environment built with Buildroot. It boots its own Linux kernel and compressed initramfs; it does not boot HAOS and does not use Debian Live or Ubuntu Live.

## Runtime
- Linux x86-64 kernel
- BusyBox userspace
- util-linux disk discovery and mount tools
- xz decompressor
- Small shell-based interactive installer
- GRUB BIOS/UEFI bootable ISO produced by CI

The installer searches removable USB data partitions for a HAOS generic-x86-64 image and optional SHA-256 sidecar. It excludes the physical disk containing the selected image, then lists fixed disks with no mounted partitions. Two confirmations are required before writing.

For .img.xz, the installer streams decompression directly into dd. This avoids needing enough RAM to hold a second, fully expanded image and avoids requiring xz/unxz inside HAOS.

## Build
GitHub Actions → Smart Home OS Installer Build → Run workflow. The artifact is an ISO hybrid image intended to be written to USB.

## Important safety limitation
This is an initial minimal implementation. The current source-media identification is based on the physical disk containing the discovered image. Before real-world use, test boot-device exclusion and disk enumeration on BIOS and UEFI systems, SATA and NVMe devices, and multi-USB configurations. Test only with disposable disks until the CI build and hardware tests pass.
