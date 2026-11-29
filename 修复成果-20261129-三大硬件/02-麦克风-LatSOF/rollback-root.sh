#!/bin/bash
set -u
PATH=/usr/bin:/bin:/usr/sbin:/sbin
TS=$(date +%Y%m%d-%H%M%S)
mkdir -p /Users/longjinghua/EFI-bak
echo "[1/3] 删除 /Library/Extensions/LatSOFAudio.kext"
rm -rf /Library/Extensions/LatSOFAudio.kext
echo "[2/3] 重建 AuxKC"
A=(); for k in /Library/Extensions/*.kext; do A+=(-p "$k"); done
/usr/bin/kmutil create -n aux -z -V release -r /Library/Extensions --allow-missing-kdk "${A[@]}" \
  -B /System/Library/KernelCollections/BootKernelExtensions.kc \
  -S /System/Library/KernelCollections/SystemKernelExtensions.kc \
  -A /Library/KernelCollections/AuxiliaryKernelExtensions.kc --no-authentication \
  && chmod 0644 /Library/KernelCollections/AuxiliaryKernelExtensions.kc && echo "  AuxKC_OK" || echo "  !! AuxKC 失败"
echo "[3/3] 恢复 IntelSSTDMIC（可选，把之前的麦克风驱动重新启用）"
/usr/sbin/diskutil mount disk0s1 >/dev/null 2>&1 || true
CFG=/Volumes/SYSTEM/EFI/OC/config.plist
if [ -f "$CFG" ]; then
  cp "$CFG" "/Users/longjinghua/EFI-bak/SYSTEM-config-before-latsof-rollback-$TS.plist"
  /usr/bin/python3 - "$CFG" <<'PY'
import plistlib,sys
p=sys.argv[1]; d=plistlib.load(open(p,'rb'))
for e in d['Kernel']['Add']:
    if 'IntelSSTDMIC' in e.get('BundlePath',''): e['Enabled']=True
plistlib.dump(d,open(p,'wb')); print('  IntelSSTDMIC re-enabled')
PY
fi
echo "===== 回滚完成，重启生效 ====="
