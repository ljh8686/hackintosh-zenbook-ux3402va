#!/bin/bash
HERE="$(cd "$(dirname "$0")"; pwd)"
echo "本操作将：安装 LatSOF 麦克风驱动 → 重建内核缓存 → 需要重启。"
echo "会弹出一次管理员密码框，请输入你的密码。"
osascript -e "do shell script \"bash '$HERE/install-root.sh'\" with administrator privileges"
echo; read -n1 -p "按任意键关闭窗口…"
