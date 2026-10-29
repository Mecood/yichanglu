#!/bin/zsh
set -eu
project_dir="${0:A:h}"
for godot_bin in /Applications/Godot.app/Contents/MacOS/Godot /opt/homebrew/bin/godot /usr/local/bin/godot; do
  if [[ -x "$godot_bin" ]]; then
    exec "$godot_bin" --path "$project_dir"
  fi
done
print "未找到 Godot 4.7.2。请先安装 Godot，再双击此文件。"
read -r "reply?按回车关闭。"
exit 1
