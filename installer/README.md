# Smart Home OS Installer — Buildroot Edition

A small standalone x86-64 CLI installer built with Buildroot. It boots its own Linux kernel and compressed initramfs; it does not boot HAOS and does not require Debian Live or Ubuntu Live.

## Usage

The installer accepts exactly two whole-disk arguments:

```sh
installer.sh /dev/sdb /dev/sda
```

- First argument: **source disk**. A data partition on this disk must contain exactly one HAOS generic x86-64 raw image.
- Second argument: **destination disk**. This entire disk will be overwritten.

The image may be named `haos_generic-x86-64-*.img` or `haos_generic-x86-64-*.img.xz`. A matching SHA-256 sidecar is required and must be named by appending `.sha256` to the image filename, for example:

```
haos_generic-x86-64-19.0.dev0.img.xz
haos_generic-x86-64-19.0.dev0.img.xz.sha256
```

The installer mounts source partitions read-only, searches them for the image, verifies its checksum, checks that the target is a whole disk and large enough, rejects source/target collisions and mounted target partitions, and asks the user to type the exact destination device path before writing.

For `.img.xz`, the current implementation expands the image into the installer's temporary `/run` filesystem before writing. Ensure the installer has enough RAM for the expanded image. A future streaming implementation can remove this temporary-space requirement while retaining exact size checks.

## Build

GitHub Actions → **Smart Home OS Installer Build** → Run workflow. Download the `smart-home-os-installer-buildroot-*` artifact and write its ISO to a USB drive.

## Safety

**The destination disk is destroyed completely.** Confirm source and destination device names carefully. Use whole disks (for example `/dev/sdb` and `/dev/sda`), not partitions (for example `/dev/sdb1`). Keep the HAOS image and checksum on the source disk. Test only with disposable disks until hardware testing has been completed.
