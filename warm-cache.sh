#!/usr/bin/env bash
# キャラクターの読み上げ文を事前合成してキャッシュに入れる (再生はしない)
#   使い方: bash warm-cache.sh [キャラクター]                  (省略時は今選んでいるもの)
#           bash warm-cache.sh --dict-refresh [キャラクター]   (dictionary.json の表記を含む文だけ作り直す。dict.sh から使う)
# 対象は messages.json の定型文と、projects.json の名前ごとの「<名前>、<通知の定型文>」
# 定型文や projects.json を編集したら実行しておくと、初回から即座に鳴る (VOICEPEAK は 1 文 10 秒ほどかかるので特に)
# --dict-refresh は VOICEVOX のキャラクターだけ (dictionary.json は VOICEVOX のユーザー辞書にしか効かない)

set -u
mode=warm
[[ ${1:-} == --dict-refresh ]] && { mode=dict; shift; }
[[ -n ${1:-} ]] && export VOICEVOX_CHARACTER=$1
source "$(dirname "${BASH_SOURCE[0]}")/config.sh"

speaker=$(speaker_of)
if [[ -z $speaker ]]; then
  echo "キャラクターが見つかりません: $character" >&2
  exit 1
fi
engine=$(engine_of)
[[ $mode == dict && $engine != voicevox ]] && exit 0
if [[ ! -f $exe ]]; then
  echo "VoicevoxRunCached.exe が見つかりません: $exe" >&2
  echo "voicevox-run-cached で task install するか、環境変数 VOICEVOX_RUN_CACHED_EXE で場所を指定してください" >&2
  exit 1
fi

projects="$repo/projects.json";     [[ -f $projects ]] || projects=/dev/null
dictionary="$repo/dictionary.json"; [[ -f $dictionary ]] || dictionary=/dev/null

# 読み上げ文の候補 (フックと同じく speech_text で replacements.json の置き換えと 80 文字の切り詰めをする)。
# --dict-refresh では辞書の表記を含むもの (大文字小文字は区別しない) だけ
texts=$(jq -r -n --arg mode "$mode" --arg engine "$engine" \
  --slurpfile m "$char_dir/messages.json" --slurpfile p "$projects" --slurpfile d "$dictionary" \
  --slurpfile rd "$replacements" "$jq_speech_text"'
  $m[0] as $msgs
  | ([$msgs[][]]
     + [($p[0] // {})[] as $n | $msgs | to_entries[] | select(.key != "Stop") | .value[] | "\($n)、\(.)"])
  | map(speech_text($engine; $rd)) | unique[]
  | if $mode == "dict" then
      select(. as $t | any(($d[0] // {}) | keys[]; ascii_downcase as $k | $t | ascii_downcase | contains($k)))
    else . end
')

[[ -z $texts ]] && exit 0
if [[ $mode == dict ]]; then
  echo "キャラクター: $character ($engine / 話者 $speaker) — 辞書の単語を含む文を作り直します"
  refresh=(--refresh)
else
  echo "キャラクター: $character ($engine / 話者 $speaker)"
  refresh=()
fi
while IFS= read -r text; do
  echo "合成: $text"
  "$exe" -- "$text" --engine "$engine" -s "$speaker" --no-play "${refresh[@]}" --log-level warn </dev/null
done <<<"$texts"
