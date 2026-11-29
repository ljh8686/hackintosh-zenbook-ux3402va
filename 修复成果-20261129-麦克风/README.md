# 内置麦克风（IntelSSTDMIC）无声 — 根因与修复（2026-11-29）

## 一句话结论
驱动 `IntelSSTDMIC 1.0.3` **确实加载了，但从未创建 IOService**。原因：它的 PCI 探测函数 `probe()` 内部只认 `0x51c8/0x51c9/0x51cc/0x51cd` 这几个 Alder Lake 声卡 ID，**不认本机 Raptor Lake-H 的 `0x51ca`**，于是 `probe` 直接返回 0（不附着）→ 没有麦克风。且这条日志默认不打印，所以看起来"像驱动没生效"。

## 证据（反汇编 IntelSSTDMIC 二进制）
- `detectPlatform`：`bt` 位图 `0x33` → 只认 `0x51c8/0x51c9/0x51cc/0x51cd`；`0x51ca/0x51cb` 不在内 → platform 保持 0。
- `probe`：platform==0 时，只有带 `-sstdmicforce` 才强制附着（platform=2，日志 "forced attach on unlisted PCI id 8086:51ca"），否则打印 "unrecognised PCI id 8086:51ca, not attaching" 并 **return 0**。
- 现场佐证：`kextstat` 显示已加载（UUID `CE64AC43-B31B-332D-9DED-1423F88C8547`），但 `ioreg` 无 `<class IntelSSTDMIC>` 节点、`IOKitDiagnostics` 里 `IntelSSTDMIC=0`；两个 `AppleHDAEngineInput` 正常存在。

## 修复（唯一改动 = boot-args）
在内置 ESP 的 `config.plist` → NVRAM boot-args 追加：
```
-sstdmicforce -sstdmicadl -sstdmicdbg
```
（保留原有 `-sstdmiclayout=4`）含义：force=未列出的 PCI id 也附着；adl=强制 ADL 平台族（engine adl、固件 sof-adl.ri、48kHz）；dbg=打印探测/布局日志便于确认。

### 已经做好的
- 1401 U 盘 `/Volumes/1401/EFI/OC/config.plist` 已写入这 3 个参数（267 字符，`plutil -lint` OK）。备份：`~/EFI-bak/1401-config-before-mic-force-20261129-105619.plist`。
- 内置 ESP 当时未挂载，写它需管理员密码，故已生成一键脚本。

### 你要做的（二选一）
- **A（推荐）**：双击 `麦克风-force-adl/一键修复麦克风.command`，输入一次开机密码 → 完成后**完全关机再开机** → 进系统测麦克风。
- **B**：跟我说一句"输密码"，我在本对话里帮你跑（会弹一次密码框）。

## 验证
1. `ioreg -l | grep -i IntelSSTDMIC` 应能看到服务节点。
2. `log show --last 3m --predicate 'eventMessage CONTAINS "IntelSSTDMIC"'` 应出现 "forced attach on unlisted PCI id 8086:51ca" 和 "created ... from layout 4"。
3. 系统设置 → 声音 → 输入 → 选"内建麦克风"，用"语音备忘录"录 5 秒看有没有波形。

## 回滚
用同目录下 `~/EFI-bak/...before-mic-force-*.plist` 覆盖回去，或手动删掉这三个 boot-arg。

## 若仍无声（Plan B：LatSOF-Audio）
- `pokipoi/LatSOF-Audio`（cAVS 1.8 / Comet Lake 已验证）+ ADL 移植分支 `artem3333kot/LatSOF-Audio-ADL`（0x51c8、cAVS 2.x、Tahoe、与 SimpleHDA 共存）。
- 思路：内核级把 Sound Open Firmware 固件灌入 cAVS DSP，直接产原生 IOAudio 输入。需 Xcode CLT 编译 + `sof-adl.ri` + `DisableIoMapper=true`。工程量大，作后备。

## 触控板（附带）
`Movesxml VoodooI2C 3.1.1` 已备好：双击 `触控板-Movesxml3.1.1/一键安装触控板.command` → 重启 → 测；无效用同目录 rollback。

---
## ✅ 验证结果（2026-11-29 11:55）
- 加 `-sstdmicforce -sstdmicadl` 重启后：`ioreg` 出现 `IntelSSTDMIC <class IntelSSTDMIC ... registered, matched, active>`（`childPublished` 11:50:48）→ 根因判断命中。
- 用 Swift/AVAudioEngine 从默认输入录 4 秒：`rate=48000.0 ch=2 frames=384000 RMS=0.0095 PEAK=0.759` → 麦克风在 **48kHz** 真实采到声音（修复前默认输入是 44.1k、无信号）。
- 结论：**内置麦克风已修复。** `-sstdmicdbg` 可保留也可日后删除（不影响功能）。
