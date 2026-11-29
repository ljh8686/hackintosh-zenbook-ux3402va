#!/bin/bash
HERE="$(cd "$(dirname "$0")"; pwd)"
echo "回滚：删除 LatSOF 驱动并重建缓存（恢复 IntelSSTDMIC）。"
osascript -e "do shell script \"bash '$HERE/rollback-root.sh'\" with administrator privileges"
echo; read -n1 -p "按任意键关闭窗口…"
