# 各スクリプトの共通設定 (source して使う)
#   repo      : このリポジトリの場所
#   character : 使うキャラクター (characters/ の下のフォルダ名)。環境変数 VOICEVOX_CHARACTER > .character > tsumugi の順に決める
#   char_dir  : そのキャラクターのフォルダ (character.json / messages.json / VOICE.md)
#   exe       : VoicevoxRunCached.exe の場所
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
