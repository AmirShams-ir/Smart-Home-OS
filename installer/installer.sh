#!/bin/bash
set -Eeuo pipefail

TITLE="Smart Home OS Installer"
LOG=/tmp/smart-home-os-installer.log
exec > >(tee -a "$LOG") 2>&1
die(){ echo "ERROR: $*" >&2; exit 1; }
for c in lsblk findmnt readlink dd sha256sum sync awk grep findmnt blockdev xz; do command -v "$c" >/dev/null 2>&1 || die "Missing command: $c"; done

clear || true
echo "============================================================"
echo "                 $TITLE"
echo "============================================================"
echo "WARNING: Installing HAOS destroys ALL data on the target disk."
echo

# Resolve the live medium's block device and its parent whole disk.
BOOT_SOURCE="$(findmnt -rn -o SOURCE /run/live/medium 2>/dev/null | head -n1 || true)"
[[ -n "$BOOT_SOURCE" ]] || BOOT_SOURCE="$(findmnt -rn -o SOURCE /lib/live/mount/medium 2>/dev/null | head -n1 || true)"
BOOT_SOURCE="${BOOT_SOURCE%%[*}"
BOOT_SOURCE="$(readlink -f "$BOOT_SOURCE" 2>/dev/null || true)"
BOOT_DISK=""
if [[ -n "$BOOT_SOURCE" && -b "$BOOT_SOURCE" ]]; then
  parent="$(lsblk -dnro PKNAME "$BOOT_SOURCE" 2>/dev/null | head -n1 || true)"
  if [[ -n "$parent" ]]; then BOOT_DISK="/dev/$parent"; else BOOT_DISK="$BOOT_SOURCE"; fi
fi
echo "Live medium source: ${BOOT_SOURCE:-not resolved}"
echo "Live medium disk:   ${BOOT_DISK:-not resolved}"
[[ -n "$BOOT_DISK" ]] || die "Could not safely identify the installer USB; refusing to continue."

# Find images only on mounted media; avoid scanning pseudo-filesystems.
mapfile -t IMAGES < <(find /run/live/medium /lib/live/mount/medium /media /mnt -type f \( -name 'haos_generic-x86-64-*.img' -o -name 'haos_generic-x86-64-*.img.xz' \) 2>/dev/null | sort -u)
(("${#IMAGES[@]}" > 0)) || die "No HAOS generic-x86-64 image found. Put it in haos-images/ on a mounted USB data partition."
if (("${#IMAGES[@]}" == 1)); then IMAGE="${IMAGES[0]}"; else
  echo "Available images:"
  for i in "${!IMAGES[@]}"; do printf ' %d) %s\n' "$((i+1))" "${IMAGES[$i]}"; done
  read -rp "Image number: " n
  [[ "$n" =~ ^[0-9]+$ ]] && ((n>=1 && n<=${#IMAGES[@]})) || die "Invalid image selection"
  IMAGE="${IMAGES[$((n-1))]}"
fi
echo "Selected image: $IMAGE"
CHECKSUM="${IMAGE}.sha256"
if [[ -f "$CHECKSUM" ]]; then
  echo "Verifying SHA-256..."
  (cd "$(dirname "$IMAGE")" && sha256sum -c "$(basename "$CHECKSUM")") || die "Checksum verification failed"
else
  echo "WARNING: no adjacent SHA256 file; integrity cannot be verified."
  read -rp "Type CONTINUE-WITHOUT-CHECKSUM to proceed: " answer
  [[ "$answer" == "CONTINUE-WITHOUT-CHECKSUM" ]] || die "Cancelled"
fi

echo
echo "Eligible internal disks (removable, read-only, mounted and installer disks are excluded):"
declare -a DISKS=()
while IFS='|' read -r name type size model serial tran rm ro; do
  [[ "$type" == disk ]] || continue
  dev="/dev/$name"
  [[ -b "$dev" ]] || continue
  [[ "$rm" == 0 && "$ro" == 0 ]] || continue
  [[ "$(readlink -f "$dev")" != "$(readlink -f "$BOOT_DISK")" ]] || continue
  if lsblk -nrpo MOUNTPOINT "$dev" | grep -qE '^/'; then continue; fi
  DISKS+=("$dev")
  printf ' %d) %-12s %-9s %-22s serial=%s transport=%s\n' "${#DISKS[@]}" "$dev" "$size" "${model:-Unknown}" "${serial:-unknown}" "${tran:-unknown}"
done < <(lsblk -dnP -o NAME,TYPE,SIZE,MODEL,SERIAL,TRAN,RM,RO | sed -E 's/ NAME="([^"]*)" TYPE="([^"]*)" SIZE="([^"]*)" MODEL="([^"]*)" SERIAL="([^"]*)" TRAN="([^"]*)" RM="([^"]*)" RO="([^"]*)"/\1|\2|\3|\4|\5|\6|\7|\8/')
(("${#DISKS[@]}" > 0)) || die "No eligible target disks found."
read -rp "Select destination disk number: " n
[[ "$n" =~ ^[0-9]+$ ]] && ((n>=1 && n<=${#DISKS[@]})) || die "Invalid disk selection"
TARGET="$(readlink -f "${DISKS[$((n-1))]}")"

echo
echo "DESTRUCTIVE INSTALL TARGET:"
lsblk -dno NAME,MODEL,SERIAL,SIZE,TRAN "$TARGET"
echo "Device: $TARGET"
echo "EVERYTHING ON THIS DISK WILL BE ERASED."
read -rp "Type exactly '$TARGET' to confirm: " answer
[[ "$answer" == "$TARGET" ]] || die "Confirmation mismatch"
read -rp "Type ERASE-AND-INSTALL to continue: " answer
[[ "$answer" == ERASE-AND-INSTALL ]] || die "Cancelled"

# Last-moment guard against selecting the live medium or a mounted disk.
[[ -b "$TARGET" && "$(lsblk -dnro TYPE "$TARGET")" == disk ]] || die "Target is no longer a valid whole disk"
[[ "$(readlink -f "$TARGET")" != "$(readlink -f "$BOOT_DISK")" ]] || die "Refusing to overwrite installer USB"
if lsblk -nrpo MOUNTPOINT "$TARGET" | grep -qE '^/'; then die "Target has a mounted filesystem"; fi

echo "Writing $IMAGE to $TARGET ..."
if [[ "$IMAGE" == *.xz ]]; then
  xz -dc -- "$IMAGE" | dd of="$TARGET" bs=4M iflag=fullblock status=progress conv=fsync
else
  dd if="$IMAGE" of="$TARGET" bs=4M iflag=fullblock status=progress conv=fsync
fi
sync
blockdev --rereadpt "$TARGET" || true
echo "Image write completed."
echo "Remove the installer USB before rebooting."
read -rp "Reboot now? [y/N]: " answer
[[ "$answer" =~ ^[Yy]$ ]] && systemctl reboot
