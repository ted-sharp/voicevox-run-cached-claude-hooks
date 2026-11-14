# 各スクリプトの共通設定 (source して使う)
#   repo      : このリポジトリの場所
#   character : 使うキャラクター (characters/ の下のフォルダ名)。環境変数 VOICEVOX_CHARACTER > .character > tsumugi の順に決める
#   char_dir  : そのキャラクターのフォルダ (character.json / messages.json / VOICE.md)
#   exe       : VoicevoxRunCached.exe の場所
#   replacements : VOICEVOX 以外のエンジンで、読み上げる前に表記を読みに置き換える表 (replacements.json。無ければ /dev/null)
#   jq_speech_text : 読み上げる文を作る jq の関数 (フックと warm-cache.sh で同じ文にするため共有する)
#   speaker_of / engine_of / voice_disabled : 下の関数

# フックは応答のたびに動くので、Windows で遅いプロセス起動 (dirname / cygpath / tr など) を避けて bash の組み込みで済ませる

export LC_ALL=C.UTF-8
jq() { command jq -b "$@"; }   # Windows 版 jq は既定で CRLF を出すので LF に固定

repo=${BASH_SOURCE[0]%/*}
[[ ${BASH_SOURCE[0]} == */* ]] || repo=.
[[ $repo == /* || $repo == [A-Za-z]:/* ]] || repo="$PWD/${repo#./}"   # /c/... と C:/... はそのまま
repo=${repo%/.}

character=${VOICEVOX_CHARACTER:-}
if [[ -z $character && -f $repo/.character ]]; then
  read -r character <"$repo/.character" || true
  character=${character%$'\r'}
fi
character=${character:-tsumugi}
char_dir="$repo/characters/$character"

# 既定は voicevox-run-cached の `task install` の入れ先。違う場所に入れたときは環境変数 VOICEVOX_RUN_CACHED_EXE で指定する
# (C:\Users\... を C:/Users/... にするだけ。MSYS2 の bash はこの形のまま実行できる)
localappdata=${LOCALAPPDATA:-}
exe=${VOICEVOX_RUN_CACHED_EXE:-"${localappdata//\\//}/Programs/VoicevoxRunCached/VoicevoxRunCached.exe"}

# dictionary.json (VOICEVOX のユーザー辞書) は VOICEPEAK / CeVIO AI には効かないので、それらのエンジンでは
# 読み上げる前に replacements.json の表記を読みに置き換える (例: CeVIO は文中の「千冬」を「センフユ」と読む)
replacements="$repo/replacements.json"
[[ -f $replacements ]] || replacements=/dev/null

# jq の関数 speech_text($engine; $rd): 文を読み上げる形にする ($rd は --slurpfile で読んだ replacements.json)
#   1. 引用の括弧「」『』【】を取り除く (どのエンジンでも)
#      エンジンは括弧を読まず、開きも閉じも同じ短い間 (VOICEVOX で 0.4〜0.5 秒) にするだけなので、聞き手には
#      括弧の種類も範囲も分からない。引用は間が入るぶん「完了」と → 「カンリョー、ト」と不自然に切れるが、
#      括弧を取れば「完了と」と自然に読む。丸括弧 () （） は取ると補足が本文に混ざって意味が変わるので、間のまま残す
#      (VOICE.md で括弧を書かないように頼んでいるが、書かれたときの保険)
#   2. VOICEVOX 以外なら replacements.json で置き換える
#   3. 最後に 80 文字で切る (置き換えてから切るので、warm-cache.sh も同じ順にする)
jq_speech_text='
  def speech_text($engine; $rd):
    gsub("[「」『』【】]"; "")
    | (if ($engine | ascii_downcase) == "voicevox" then .
       else reduce (($rd[0] // {}) | to_entries[] | select(.key != "")) as $e (.; split($e.key) | join($e.value)) end)
    | .[0:80];
'

# キャラクターの話者 (VOICEVOX は ID、ほかのエンジンはキャスト名など。character.json が無ければ空)
speaker_of() {
  jq -r '.speaker // empty' "$char_dir/character.json" 2>/dev/null || true
}

# キャラクターの合成エンジン (voicevox / voicepeak / cevio。character.json の engine を小文字にしたもの、省略時は voicevox)
engine_of() {
  jq -r '.engine // "voicevox" | ascii_downcase' "$char_dir/character.json" 2>/dev/null || true
}

# 読み上げと口調の注入を止めるときに真
#   VOICEVOX_HOOK=off で常に止める / on で常に動かす
#   それ以外は、スクリプトや SDK から動かした非対話のセッション (claude -p など) で止める
#   (判定に使う 2 つの環境変数は Claude Code が子プロセスに渡すもの。公式には文書化されていない。
#    対話: ENTRYPOINT=cli, SESSION_ATTENDED=1 / claude -p: ENTRYPOINT=sdk-cli, SESSION_ATTENDED=0 を実機で確認)
voice_disabled() {
  case ${VOICEVOX_HOOK:-} in
    off) return 0 ;;
    on) return 1 ;;
  esac
  [[ ${CLAUDE_CODE_SESSION_ATTENDED:-} == 0 || ${CLAUDE_CODE_ENTRYPOINT:-} == sdk-* ]]
}
