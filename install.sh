#!/usr/bin/env bash
# このリポジトリの音声通知を ~/.claude に組み込む (何度実行しても同じ結果になる)
#   使い方: bash install.sh [キャラクター]   (省略時は前回選んだもの。初回は tsumugi)
#   .character    : 選んだキャラクターを保存 (フックはこれを見て声・定型文・口調を決める)
#   settings.json : 次のフックを登録 (このリポジトリのスクリプトの既存の登録は置き換え。実行前の内容は settings.json.bak)
#                     SessionStart → voice-rules.sh  (🔊 行のルールと口調を Claude に渡す)
#                     Stop / Notification → voicevox-hook.sh  (読み上げ)
#   CLAUDE.md     : 触らない。古い版が書いた @ インポートのブロックがあれば取り除く
# スクリプトはリポジトリから直接動くので、編集は再実行なしで反映される

set -eu
[[ -n ${1:-} ]] && export VOICEVOX_CHARACTER=$1
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"

speaker=$(speaker_of)
if [[ -z $speaker ]]; then
  echo "キャラクターが見つかりません: $character (characters/$character/character.json)" >&2
  echo >&2
  bash "$repo/characters.sh" >&2
  exit 1
fi

# パスに空白があっても動くように、スクリプトのパスは引用符で囲む
voice_cmd="bash \"$repo/voicevox-hook.sh\""
rules_cmd="bash \"$repo/voice-rules.sh\""
notification_matcher="permission_prompt|idle_prompt|elicitation_dialog"

# .character
printf '%s\n' "$character" >"$repo/.character"

# settings.json
[[ -f $settings ]] || echo '{}' >"$settings"
cp "$settings" "$settings.bak"
jq --arg voice "$voice_cmd" --arg rules "$rules_cmd" --arg nm "$notification_matcher" "$jq_defs"'
  def voice: {hooks: [{type: "command", command: $voice, timeout: 120, async: true}]};
  .hooks.SessionStart = (without_ours(.hooks.SessionStart) + [{hooks: [{type: "command", command: $rules, timeout: 10}]}])
  | .hooks.Stop = (without_ours(.hooks.Stop) + [voice])
  | .hooks.Notification = (without_ours(.hooks.Notification) + [{matcher: $nm} + voice])
' "$settings.bak" >"$settings.tmp"
mv "$settings.tmp" "$settings"

engine=$(engine_of)
echo "組み込みました (キャラクター: $character / $(jq -r '.name' "$char_dir/character.json") / $engine / 話者 $speaker)"
echo "  $settings ← SessionStart: $rules_cmd"
echo "  $settings ← Stop / Notification: $voice_cmd"
remove_legacy_import
echo "声と定型文はすぐ切り替わります。口調 (🔊 行) は Claude Code の次のセッションから反映されます"

# フックは失敗しても黙って終わるので、読み上げに使う exe が無い・古いときはここで知らせる
if [[ ! -f $exe ]]; then
  echo
  echo "注意: VoicevoxRunCached.exe が見つかりません: $exe"
  echo "  voicevox-run-cached で task install するか、環境変数 VOICEVOX_RUN_CACHED_EXE で場所を指定してください"
elif ! "$exe" --help 2>&1 </dev/null | grep -q -- '--engine'; then
  echo
  echo "注意: VoicevoxRunCached.exe が古く、--engine に対応していません: $exe"
  echo "  フックは --engine を付けて呼ぶので、このままでは鳴りません。voicevox-run-cached を更新して task install してください"
fi

if [[ $engine != voicevox ]]; then
  echo
  echo "$engine は初めての文の合成に時間がかかるので、task warm-cache で定型文を合成しておくと通知がすぐ鳴ります"
fi
