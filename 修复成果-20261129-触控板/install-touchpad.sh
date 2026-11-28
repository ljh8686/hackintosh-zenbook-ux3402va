#!/bin/bash
# 触控板修复：Movesxml VoodooI2C 3.1.1 整套替换（Raptor/Alder Lake-P, macOS Tahoe）
# 用法：sudo bash install-touchpad.sh   （或双击 一键安装触控板.command）
set -euo pipefail
STAGE="$(cd "$(dirname "$0")" && pwd)"
ESP="/Volumes/SYSTEM"
LOG(){ echo "[$(date +%H:%M:%S)] $*"; }

if [ ! -d "$ESP/EFI/OC" ]; then
  LOG "挂载内置 ESP disk0s1 ..."
  diskutil mount disk0s1 >/dev/null 2>&1 || true
  sleep 1
fi
[ -d "$ESP/EFI/OC" ] || { echo "ERROR: 找不到 $ESP/EFI/OC（请确认 disk0s1 已挂载为 SYSTEM）"; exit 1; }

CFG="$ESP/EFI/OC/config.plist"
KX="$ESP/EFI/OC/Kexts"
TS=$(date +%Y%m%d-%H%M%S)
BK="$STAGE/original-backup-$TS"
mkdir -p "$BK"
cp "$CFG" "$BK/config.plist"
LOG "备份 config -> $BK/config.plist"
for d in VoodooI2C.kext VoodooI2CHID.kext; do
  [ -d "$KX/$d" ] && cp -R "$KX/$d" "$BK/" && LOG "备份 $d"
done

[ -d "$STAGE/kexts/VoodooI2C.kext" ]        || { echo "ERROR: 缺 $STAGE/kexts/VoodooI2C.kext"; exit 1; }
[ -d "$STAGE/satellites/VoodooI2CHID.kext" ]|| { echo "ERROR: 缺 $STAGE/satellites/VoodooI2CHID.kext"; exit 1; }

rm -rf "$KX/VoodooI2C.kext" "$KX/VoodooI2CHID.kext"
cp -R "$STAGE/kexts/VoodooI2C.kext" "$KX/"
cp -R "$STAGE/satellites/VoodooI2CHID.kext" "$KX/"
LOG "已替换 VoodooI2C.kext(3.1.1) + VoodooI2CHID.kext"

/usr/bin/python3 - "$CFG" "$KX" <<'PY'
import sys, plistlib, os
cfg, kx = sys.argv[1], sys.argv[2]
d = plistlib.load(open(cfg,'rb'))
order = [
 "VoodooI2C.kext/Contents/PlugIns/VoodooI2CServices.kext",
 "VoodooI2C.kext/Contents/PlugIns/VoodooGPIO.kext",
 "VoodooI2C.kext/Contents/PlugIns/VoodooInput.kext",
 "VoodooI2C.kext",
 "VoodooI2CHID.kext",
]
def norm(bp): return bp.replace('\\','/')
add = d['Kernel']['Add']
def is_family(bp):
    bp = norm(bp)
    return bp.startswith('VoodooI2C') or bp.startswith('VoodooI2CHID')
idx=None; kept=[]
for e in add:
    bp = norm(e.get('BundlePath',''))
    if is_family(bp):
        if idx is None: idx=len(kept)
        continue
    kept.append(e)
if idx is None: idx=len(kept)
newent=[]
for bp in order:
    info = plistlib.load(open(os.path.join(kx,bp,'Contents','Info.plist'),'rb'))
    exe = info.get('CFBundleExecutable')
    newent.append({'Arch':'Any','BundlePath':bp,'Comment':'',
        'Enabled':True,'MaxKernel':'','MinKernel':'',
        'PlistPath':bp+'/Contents/Info.plist',
        'ExecutablePath':(bp+'/Contents/MacOS/'+exe) if exe else ''})
    print('  +', bp, 'exe=', exe)
d['Kernel']['Add'] = kept[:idx] + newent + kept[idx:]
plistlib.dump(d, open(cfg,'wb'))
print('Kernel.Add 总条目:', len(d['Kernel']['Add']))
PY

plutil -lint "$CFG"
LOG "完成。请重启后测试触控板；如无效果用 rollback-touchpad.sh 还原。"
