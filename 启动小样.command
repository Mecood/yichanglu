#!/bin/zsh
set -eu
project_dir="${0:A:h}"
for godot_bin in /Applications/Godot.app/Contents/MacOS/Godot /opt/homebrew/bin/godot /usr/local/bin/godot; do
  if [[ -x "$godot_bin" ]]; then
    if ! engine_version="$("$godot_bin" --version 2>/dev/null)"; then
      continue
    fi
    if [[ "$engine_version" != 4.7.2 && "$engine_version" != 4.7.2.* ]]; then
      print "跳过 Godot $engine_version：此项目使用 4.7.2。"
      continue
    fi
    exec "$godot_bin" --path "$project_dir"
  fi
done
print "未找到 Godot 4.7.2。请先安装 Godot，再双击此文件。"
read -r "reply?按回车关闭。"
exit 1
