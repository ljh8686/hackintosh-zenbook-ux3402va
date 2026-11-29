#!/bin/bash
# 双击运行：修复触控板（DSDT _CRS->XCRS + SSDT + -vi2c-force-polling）
cd "$(dirname "$0")"
export PATH=/usr/bin:/bin:/usr/sbin:/sbin
if [ ! -f /Volumes/SYSTEM/EFI/OC/config.plist ]; then
  diskutil mount disk0s1 >/dev/null 2>&1 || osascript -e 'do shell script "diskutil mount disk0s1" with administrator privileges'
fi
if [ ! -f /Volumes/SYSTEM/EFI/OC/config.plist ]; then
  echo "内置 ESP 未挂载成功，可能 FAT 需要修复："
  osascript -e 'do shell script "fsck_msdos -y /dev/disk0s1; diskutil mount disk0s1" with administrator privileges'
fi
/usr/bin/python3 ./apply-touchpad-acpi.py
echo; read -n 1 -s -r -p "按任意键关闭..."
