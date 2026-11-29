# 内置麦克风修复（IntelSSTDMIC 尝试）— ⚠️ 结论已更正，未成功

> 2026-11-29。**此前"已修好"为误判**：把录音启动瞬间的瞬态 PEAK0.759 当成了人声。

## 实际情况
- IntelSSTDMIC 1.0.3 在加 `-sstdmicforce -sstdmicadl` 后确实能附着（服务已 published），
- 但 `ioreg` 显示 `DspActive=True / DspAlive=False / Streaming=False / HookRouteOk=2`：
  `AppleHDAEngineInput::initHardware` 生命周期钩子在本机 macOS 26.7.3 的 AppleHDA 上**没装上**，
  DSP 固件从不加载 → 仍然静音（实测 8 秒采集 PEAK≈0.0001）。

## 根因
内置麦是 DMIC，接在 Intel 音频 DSP(cAVS, `8086:51CA`)，不接 ALC294 codec；IntelSSTDMIC 在 macOS 26 上钩子不兼容。

## 新方案
改用自编译 LatSOF-Audio（RPL 固件），见目录 `修复成果-20261129-麦克风-LatSOF/`。
