# Smart Home OS

Custom Home Assistant Operating System build pipeline.

## Goal

Build a custom HAOS image for the Foxconn NT-535 / generic x86-64 platform with Intel Centrino Wireless-N 1000 firmware (PCI ID `8086:0083`) included in the immutable root filesystem.

The required Buildroot option is:

```text
BR2_PACKAGE_LINUX_FIRMWARE_IWLWIFI_1000=y
```

This enables the Intel 1000 firmware family in the official HAOS Buildroot configuration. The Buildroot linux-firmware package installs the firmware under `/lib/firmware` in the generated root filesystem. This makes it available when the `iwlwifi` driver requests it during boot, without depending on the late-mounted `/mnt/boot/firmware` partition.

## Build with GitHub Actions

1. Open **Actions → Smart Home OS Build**.
2. Select **Run workflow**.
3. Choose `generic-x86-64` for the Foxconn mini PC (or `ova` for a virtual machine).
4. Keep Intel 1000 firmware enabled.
5. Select the HAOS ref (default: `dev`) and run the workflow.
6. Download the generated image from the workflow run's **Artifacts** section.

The workflow checks out the official `home-assistant/operating-system` repository and its Buildroot submodule, builds the matching HAOS builder container, generates the selected board configuration, enables the Buildroot `BR2_PACKAGE_LINUX_FIRMWARE_IWLWIFI_1000` option in the generated `.config`, builds the image, verifies that the exact `lib/firmware/iwlwifi-1000-5.ucode` file exists and is non-empty in the generated root filesystem, and uploads the images plus SHA256 checksums.

## Important notes

- The pipeline builds HAOS from official upstream source; it does not redistribute a prebuilt HAOS image.
- Use `generic-x86-64` for the Foxconn NT-535 bare-metal installation. Do not select `ova` for physical hardware.
- The first CI build is not yet validated. The workflow must complete successfully before the artifact is considered installable.
- No post-boot driver-reload service is included: the firmware is packaged in the immutable root filesystem at the standard `/lib/firmware` path. The next hardware test must confirm that `iwlwifi` loads it on the first boot without the manual `modprobe` reload.
- This build is not a signed production OTA update. Back up HAOS before installing a custom image.
- HAOS builds are resource-intensive; GitHub-hosted runner storage can be a limiting factor.

## Upstream

- [Home Assistant Operating System](https://github.com/home-assistant/operating-system)
- [HAOS build documentation](https://developers.home-assistant.io/docs/operating-system/build/)
