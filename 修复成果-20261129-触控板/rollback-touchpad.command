#!/bin/bash
# 双击运行：回滚触控板修复（还原 config 与旧 kext）
DIR="$(cd "$(dirname "$0")" && pwd)"
osascript -e "do shell script \"bash '$DIR/rollback-touchpad.sh'\" with administrator privileges" || {
  echo "回滚失败或被取消。"; read -n1 -p "按任意键关闭..."; exit 1; }
echo "回滚完成。请重启。"
read -n1 -p "按任意键关闭..."
