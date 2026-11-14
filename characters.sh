#!/usr/bin/env bash
# キャラクターの一覧を表示する (* が今選んでいるもの)

set -u
source "$(dirname "${BASH_SOURCE[0]}")/config.sh"

# キャラクター名は全角なので、表示幅 (1 文字 2 桁) で埋める。話者は長さがまちまちなので最後の列に
echo "  名前         エンジン   キャラクター           話者"
for json in "$repo"/characters/*/character.json; do
  id=$(basename "$(dirname "$json")")
  mark=" "; [[ $id == "$character" ]] && mark="*"
  # read は連続したタブを 1 つにまとめるので、空になりうる話者を最後に置く
  IFS=$'\t' read -r engine name speaker < <(jq -r '[(.engine // "voicevox" | ascii_downcase), .name, .speaker] | @tsv' "$json")
  pad=$((22 - 2 * ${#name})); ((pad < 1)) && pad=1
  printf '%s %-12s %-10s %s%*s %s\n' "$mark" "$id" "$engine" "$name" "$pad" "" "$speaker"
done
