#!/bin/bash
# 一键安装/修复 内置扬声器 48kHz 外放（Cirrus CS35L41）
set -e
HERE="$(cd "$(dirname "$0")" && pwd)"
mkdir -p "$HOME/.local/bin" "$HOME/Library/LaunchAgents"
cp "$HERE/audio48k.py" "$HOME/.local/bin/audio48k.py"
cp "$HERE/com.dsh.audio48k.plist" "$HOME/Library/LaunchAgents/com.dsh.audio48k.plist"
chmod +x "$HOME/.local/bin/audio48k.py"
launchctl bootout gui/$(id -u)/com.dsh.audio48k 2>/dev/null || true
launchctl bootstrap gui/$(id -u) "$HOME/Library/LaunchAgents/com.dsh.audio48k.plist"
/usr/bin/python3 "$HOME/.local/bin/audio48k.py" || true
echo "完成：内建输出应已锁到 48000Hz。播放任意音频试听。"
