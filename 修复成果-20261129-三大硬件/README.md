# ASUS Zenbook UX3402VA 黑苹果 — 三大硬件修复成果（2026-11-29）

机型：ASUS Zenbook UX3402VA（i9-13900H / Iris Xe 8086:A7A0 / macOS 26.7.3 / OpenCore / SMBIOS MacBookPro16,2）
适用：macOS 26 (Tahoe) 系列，内置 ESP 为 `disk0s1`（卷名 SYSTEM）。

今日一举修好三件套：**内置外放（CS35L41）48kHz**、**内置麦克风（Raptor Lake DSP 8086:51CA，LatSOF）**、**触控板（I2C-HID，ASUE120C）**。

---

## 01 内置外放（CS35L41）无声 → 48kHz 修复  `01-音频外放-48k/`
- 根因：功放（CS35L41B）只接受 **48000Hz** 音频流；系统内建输出默认 44100Hz/24bit，功放回 `UNSUPPORTED_STREAM_FORMAT` → 无声。
- 修法：把内建输出的 **stream physical format + nominal sample rate 锁到 48000/24bit/2ch**。
- 持久化：`~/.local/bin/audio48k.py` + LaunchAgent `com.dsh.audio48k`（登录自启，每 20s 校一次），日志 `/tmp/audio48k.log`。
- 一键部署：`安装-48k外放.command`。
- 关键坑：CoreAudio 的 fourcc 常量是**大端**（`int.from_bytes(s.encode(),'big')`），用小端会全部返回 `'what'/2003332927` 假错误。

## 02 内置麦克风无声 → LatSOF-Audio（Raptor Lake DSP）  `02-麦克风-LatSOF/`
- 根因：内置麦是 **DMIC**，挂在 Intel 音频 DSP(cAVS, `8086:51CA`)，**不走 ALC294 codec**；Tahoe 移除了 AppleHDA 的 mic 通路。
- 旧方案 IntelSSTDMIC 无效：`probe()` 只认 0x51c8/51c9/51cc/51cd，不认 0x51ca；即使 `-sstdmicforce` 附着，`DspAlive=False`（`AppleHDAEngineInput::initHardware` 钩子在 26.7.3 装不上）。
- 正解：自编译 **LatSOF-Audio**（RPL 固件 sof-rpl.ri=sof-bin v2.2.6 的 ADL 签名固件；控制器加 `0x51CA`）。
- 验证：`ioreg -r -c LatSOFAudioDevice` → `Status=OK / FW-Ready=OK / IPC-Test=ROUND-TRIP OK / Topology=8 OK,0 FAIL`；采集 48kHz/2ch，RMS 持续 0.02~0.09、PEAK 0.68 = 真实人声。
- 前置：`DisableIoMapper=true`；kext 必须从 **/Library/Extensions** 加载（不能走 OpenCore Kernel.Add）。
- 安装：`一键安装麦克风.command`（装 kext + 建默认输入 LaunchAgent）；回滚 `一键回滚麦克风.command`。

## 03 触控板不动 → ACPI `_CRS` 修复  `03-触控板-ACPI/`
- 根因两层：①DSDT 的 TPD0 `_CRS` 被 OSYS 门控，macOS 下只返回老式中断 `SBFI`，不含 `I2cSerialBusV2` → `VoodooI2CDeviceNub` 拿不到 I2C → `!registered`；②配套 `SSDT-TPD0CRS.aml` 文件头有 4 个垃圾字节 `a0 4d 04 00`，整表被 macOS 丢弃。
- 修法：①重建 `SSDT-TPD0CRS.aml`（148B，`sum=0`，返回 SBFB+SBFG → I2C 0x15）②直接改 DSDT 把 TPD0 `_CRS`→`XCRS`（偏移 420765，1 字节，重算校验和）③`boot-args` 加 `-vi2c-force-polling`。
- 验证：`VoodooI2CDeviceNub` registered、`Interrupt Mode=Polling`、`i2cAddress=21`，链到 `AppleMultitouchDevice`（原生多点触控板，手势页可用）。
- 文件：`SSDT-TPD0CRS.aml`（工作版）、`DSDT.aml.rollback`、`config.plist.rollback-tpd0`、`一键修复触控板.command`、`apply-touchpad-acpi.py`。
- **重要**：见同目录 `触控板-ACPI修复-最终成功-20261129.md` 里的"三指拖移与三指手势互斥""手势测试前提"两节。

---

## 通用注意
- 所有 EFI/系统级改动都在**内置 ESP(disk0s1)**上做；**不要动 1401 U 盘启动盘**（它是救援盘）。
- 内置 ESP 偶尔 FAT 脏挂不上：`fsck_msdos -y /dev/disk0s1 && diskutil mount disk0s1`（需管理员）。
- 触控板驱动只在开机读一次手势配置；改手势请在**系统设置→触控板**里改（即时）或重启。
- 回滚：各子目录均带 rollback；触控板回滚=拷回 `DSDT.aml.rollback` 与 `config.plist.rollback-tpd0`。

## 相关仓库
- GitHub `ljh8686/hackintosh-zenbook-ux3402va`（本次同步到 `修复成果-20261129-三大硬件/`）
- 集显加速见 `修复成果-20261128/`（NootedGreen）。
