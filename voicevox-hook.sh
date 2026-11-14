#!/usr/bin/env bash
# Claude Code Hooks (Stop / Notification) から呼ぶ音声通知。声と定型文は選んだキャラクター (config.sh) のもの
#   合成エンジンと話者は character.json の engine (省略時は voicevox) と speaker。--engine を常に付けるので
#   VoicevoxRunCached の Synthesis.Engine には左右されない
#   Stop        : 応答の最後の行が「🔊 」で始まっていれば、その行 (CC 自身が書いた報告) を読み上げる。無ければ定型文
#   Notification: notification_type ごとの定型文 (無い種類は default) の先頭にプロジェクト名を付ける
#                 名前は 環境変数 VOICEVOX_PROJECT_NAME > projects.json[フォルダ名] > フォルダ名
# settings.json の hooks から `bash "<このファイルのパス>"` で呼ぶ (stdin に hook の JSON が来る)
# Windows ではプロセスの起動が遅いので、判定はすべて jq 1 回で行う

set -u
here=${BASH_SOURCE[0]%/*}; [[ $here == "${BASH_SOURCE[0]}" ]] && here=.   # dirname の代わり (プロセスを起動しない)
source "$here/config.sh"

voice_disabled && exit 0
[[ -f $char_dir/character.json && -f $char_dir/messages.json ]] || exit 0   # キャラクターが無い (Claude は止めない)

projects="$repo/projects.json"
[[ -f $projects ]] || projects=/dev/null

line=$(jq -r \
  --slurpfile c "$char_dir/character.json" \
  --slurpfile m "$char_dir/messages.json" \
  --slurpfile p "$projects" \
  --slurpfile rd "$replacements" \
  --argjson r "$RANDOM" \
  --arg name "${VOICEVOX_PROJECT_NAME:-}" "$jq_speech_text"'
  ($m[0]) as $msgs
  | def pick(k): ($msgs[k] // $msgs.default) as $a | $a[$r % ($a | length)];
  # 最後の空でない行が 🔊 で始まるときだけ、その行を使う (途中のコード例などは拾わない)
  def voice_line:
    [(. // "") | gsub("\r"; "") | split("\n")[] | select(test("\\S"))] | last // ""
    | if startswith("🔊") then ltrimstr("🔊") | gsub("^\\s+|\\s+$"; "") | gsub("[`*_#>|]"; "") else "" end;
  def project_name:
    if $name != "" then $name
    else ((.cwd // "") | split("/") | map(split("\\")[]) | map(select(. != "")) | last // "") as $dir
      | ($p[0] // {})[$dir] // $dir
    end;
  (if .hook_event_name == "Stop" then
     (.last_assistant_message | voice_line) as $v | if $v != "" then $v else pick("Stop") end
   elif .hook_event_name == "Notification" then
     project_name as $n | (if $n != "" then $n + "、" else "" end) + pick(.notification_type // "default")
   else pick("default") end) as $text
  | ($c[0].engine // "voicevox") as $engine
  | "\($engine)\t\($c[0].speaker)\t\($text | speech_text($engine; $rd))"
')

[[ $line == *$'\t'*$'\t'* ]] || exit 0
engine=${line%%$'\t'*}
rest=${line#*$'\t'}
speaker=${rest%%$'\t'*}
text=${rest#*$'\t'}
[[ -n $engine && -n $speaker && -n $text ]] || exit 0

exec "$exe" -- "$text" --engine "$engine" -s "$speaker"
