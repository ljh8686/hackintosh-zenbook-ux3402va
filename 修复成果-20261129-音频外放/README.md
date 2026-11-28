# 内置扬声器（Cirrus CS35L41）48kHz 修复 —— 2026-11-29

## 结论
内置扬声器无声的根因是**采样率**：内建输出默认 44100Hz，而 CS35L41 功放按 48000Hz 调校、只接收 48kHz 的 HDA 流，播放时功放以 `UNSUPPORTED_STREAM_FORMAT` 拒收 → 无声。把内建输出强制为 48000Hz/24bit 后即可正常外放。

## 文件
- `音频外放-48k修复-20261129.md`：完整诊断与修法说明
- `scripts/audio48k.py`：把默认输出锁到 48kHz 的幂等脚本（用 `/usr/bin/python3`，已是 48k 则跳过）
- `launchagents/com.dsh.audio48k.plist`：开机自启守护（RunAtLoad + 每 20s 复查），防止重启/睡眠后掉回 44.1k

## 部署
```bash
mkdir -p ~/.local/bin ~/Library/LaunchAgents
cp scripts/audio48k.py ~/.local/bin/
cp launchagents/com.dsh.audio48k.plist ~/Library/LaunchAgents/
chmod +x ~/.local/bin/audio48k.py
launchctl bootstrap gui/$(id -u) ~/Library/LaunchAgents/com.dsh.audio48k.plist
```

## 验证
- `system_profiler SPAudioDataType` 内建输出 → Current SampleRate: 48000
- `ioreg -rn CirrusAudioFixup | grep HDA_Last_Stream` → `rate_hz=48000 ... compatible=1`
- 播放任意音频应能听到声音。

## 适用
ASUS Zenbook UX3402VA / Cirrus CS35L41 功放；同款功放的黑苹果可参考。耳机（Realtek ALC294）不受影响、无需改动。
