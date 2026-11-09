#!/usr/bin/env bash
# キャラクターの一覧を表示する (* が今選んでいるもの)

set -u
source "$(dirname "${BASH_SOURCE[0]}")/config.sh"

echo "  名前         話者  キャラクター"
for json in "$repo"/characters/*/character.json; do
  id=$(basename "$(dirname "$json")")
  mark=" "; [[ $id == "$character" ]] && mark="*"
  printf '%s %-12s %4s  %s\n' "$mark" "$id" "$(jq -r '.speaker' "$json")" "$(jq -r '.name' "$json")"
done
