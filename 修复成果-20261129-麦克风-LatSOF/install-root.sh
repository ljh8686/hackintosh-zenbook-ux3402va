#!/bin/bash
set -u
PATH=/usr/bin:/bin:/usr/sbin:/sbin
HERE="$(cd "$(dirname "$0")"; pwd)"
TS=$(date +%Y%m%d-%H%M%S)
mkdir -p /Users/longjinghua/EFI-bak
echo "[1/4] 挂载内置 ESP 并禁用 IntelSSTDMIC（避免两个驱动抢 DSP）"
/usr/sbin/diskutil mount disk0s1 >/dev/null 2>&1 || true
CFG=/Volumes/SYSTEM/EFI/OC/config.plist
if [ -f "$CFG" ]; then
  cp "$CFG" "/Users/longjinghua/EFI-bak/SYSTEM-config-before-latsof-$TS.plist"
  /usr/bin/python3 - "$CFG" <<'PY'
import plistlib,sys
p=sys.argv[1]; d=plistlib.load(open(p,'rb')); n=0
for e in d['Kernel']['Add']:
    if 'IntelSSTDMIC' in e.get('BundlePath',''):
        e['Enabled']=False; n+=1
if n: plistlib.dump(d,open(p,'wb'))
print('  IntelSSTDMIC 禁用条目数:',n)
PY
  plutil -lint "$CFG" >/dev/null 2>&1 && echo "  config lint OK" || echo "  !! config lint 失败"
else
  echo "  !! 未挂到 /Volumes/SYSTEM（稍后仍继续装 kext）"
fi

echo "[2/4] 安装 LatSOFAudio.kext 到 /Library/Extensions"
rm -rf /Library/Extensions/LatSOFAudio.kext
/usr/bin/ditto "$HERE/LatSOFAudio.kext" /Library/Extensions/LatSOFAudio.kext
chown -R root:wheel /Library/Extensions/LatSOFAudio.kext
find /Library/Extensions/LatSOFAudio.kext -type d -exec chmod 0755 {} \;
find /Library/Extensions/LatSOFAudio.kext -type f -exec chmod 0644 {} \;
chmod 0755 /Library/Extensions/LatSOFAudio.kext/Contents/MacOS/LatSOFAudio
echo "  done"

echo "[3/4] 重建 AuxKC（包含 /Library/Extensions 全部 kext，GPU 等不受影响）"
A=(); for k in /Library/Extensions/*.kext; do A+=(-p "$k"); done
if /usr/bin/kmutil create -n aux -z -V release -r /Library/Extensions --allow-missing-kdk "${A[@]}" \
    -B /System/Library/KernelCollections/BootKernelExtensions.kc \
    -S /System/Library/KernelCollections/SystemKernelExtensions.kc \
    -A /Library/KernelCollections/AuxiliaryKernelExtensions.kc --no-authentication; then
  chmod 0644 /Library/KernelCollections/AuxiliaryKernelExtensions.kc
  echo "  AuxKC_OK"
else
  echo "  !! AuxKC 失败 —— 不要重启，先运行回滚脚本或告知我"; exit 1
fi

echo "[4/4] 安装默认输入小工具到 /usr/local/bin（可选）"
if [ -f "$HERE/latsof-default-input" ]; then
  cp "$HERE/latsof-default-input" /usr/local/bin/latsof-default-input 2>/dev/null && chmod 0755 /usr/local/bin/latsof-default-input && echo "  已装 /usr/local/bin/latsof-default-input"
fi
echo "===== 完成。请【完全关机 → 开机】(冷启动)。开机后到 系统设置→声音→输入 选『Internal Microphone』对着说话看电平。 ====="
