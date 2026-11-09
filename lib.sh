# install.sh / uninstall.sh の共通部分 (source して使う)

source "$(dirname "${BASH_SOURCE[0]}")/config.sh"

claude_dir=${CLAUDE_CONFIG_DIR:-$HOME/.claude}
settings="$claude_dir/settings.json"
claude_md="$claude_dir/CLAUDE.md"

# フックの配列からこのリポジトリのスクリプトを呼ぶエントリを除く
jq_defs='
  def ours: any(.hooks[]?; (.command // "") | test("voicevox-hook\\.sh|voice-rules\\.sh"));
  def without_ours(a): [a // [] | .[] | select(ours | not)];
'

# 古い版は CLAUDE.md にこのマーカーで囲んだ @ インポートを書いていた。見つけたら取り除く (移行用)
legacy_begin='<!-- voicevox-hook-messages:begin -->'
legacy_end='<!-- voicevox-hook-messages:end -->'

# マーカーで囲んだブロックと末尾の空行を除く (出力は LF。CRLF に戻すのは to_eol_of)
strip_block() {
  tr -d '\r' | awk -v b="$legacy_begin" -v e="$legacy_end" '
    $0 == b { skip = 1; next }
    skip { if ($0 == e) skip = 0; next }
    /^[ \t]*$/ { blank = blank $0 "\n"; next }
    { printf "%s", blank; blank = ""; print }
  '
}

# 標準入力 (LF) の改行コードを、引数のファイルと同じ (CRLF か LF) にそろえる
# (MSYS2 の grep / awk は CR を読み飛ばすので、CR の有無は tr で数える)
to_eol_of() {
  if [[ $(tr -dc '\r' <"$1" | wc -c) -gt 0 ]]; then sed 's/$/\r/'; else cat; fi
}

# CLAUDE.md に古いブロックがあれば取り除く (実行前の内容は CLAUDE.md.bak に保存)
remove_legacy_import() {
  [[ -f $claude_md ]] && grep -qF "$legacy_begin" "$claude_md" || return 0
  cp "$claude_md" "$claude_md.bak"
  strip_block <"$claude_md.bak" | to_eol_of "$claude_md.bak" >"$claude_md.tmp"
  mv "$claude_md.tmp" "$claude_md"
  echo "  $claude_md から古い @ インポートを取り除きました"
}
