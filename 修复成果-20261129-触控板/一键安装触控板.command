#!/bin/bash
# 双击运行：一键安装触控板（会弹窗要求输入管理员密码）
DIR="$(cd "$(dirname "$0")" && pwd)"
echo "== 触控板 Movesxml VoodooI2C 3.1.1 安装 =="
echo "目录: $DIR"
osascript -e "do shell script \"bash '$DIR/install-touchpad.sh'\" with administrator privileges" || {
  echo "安装失败或被取消。"; read -n1 -p "按任意键关闭..."; exit 1; }
echo
echo "安装完成 ✅  请【重启】后测试触控板。"
echo "若无效果：双击同目录的 rollback-touchpad.command 还原。"
read -n1 -p "按任意键关闭..."
