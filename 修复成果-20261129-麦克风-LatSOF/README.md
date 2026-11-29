# 内置麦克风（Raptor Lake DSP 8086:51CA）修复包 — LatSOF-Audio

> 机型：ASUS Zenbook UX3402VA 黑苹果 / macOS 26.7.3 (25G342)
> 日期：2026-11-29 ｜ 状态：**已构建完成，待安装 + 冷启动验证**

## 为什么之前怎么弄都没声

1. 这台机的内置麦是 **数字麦克风(DMIC) 直接接在 Intel 音频 DSP (cAVS/SST) 上**，不是接 Realtek ALC294。AppleALC 只管 codec（外放/耳机正常），**根本走不到 DMIC**，任何 layout-id 都没用。
2. 之前试的 `IntelSSTDMIC`（qqaoshi888）虽然能加载，但实测 `DspActive=True / DspAlive=False / HookRouteOk=2`：`AppleHDAEngineInput::initHardware` 生命周期钩子在本机 AppleHDA(26.7.3) 上**没装上**，DSP 固件从不加载 → 永远无声。这是它在 macOS 26 上的兼容问题，不是参数能救的。

## 本方案

用 **LatSOF-Audio**（把 Linux 的 Sound Open Firmware 启动流程搬进 macOS kext），直接把 DSP 点亮，独立发布一个 "LatSOF DMIC capture" 输入设备；AppleHDA 继续负责外放/耳机，互不干扰。

- 源码基线：`macintelk/LatSOFAudio`（Tiger Lake fork）
- 参考移植：`chxnathanaels/RaptorLake_IntelDSP_Hackintosh`（ThinkPad T14 Gen4，同为 `8086:51CA`）
- 本机改动（已编译进本包的 kext）：
  1. `LatSOFAudioDevice.cpp` 控制器匹配加入 `|| did == 0x51CA`
  2. `sof_firmware_embed.s` 内嵌固件改为 `sof-rpl.ri`
  3. `Firmware/sof-rpl.ri` = **sof-bin v2.2.6 的 `intel-signed/sof-adl.ri`**（RPL 复用 ADL 签名固件；525056B，编译后 `__sof_fw` 段大小一致）
- 构建：`/Library/Developer/CommandLineTools` 下 `clang 21`，`kext/build.sh` 成功产出 `com.hackintosh.LatSOFAudio`。

## 前置条件（本机已满足）
- OpenCore `Kernel → Quirks → DisableIoMapper = true`（否则 VT-d 挡住 DSP 的 DMA）
- AppleALC 正常（外放/耳机）
- `/Library/Extensions` 第三方 kext 可用（本机 NootedGreen 等已在此加载）

## 安装（二选一）

**A. 双击（推荐）**：双击 `一键安装麦克风.command` → 输入一次管理员密码 → 脚本自动：挂内置 ESP、禁用 IntelSSTDMIC（避免抢 DSP）、把 kext 装进 `/Library/Extensions`、重建 AuxKC（含全部 L/E kext，GPU 不受影响）。看到 `AuxKC_OK` 才继续。
然后 **完全关机 → 再开机（冷启动）**。

**B. 手动**：
```
sudo cp -R LatSOFAudio.kext /Library/Extensions/
sudo chown -R root:wheel /Library/Extensions/LatSOFAudio.kext
A=(); for k in /Library/Extensions/*.kext; do A+=(-p "$k"); done
sudo kmutil create -n aux -z -V release -r /Library/Extensions --allow-missing-kdk "${A[@]}" \
  -B /System/Library/KernelCollections/BootKernelExtensions.kc \
  -S /System/Library/KernelCollections/SystemKernelExtensions.kc \
  -A /Library/KernelCollections/AuxiliaryKernelExtensions.kc --no-authentication
sudo chmod 0644 /Library/KernelCollections/AuxiliaryKernelExtensions.kc
```
> 注意：本 kext 依赖 IOAudioFamily，**必须从 `/Library/Extensions` 加载，不能走 OpenCore Kernel→Add**（会被静默丢弃）。

## 验证
```
kmutil showloaded --list-only | grep -i latsof
ioreg -lw0 -r -c LatSOFAudioDevice | grep -iE '"Status"|FW-Ready|IPC-Test|Topology'
```
期望：`Status=OK`、`FW-Ready=OK`、`IPC-Test=ROUND-TRIP OK`、`Topology=8 OK, 0 FAIL`。
然后 系统设置→声音→输入，选 "Internal Microphone"（ioreg 里叫 "LatSOF DMIC capture"），对着说话看电平条。
若某 App 录到静音：⌘Q 完全退出再开（麦克风权限在启动时判定）。

## 回滚
双击 `一键回滚麦克风.command`（删除 kext、重建 AuxKC、重新启用 IntelSSTDMIC）。
急停：运行中 `sudo sysctl -w kern.latsof_lab="auto=0"`；开机禁用它可在 boot-args 加 `latsof-auto=0`；进不去系统用 OpenCore 选 **Shift 安全模式**（跳过 /Library/Extensions）。

## 已知风险
- 该 kext 会借用 AppleHDA 一个输出 DMA 引擎来装载固件，日志可能出现 `SD7 still programmed...`，长时播放未充分验证。
- 首次在 macOS 上加载第三方 kext 可能需要"降低安全性/允许"；本机已有 NootedGreen 在 L/E 正常加载，通常无需额外操作。
- 尚未在本机冷启动实测（写此包时未重启）。若 `Status != OK`，把 ioreg 的 LatSOFAudioDevice 段发我。

## 重新构建
```
cd kext
cp /path/sof-rpl.ri LatSOFAudio/Firmware/sof-rpl.ri
zsh build.sh
```
