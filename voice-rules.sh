#!/usr/bin/env bash
# Claude Code の SessionStart フック。🔊 行を書くルール (VOICE.md) とキャラクターの口調を Claude に渡す
# (SessionStart フックの標準出力は、そのままセッションの文脈に入る。compact のあとも再び呼ばれる)
# 非対話のセッション (claude -p など) や VOICEVOX_HOOK=off では何も出さない

set -u
here=${BASH_SOURCE[0]%/*}; [[ $here == "${BASH_SOURCE[0]}" ]] && here=.   # dirname の代わり (プロセスを起動しない)
source "$here/config.sh"

voice_disabled && exit 0
[[ -f $char_dir/VOICE.md ]] || exit 0

printf '%s\n\n%s\n' "$(<"$repo/VOICE.md")" "$(<"$char_dir/VOICE.md")"
