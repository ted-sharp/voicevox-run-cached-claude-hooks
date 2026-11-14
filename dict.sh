#!/usr/bin/env bash
# dictionary.json の単語を VOICEVOX エンジンのユーザー辞書に登録する (何度実行しても同じ結果になる)
#   dictionary.json: { "表記": "カタカナの読み" } か { "表記": { "reading": "カタカナの読み", "accent": 3, "priority": 10 } }
#                    accent  : アクセント核の位置 (何拍目の後で下がるか)。省略時は後ろから 3 拍目
#                              (外来語や略語でよくある位置で、「シーシャ'ープ」「ドットネ'ット」のようになる)
#                    priority: 0〜10、省略時は 5。エンジンの辞書の読みに負けるとき (VS が「バーサス」になる など) に上げる
#                    ハイフンを含む表記 (Hyper-V など) は、エンジンがハイフンで区切ってしまうので効かない
# 登録済みの表記は読みを更新し、dictionary.json に無い単語は消さない (VOICEVOX の画面で登録したものを残す)
# 最後に、辞書の単語を含む読み上げ文のキャッシュを VOICEVOX の全キャラクター分作り直す
# エンジンの URL は環境変数 VOICEVOX_URL。無ければ VoicevoxRunCached の appsettings.json の BaseUrl、それも無ければ http://127.0.0.1:50021

set -u
source "$(dirname "${BASH_SOURCE[0]}")/config.sh"

dictionary="$repo/dictionary.json"
if [[ ! -f $dictionary ]]; then
  echo "dictionary.json がありません" >&2
  exit 1
fi

url=${VOICEVOX_URL:-}
if [[ -z $url ]]; then
  appsettings="${exe%/*}/appsettings.json"
  [[ -f $appsettings ]] && url=$(sed -n 's/^[[:space:]]*"BaseUrl"[[:space:]]*:[[:space:]]*"\([^"]*\)".*/\1/p' "$appsettings" | head -n 1)
fi
url=${url:-http://127.0.0.1:50021}
url=${url%/}

# エンジンが動いていなければ VoicevoxRunCached に起動させる (speakers はエンジンに接続するので自動起動が働く。
# Synthesis.Engine が VOICEVOX 以外でも VOICEVOX を起動するように --engine を付ける)
if ! curl -sf --max-time 5 "$url/version" >/dev/null; then
  echo "エンジンを起動します..."
  "$exe" speakers --engine voicevox >/dev/null 2>&1 </dev/null
  if ! curl -sf --max-time 5 "$url/version" >/dev/null; then
    echo "VOICEVOX エンジンに接続できません: $url" >&2
    exit 1
  fi
fi

# 登録済みの単語は一時ファイル経由で jq に渡す (引数で渡すと Windows のコマンドラインの長さ制限を超える)
current=$(mktemp)
trap 'rm -f "$current"' EXIT
curl -sf --max-time 10 "$url/user_dict" >"$current" || { echo "ユーザー辞書を読めません: $url/user_dict" >&2; exit 1; }

# 登録する単語と、登録済みのものとの対応を作る
# (エンジンは表記の英数字を全角にして保存するので、比べるときは全角にそろえる)
# クエリ文字列は jq で URL エンコードしておく (Windows 版 curl に日本語の引数を渡すと文字化けする)
plan=$(jq -r --slurpfile current "$current" '
  def zenkaku: explode | map(if . >= 33 and . <= 126 then . + 65248 else . end) | implode;
  # カタカナを拍に分ける (小さいァィゥェォャュョヮは前の文字と 1 拍。ッ・ー・ンは 1 拍)
  def morae: explode | reduce .[] as $c ([];
    if length > 0 and ([$c] | implode | test("^[ァィゥェォャュョヮ]$")) then .[length - 1] += [$c] else . + [[$c]] end)
    | map(implode);
  # 後ろから 3 拍目。そこがッ・ー・ンなら 1 つ前にずらす (2 拍以下は 1)
  def auto_accent: morae as $m | ($m | length) as $n
    | if $n < 3 then 1 else ($n - 2) as $a | if $m[$a - 1] | test("^[ーッン]") then $a - 1 else $a end end;
  to_entries[]
  | .key as $surface
  | (if (.value | type) == "string" then {reading: .value} else .value end) as $v
  | ($v.accent // ($v.reading | auto_accent)) as $accent
  | ($v.priority // 5) as $priority
  | [$current[0] | to_entries[] | select(.value.surface == ($surface | zenkaku))][0] as $hit
  | (if $hit == null then "add"
     elif $hit.value.pronunciation == $v.reading and $hit.value.accent_type == $accent
          and ($hit.value.priority // 5) == $priority then "same"
     else "update" end) as $op
  | [$op, ($hit.key // "-"), $surface, $v.reading, $accent,   # read は連続したタブを 1 つにまとめるので空欄を作らない
     "surface=\($surface | @uri)&pronunciation=\($v.reading | @uri)&accent_type=\($accent)&priority=\($priority)"]
  | @tsv
' "$dictionary") || exit 1

# 登録済みで読みも同じ単語は数だけ出す (数百語あるので 1 行ずつ出すと、登録・更新・失敗の行が埋もれる)
changed=0
same=0
while IFS=$'\t' read -r op uuid surface reading accent query; do
  [[ -z $op ]] && continue
  case $op in
    same)   same=$((same + 1)); continue ;;
    add)    curl -sf --max-time 10 -X POST "$url/user_dict_word?$query" >/dev/null ;;
    update) curl -sf --max-time 10 -X PUT "$url/user_dict_word/$uuid?$query" >/dev/null ;;
  esac
  if [[ $? -eq 0 ]]; then
    echo "$([[ $op == add ]] && echo 登録 || echo 更新): $surface → $reading (アクセント $accent)"
    changed=1
  else
    echo "失敗: $surface → $reading (読みはカタカナ、アクセントは読みの拍数以下にする)" >&2
  fi
done <<<"$plan"
echo "そのまま: $same 語 (登録済みで読みも同じ)"

[[ $changed == 1 ]] || exit 0
echo
for json in "$repo"/characters/*/character.json; do
  c=${json%/character.json}; c=${c##*/}
  bash "$repo/warm-cache.sh" --dict-refresh "$c"
done
