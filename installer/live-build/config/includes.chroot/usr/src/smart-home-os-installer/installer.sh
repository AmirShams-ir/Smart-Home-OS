#!/bin/bash
set -Eeuo pipefail
LOG=/tmp/smart-home-os-installer.log
exec > >(tee -a "$LOG") 2>&1
die(){ echo "ERROR: $*" >&2; exit 1; }
for c in lsblk findmnt readlink dd sha256sum sync grep blockdev xz; do command -v "$c" >/dev/null 2>&1 || die "Missing command: $c"; done
clear || true
echo "SMART HOME OS INSTALLER — all target data will be erased"
BOOT_SOURCE="$(findmnt -rn -o SOURCE /run/live/medium 2>/dev/null | head -n1 || true)"
BOOT_SOURCE="${BOOT_SOURCE%%[*}"
BOOT_SOURCE="$(readlink -f "$BOOT_SOURCE" 2>/dev/null || true)"
[[ -n "$BOOT_SOURCE" && -b "$BOOT_SOURCE" ]] || die "Cannot identify installer media"
PARENT="$(lsblk -dnro PKNAME "$BOOT_SOURCE" 2>/dev/null | head -n1 || true)"
BOOT_DISK="/dev/${PARENT:-$(basename "$BOOT_SOURCE")}"
mapfile -t IMAGES < <(find /run/live/medium /lib/live/mount/medium /media /mnt -type f \( -name 'haos_generic-x86-64-*.img' -o -name 'haos_generic-x86-64-*.img.xz' \) 2>/dev/null | sort -u)
(("${#IMAGES[@]}" > 0)) || die "Copy one HAOS generic-x86-64 .img/.img.xz into haos-images/ on a mounted USB data volume"
if (("${#IMAGES[@]}" > 1)); then
  for i in "${!IMAGES[@]}"; do echo "$((i+1))) ${IMAGES[$i]}"; done
  read -rp "Choose image: " x; [[ "$x" =~ ^[0-9]+$ ]] && ((x>0 && x<=${#IMAGES[@]})) || die "Bad image choice"; IMAGE="${IMAGES[$((x-1))]}"
else IMAGE="${IMAGES[0]}"; fi
if [[ -f "${IMAGE}.sha256" ]]; then (cd "$(dirname "$IMAGE")" && sha256sum -c "$(basename "$IMAGE").sha256") || die "SHA256 mismatch"
else read -rp "No checksum. Type CONTINUE: " x; [[ "$x" == CONTINUE ]] || die "Cancelled"; fi
declare -a D=()
echo "Destination disks:"
while read -r name type size model serial tran rm ro; do
  [[ "$type" == disk && "$rm" == 0 && "$ro" == 0 ]] || continue
  dev="/dev/$name"; [[ "$(readlink -f "$dev")" != "$(readlink -f "$BOOT_DISK")" ]] || continue
  lsblk -nrpo MOUNTPOINT "$dev" | grep -qE '^/' && continue
  D+=("$dev"); printf '%d) %s %s %s %s\n' "${#D[@]}" "$dev" "$size" "$model" "$serial"
done < <(lsblk -dnro NAME,TYPE,SIZE,MODEL,SERIAL,TRAN,RM,RO)
(("${#D[@]}" > 0)) || die "No eligible disk"
read -rp "Disk number: " n; [[ "$n" =~ ^[0-9]+$ ]] && ((n>0 && n<=${#D[@]})) || die "Invalid selection"
TARGET="$(readlink -f "${D[$((n-1))]}")"
lsblk -dno NAME,MODEL,SERIAL,SIZE,TRAN "$TARGET"
read -rp "Type $TARGET to erase it: " x; [[ "$x" == "$TARGET" ]] || die "Confirmation mismatch"
read -rp "Type ERASE-AND-INSTALL: " x; [[ "$x" == ERASE-AND-INSTALL ]] || die "Cancelled"
[[ "$(readlink -f "$TARGET")" != "$(readlink -f "$BOOT_DISK")" ]] || die "Refuse to erase installer USB"
if lsblk -nrpo MOUNTPOINT "$TARGET" | grep -qE '^/'; then die "Mounted target"; fi
if [[ "$IMAGE" == *.xz ]]; then xz -dc "$IMAGE" | dd of="$TARGET" bs=4M iflag=fullblock status=progress conv=fsync
else dd if="$IMAGE" of="$TARGET" bs=4M iflag=fullblock status=progress conv=fsync; fi
sync; blockdev --rereadpt "$TARGET" || true
echo "Image written. Remove installer USB and reboot."
read -rp "Reboot now? [y/N]: " x; [[ "$x" =~ ^[Yy]$ ]] && systemctl reboot
