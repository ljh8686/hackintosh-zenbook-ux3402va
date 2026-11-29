#!/bin/bash
# 一键修复内置麦克风（IntelSSTDMIC 不认 0x51ca）——追加 -sstdmicforce -sstdmicadl -sstdmicdbg
# 2026-11-29
set -u
TS=$(date +%Y%m%d-%H%M%S)
echo "======================================================"
echo " 内置麦克风一键修复（写入 boot-args）"
echo "======================================================"

echo "== 1/4 挂载内置 ESP（会弹一次管理员密码）=="
if [ ! -d /Volumes/SYSTEM/EFI ]; then
  osascript -e 'do shell script "diskutil mount disk0s1" with administrator privileges' || { echo "挂载失败"; exit 1; }
fi
CFG=/Volumes/SYSTEM/EFI/OC/config.plist
[ -f "$CFG" ] || { echo "找不到 $CFG"; exit 1; }

echo "== 2/4 备份 =="
mkdir -p "$HOME/EFI-bak"
BAK="$HOME/EFI-bak/SYSTEM-config-before-mic-force-$TS.plist"
cp "$CFG" "$BAK"
echo "备份: $BAK"

echo "== 3/4 写入 -sstdmicforce -sstdmicadl -sstdmicdbg =="
/usr/bin/python3 - "$CFG" <<'PY'
import plistlib,sys
p=sys.argv[1]; d=plistlib.load(open(p,'rb'))
add=d['NVRAM']['Add']
key=[k for k,v in add.items() if isinstance(v,dict) and 'boot-args' in v][0]
v=add[key]; s=v['boot-args']; s=s.decode() if isinstance(s,bytes) else s
for a in ['-sstdmicforce','-sstdmicadl','-sstdmicdbg']:
    if a not in s.split(): s=s.rstrip()+' '+a
v['boot-args']=s
plistlib.dump(d,open(p,'wb'))
print('OK  boot-args(%d):'%len(s)); print(s)
PY

echo "== 4/4 校验 =="
if plutil -lint "$CFG"; then
  echo
  echo "✅ 完成！请【完全关机 → 再开机】（不是重启），进系统后测内置麦克风。"
else
  echo "❌ lint 失败，请用备份回滚: $BAK"
fi
echo
read -n1 -p "按任意键关闭此窗口..."
