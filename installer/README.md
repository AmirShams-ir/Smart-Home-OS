# Smart Home OS Installer — Buildroot Edition

A small standalone x86-64 CLI installer built with Buildroot. It boots its own Linux kernel and compressed initramfs; it does not boot HAOS and does not require Debian Live or Ubuntu Live.

## Usage

The installer accepts exactly two whole-disk arguments:

```sh
installer.sh /dev/sdb /dev/sda
```

- First argument: **source disk**. A data partition on this disk must contain exactly one HAOS generic x86-64 raw image.
- Second argument: **destination disk**. This entire disk will be overwritten.

The image may be named `haos_generic-x86-64-*.img` or `haos_generic-x86-64-*.img.xz`. SHA-256 verification is supported but optional.

The installer checks these checksum formats in the image's directory:

- Image-specific sidecars: append `.sha256` or `.sha256sum` to the complete image filename.
- Standard manifests: `SHA256SUMS`, `SHA256SUMS.txt`, `sha256sum.txt`, `sha256sums`, or `sha256sums.txt`.

For example, the following is accepted:

```
haos_generic-x86-64-19.0.dev0.img.xz
SHA256SUMS
```

A standard manifest must contain a SHA-256 line whose filename matches the selected image (including when the manifest uses a relative path such as `./haos_generic-x86-64-19.0.dev0.img.xz`). If a matching entry is found, the hash is always checked and a mismatch stops installation. If no matching entry is available, the installer warns and requires the exact confirmation `INSTALL WITHOUT CHECKSUM` before proceeding. A malformed or conflicting matching checksum never silently bypasses verification.

The installer mounts source partitions read-only, searches them for exactly one image, checks that the target is a whole disk and large enough, rejects source/target collisions and mounted target partitions, and asks the user to type the exact destination device path before writing.

For `.img.xz`, the current implementation expands the image into the installer's temporary `/run` filesystem before writing. Ensure the installer has enough RAM for the expanded image. A future streaming implementation can remove this temporary-space requirement while retaining exact size checks.

## Build

GitHub Actions → **Smart Home OS Installer Build** → Run workflow. Download the `smart-home-os-installer-buildroot-*` artifact and write its ISO to a USB drive.

## Safety

**The destination disk is destroyed completely.** Confirm source and destination device names carefully. Use whole disks (for example `/dev/sdb` and `/dev/sda`), not partitions (for example `/dev/sdb1`). Keep the HAOS image and checksum on the source disk. Test only with disposable disks until hardware testing has been completed.
