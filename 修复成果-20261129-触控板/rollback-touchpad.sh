#!/bin/bash
# 触控板修复回滚：还原 config 与旧 VoodooI2C kext
set -euo pipefail
STAGE="$(cd "$(dirname "$0")" && pwd)"
ESP="/Volumes/SYSTEM"
[ -d "$ESP/EFI/OC" ] || { diskutil mount disk0s1 >/dev/null 2>&1 || true; sleep 1; }
[ -d "$ESP/EFI/OC" ] || { echo "ERROR: 找不到 $ESP/EFI/OC"; exit 1; }
BK=$(ls -dt "$STAGE"/original-backup-* 2>/dev/null | head -1 || true)
[ -n "${BK:-}" ] || { echo "ERROR: 没有找到 original-backup-* 备份"; exit 1; }
KX="$ESP/EFI/OC/Kexts"
cp "$BK/config.plist" "$ESP/EFI/OC/config.plist"
rm -rf "$KX/VoodooI2C.kext" "$KX/VoodooI2CHID.kext"
[ -d "$BK/VoodooI2C.kext" ] && cp -R "$BK/VoodooI2C.kext" "$KX/"
[ -d "$BK/VoodooI2CHID.kext" ] && cp -R "$BK/VoodooI2CHID.kext" "$KX/"
plutil -lint "$ESP/EFI/OC/config.plist"
echo "已从 $BK 还原。重启生效。"
