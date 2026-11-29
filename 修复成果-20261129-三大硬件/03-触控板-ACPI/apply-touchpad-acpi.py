#!/usr/bin/env python3
# 触控板 I2C-HID 修复：DSDT 的 TPD0._CRS 改名 XCRS + 放置 SSDT-TPD0CRS.aml + boot-args -vi2c-force-polling
# 只改内置 ESP(disk0s1) 的 EFI/OC，不碰 U 盘启动盘。
import plistlib, shutil, os, sys, time
ESP = '/Volumes/SYSTEM'
ACPI = ESP + '/EFI/OC/ACPI'
CFG  = ESP + '/EFI/OC/config.plist'
STAGE = os.path.dirname(os.path.abspath(__file__))

if not os.path.exists(CFG):
    sys.exit('未找到 %s —— 请先挂载内置 ESP(disk0s1)' % CFG)

ts = time.strftime('%Y%m%d-%H%M%S')
# 1) 放 SSDT
shutil.copy(os.path.join(STAGE,'SSDT-TPD0CRS.aml'), os.path.join(ACPI,'SSDT-TPD0CRS.aml'))
print('[1] 已放置 SSDT-TPD0CRS.aml')

# 2) DSDT: _CRS -> XCRS （仅 TPD0 那一处 14 2c 5f 43 52 53）
dsdt = os.path.join(ACPI,'DSDT.aml')
d = bytearray(open(dsdt,'rb').read())
pat_old = b'\x14\x2c\x5f\x43\x52\x53'   # 14 2c _ C R S
pat_new = b'\x14\x2c\x58\x43\x52\x53'   # 14 2c X C R S
if d.find(pat_old) != -1:
    rb = os.path.join(ACPI,'DSDT.aml.rollback')
    if not os.path.exists(rb):
        shutil.copy(dsdt, rb); print('    已备份 DSDT.aml.rollback')
    i = d.find(pat_old); d[i:i+6] = pat_new
    d[9] = 0; d[9] = (256 - (sum(d) % 256)) % 256   # 重算 ACPI 校验和
    open(dsdt,'wb').write(d)
    print('[2] DSDT 已改 _CRS->XCRS @%d，校验和已重算' % i)
elif d.find(pat_new) != -1:
    print('[2] DSDT 已是 XCRS，跳过')
else:
    print('[2] 警告：未找到 _CRS 模式，DSDT 可能已不同，跳过')

# 3) config：启用 SSDT、关闭旧的 SBFI->SBFG patch、boot-args 加 -vi2c-force-polling
bak = os.path.join(ESP,'EFI/OC/config.plist.rollback-tpd0')
if not os.path.exists(bak): shutil.copy(CFG, bak); print('    已备份 config.plist.rollback-tpd0')
cfg = plistlib.load(open(CFG,'rb'))
found = False
for e in cfg['ACPI']['Add']:
    if e.get('Path') == 'SSDT-TPD0CRS.aml':
        e['Enabled'] = True; found = True
if not found:
    cfg['ACPI']['Add'].append({'Comment':'TPD0 _CRS override (SBFB+SBFG)','Enabled':True,'Path':'SSDT-TPD0CRS.aml'})
for p in cfg['ACPI'].get('Patch', []):
    c = p.get('Comment') or ''
    if ('SBFI' in c) or ('SBFG' in c) or ('XCRS' in c):
        p['Enabled'] = False
for k,v in cfg['NVRAM']['Add'].items():
    if 'boot-args' in v:
        s = v['boot-args']; s = s.decode() if isinstance(s,bytes) else s
        if '-vi2c-force-polling' not in s.split():
            s = s + ' -vi2c-force-polling'; v['boot-args'] = s
        print('[3] boot-args:', s)
plistlib.dump(cfg, open(CFG,'wb'))
print('完成。请完全重启后测试触控板（双指滚动/三指上滑/三指左右需≥2个桌面）。')
