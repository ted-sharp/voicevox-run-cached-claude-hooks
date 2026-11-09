#!/usr/bin/env bash
# install.sh で ~/.claude に組み込んだものを取り除く (settings.json の実行前の内容は settings.json.bak に保存)

set -eu
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"

if [[ -f $settings ]]; then
  cp "$settings" "$settings.bak"
  jq "$jq_defs"'
    reduce ("SessionStart", "Stop", "Notification") as $e (.;
      if .hooks[$e] then .hooks[$e] = without_ours(.hooks[$e]) | if .hooks[$e] == [] then del(.hooks[$e]) else . end
      else . end)
    | if .hooks == {} then del(.hooks) else . end
  ' "$settings.bak" >"$settings.tmp"
  mv "$settings.tmp" "$settings"
  echo "取り除きました ($settings)"
fi

remove_legacy_import
rm -f "$repo/.character"
