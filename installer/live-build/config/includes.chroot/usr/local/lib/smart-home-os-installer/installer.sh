#!/bin/bash
set -Eeuo pipefail

LOG=/tmp/smart-home-os-installer.log
exec > >(tee -a "$LOG") 2>&1
die(){ echo "ERROR: $*" >&2; exit 1; }
need(){ command -v "$1" >/dev/null 2>&1 || die "Missing required command: $1"; }
for c in lsblk findmnt readlink dd sha256sum sync grep blockdev xz df stat awk; do need "$c"; done

clear || true
echo "============================================================"
echo "                 SMART HOME OS INSTALLER"
echo "============================================================"
echo "This process ERASES the selected destination disk."
echo

BOOT_SOURCE="$(findmnt -rn -o SOURCE /run/live/medium 2>/dev/null | head -n1 || true)"
[[ -n "$BOOT_SOURCE" ]] || BOOT_SOURCE="$(findmnt -rn -o SOURCE /lib/live/mount/medium 2>/dev/null | head -n1 || true)"
BOOT_SOURCE="${BOOT_SOURCE%%[*}"
BOOT_SOURCE="$(readlink -f "$BOOT_SOURCE" 2>/dev/null || true)"
[[ -n "$BOOT_SOURCE" && -b "$BOOT_SOURCE" ]] || die "Cannot identify installer boot medium safely."
parent="$(lsblk -dnro PKNAME "$BOOT_SOURCE" 2>/dev/null | head -n1 || true)"
BOOT_DISK="/dev/${parent:-$(basename "$BOOT_SOURCE")}"
[[ -b "$BOOT_DISK" ]] || die "Cannot resolve installer disk."
echo "Installer medium: $BOOT_SOURCE"
echo "Installer disk:   $BOOT_DISK"

mapfile -t IMAGES < <(find /run/live/medium /lib/live/mount/medium /media /mnt -type f \( -name 'haos_generic-x86-64-*.img' -o -name 'haos_generic-x86-64-*.img.xz' \) 2>/dev/null | sort -u)
(("${#IMAGES[@]}" > 0)) || die "No HAOS generic-x86-64 image found. Place the .img or .img.xz under haos-images/ on a mounted data USB."
if (("${#IMAGES[@]}" == 1)); then IMAGE="${IMAGES[0]}"; else
  echo "Available images:"
  for i in "${!IMAGES[@]}"; do printf ' %d) %s\n' "$((i+1))" "${IMAGES[$i]}"; done
  read -rp "Select image number: " n
  [[ "$n" =~ ^[0-9]+$ ]] && ((n>=1 && n<=${#IMAGES[@]})) || die "Invalid image selection"
  IMAGE="${IMAGES[$((n-1))]}"
fi

if [[ -f "${IMAGE}.sha256" ]]; then
  echo "Verifying source SHA-256..."
  (cd "$(dirname "$IMAGE")" && sha256sum -c "$(basename "$IMAGE").sha256") || die "Source checksum mismatch."
else
  echo "WARNING: No checksum file found."
  read -rp "Type CONTINUE-WITHOUT-CHECKSUM: " answer
  [[ "$answer" == "CONTINUE-WITHOUT-CHECKSUM" ]] || die "Cancelled."
fi

# Expand .xz in the installer's writable RAM filesystem; HAOS never needs xz/unxz.
if [[ "$IMAGE" == *.xz ]]; then
  RAW_IMAGE=/run/haos-installer-image.img
  FREE_KB="$(df -Pk /run | awk 'NR==2 {print $4}')"
  COMPRESSED_BYTES="$(stat -c %s "$IMAGE")"
  [[ "$FREE_KB" =~ ^[0-9]+$ ]] || die "Cannot determine /run free space."
  FREE_BYTES=$((FREE_KB * 1024))
  (( FREE_BYTES > COMPRESSED_BYTES + 536870912 )) || die "Not enough /run space to unpack. Use a pre-unpacked .img on a separate data USB."
  echo "Unpacking $IMAGE to $RAW_IMAGE ..."
  xz -T0 -dc -- "$IMAGE" > "$RAW_IMAGE" || die "Image decompression failed."
  [[ -s "$RAW_IMAGE" ]] || die "Unpacked image is empty."
  IMAGE="$RAW_IMAGE"
fi
[[ "$IMAGE" == *.img ]] || die "A raw .img is required for dd."

echo
echo "Eligible internal disks (removable, read-only, mounted and installer disks excluded):"
declare -a DISKS=()
while read -r name type size model serial tran rm ro; do
  [[ "$type" == disk && "$rm" == 0 && "$ro" == 0 ]] || continue
  dev="/dev/$name"
  [[ -b "$dev" ]] || continue
  [[ "$(readlink -f "$dev")" != "$(readlink -f "$BOOT_DISK")" ]] || continue
  if lsblk -nrpo MOUNTPOINT "$dev" | grep -qE '^/'; then continue; fi
  DISKS+=("$dev")
  printf ' %d) %-12s %-9s %-22s serial=%s transport=%s\n' "${#DISKS[@]}" "$dev" "$size" "${model:-Unknown}" "${serial:-unknown}" "${tran:-unknown}"
done < <(lsblk -dnro NAME,TYPE,SIZE,MODEL,SERIAL,TRAN,RM,RO)
(("${#DISKS[@]}" > 0)) || die "No eligible internal destination disks found."
read -rp "Select destination disk number: " n
[[ "$n" =~ ^[0-9]+$ ]] && ((n>=1 && n<=${#DISKS[@]})) || die "Invalid selection."
TARGET="$(readlink -f "${DISKS[$((n-1))]}")"

echo
echo "DESTRUCTIVE TARGET:"
lsblk -dno NAME,MODEL,SERIAL,SIZE,TRAN "$TARGET"
echo "Device: $TARGET"
echo "ALL PARTITIONS AND DATA WILL BE REPLACED."
read -rp "Type exactly '$TARGET' to confirm: " answer
[[ "$answer" == "$TARGET" ]] || die "Confirmation mismatch."
read -rp "Type ERASE-AND-INSTALL: " answer
[[ "$answer" == ERASE-AND-INSTALL ]] || die "Cancelled."

[[ -b "$TARGET" && "$(lsblk -dnro TYPE "$TARGET")" == disk ]] || die "Invalid whole-disk target."
[[ "$(readlink -f "$TARGET")" != "$(readlink -f "$BOOT_DISK")" ]] || die "Refusing to overwrite installer USB."
if lsblk -nrpo MOUNTPOINT "$TARGET" | grep -qE '^/'; then die "Target has a mounted filesystem."; fi

echo "Writing unpacked HAOS image to $TARGET using dd..."
dd if="$IMAGE" of="$TARGET" bs=4M iflag=fullblock status=progress conv=fsync
sync
blockdev --rereadpt "$TARGET" || true
echo "HAOS image successfully written. Remove installer USB before rebooting."
read -rp "Reboot now? [y/N]: " answer
[[ "$answer" =~ ^[Yy]$ ]] && systemctl reboot
