#!/bin/sh
set -eu
TARGET_DIR="$1"
install -D -m 0755 "$BR2_EXTERNAL_SMART_HOME_INSTALLER_PATH/board/x86_64/rootfs-overlay/init" "$TARGET_DIR/init"
