# voicevox-run-cached-claude-hooks

Claude Code の Hooks で、作業の節目を VOICEVOX (と VOICEPEAK / CeVIO AI) のキャラクターの声で知らせる。
読み上げる文は Claude Code 自身が書く (応答の最後の `🔊 ` 行)。書かれていないときや通知では定型文を使う。

`~/.claude/settings.json` (ユーザー全体) に組み込むので、どのプロジェクトで Claude Code を使っても有効になる。

## 仕組み

| フック | スクリプト | すること |
|---|---|---|
| SessionStart (起動・再開・`/clear`・compact のあと) | `voice-rules.sh` | `🔊` 行を書くルール (`VOICE.md`) とキャラクターの口調 (`characters/<名前>/VOICE.md`) を出力する。SessionStart の出力はそのまま Claude の文脈に入る |
| Stop (応答の終了) | `voicevox-hook.sh` | 応答の最後の行が `🔊 ` で始まっていればその行を読み上げる。無ければ `messages.json` の `Stop` からランダム |
| Notification (許可待ち・入力待ち・質問) | `voicevox-hook.sh` | `notification_type` ごとの定型文 (無い種類は `default`) の先頭に、プロジェクト名を付けて読み上げる |

- 読み上げは [voicevox-run-cached](https://github.com/ted-sharp/voicevox-run-cached)。同じ文は 2 回目からキャッシュで即再生される
- **非対話のセッション (`claude -p` や Agent SDK) では何もしない**。`🔊` 行のルールも渡さないので、スクリプトの出力に `🔊` 行が混ざらない
  - 判定には Claude Code が子プロセスに渡す環境変数 (`CLAUDE_CODE_SESSION_ATTENDED=0` か `CLAUDE_CODE_ENTRYPOINT=sdk-…`) を使う。公式には文書化されていない値なので、変わったときは `config.sh` の `voice_disabled` を直す
  - 環境変数 `VOICEVOX_HOOK=off` で常に止める。`VOICEVOX_HOOK=on` で非対話でも動かす

## キャラクター

`characters/<名前>/` に 1 キャラクターずつ置く。`task characters` で一覧を表示する。口調は公式のキャラクター紹介 (一人称・性格) と公式のセリフ集に合わせてある。

| 名前 | エンジン | 話者 | キャラクター | 利用規約 |
|---|---|---|---|---|
| `tsumugi` (既定) | VOICEVOX | 8 | 春日部つむぎ | [規約](https://tsumugi-official.studio.site/rule) |
| `zundamon` | VOICEVOX | 3 | ずんだもん | [規約](https://zunko.jp/con_ongen_kiyaku.html) |
| `metan` | VOICEVOX | 2 | 四国めたん | [規約](https://zunko.jp/con_ongen_kiyaku.html) |
| `himari` | VOICEVOX | 14 | 冥鳴ひまり | [規約](https://meimeihimari.wixsite.com/himari/terms-of-use) |
| `bii` | VOICEVOX | 58 | 猫使ビィ | [規約](https://nekotukarb.wixsite.com/nekonohako/利用規約) |
| `hanamaru` | VOICEVOX | 69 | 満別花丸 | [規約](https://100hanamaru.wixsite.com/manbetsu-hanamaru/rule) |
| `usagi` | VOICEVOX | 61 | 中国うさぎ | [規約](https://zunko.jp/con_ongen_kiyaku.html) |
| `nana` | VOICEVOX | 54 | 春歌ナナ | [規約](https://nanahira.jp/haruka_nana/guideline.html) |
| `mochiko` | VOICEVOX | 20 | もち子さん | [規約](https://vtubermochio.wixsite.com/mochizora/利用規約) |
| `nurserobo` | VOICEVOX | 47 | ナースロボ＿タイプＴ | [規約](https://www.krnr.top/rules) |
| `chifuyu` | CeVIO AI | 花隈千冬 | 花隈千冬 | [ガイドライン](https://tokyo6.tokyo/guidelines/) / [CeVIO AI の利用範囲](https://www.ah-soft.com/commercial/cevio/private/index.html) |
| `una` | VOICEPEAK | Otomachi Una | 音街ウナ | [規約](https://www.ssw.co.jp/products/talk/voicepeak_una/license.html) |

各フォルダの中身:

| ファイル | 役割 |
|---|---|
| `character.json` | 表示名 (`name`)、合成エンジン (`engine`: `voicevox` / `voicepeak` / `cevio`。省略時は `voicevox`)、話者 (`speaker`)、利用規約の URL (`terms`) |
| `messages.json` | 定型文 (Stop / 通知の種類ごと) |
| `VOICE.md` | 口調のルール (Claude Code が `🔊` 行を書くときに使う) |

- 切り替えは `task install CHARACTER=zundamon`。選んだものは `.character` に保存され (Git には入れない)、次からは `task install` だけで同じキャラクターになる
- 声と定型文はすぐ切り替わる。口調 (`🔊` 行) は SessionStart で渡すので、Claude Code の次のセッション (または `/clear`) から
- 追加するときは既存のフォルダをコピーして 3 つのファイルを書き換える。話者は `VoicevoxRunCached.exe speakers --engine <エンジン>` で調べる
  - VOICEVOX は話者 ID (数値)。スタイル違いも別の ID なので、たとえば `zundamon-amaama` として話者 1 で作れる
  - VOICEPEAK はナレーター名、CeVIO AI はキャスト名。感情も `"花隈千冬:嬉しい=70,普通=30"` のように書ける
- 利用規約: このリポジトリはキャラクター名と口調の説明だけを含み、音声は含まない。**生成した音声を公開するとき** (動画など) は「VOICEVOX:ずんだもん」のようなクレジットが必要で、キャラクターごとの規約にも従う ([VOICEVOX 利用規約](https://voicevox.hiroshiba.jp/term/))。VOICEPEAK / CeVIO AI のキャラクターは、それぞれの製品の使用許諾とキャラクターのガイドラインに従う

### VOICEPEAK / CeVIO AI のキャラクター

`engine` が `voicepeak` / `cevio` のキャラクターは、VoicevoxRunCached の `--engine` で合成する (VOICEVOX エンジンは使わない)。

- 製品版のソフトとキャラクターのライセンスが必要 (`chifuyu` は CeVIO AI の花隈千冬、`una` は VOICEPEAK の音街ウナ)
- **初めての文は遅い**。VOICEPEAK は 1 文 10 秒ほど、CeVIO AI は起動に 10 秒ほどかかる。`task warm-cache` で定型文を合成しておけば通知はすぐ鳴る (Claude が書く `🔊` 行は毎回違うので、そちらは遅れて鳴る)
- CeVIO AI は起動していなければ自動で起動し、ウィンドウが表示される
- `dictionary.json` (`task dict`) は VOICEVOX のユーザー辞書なので効かない。代わりに `readings.json` で、読み上げる前に表記を読みに置き換える ([VOICEPEAK / CeVIO AI の読み](#voicepeak--cevio-ai-の読み))。英単語は `VOICE.md` のルールどおり `🔊` 行に書かせない
- フィラー (VoicevoxRunCached の `Filler.Enabled`) を使うなら、`VoicevoxRunCached.exe --init --engine cevio -s 花隈千冬` のようにそのエンジン・話者の分を生成しておく

## プロジェクト名と読み方

通知 (許可待ち・入力待ち・質問) の先頭に、どのプロジェクトの Claude Code かを付ける。例:「ボイスフック、ちょっと許可がほしいんだけど、いいかな？」

名前は次の順に決める:
1. 環境変数 `VOICEVOX_PROJECT_NAME` (プロジェクトの `.claude/settings.local.json` に `{"env": {"VOICEVOX_PROJECT_NAME": "フック"}}` と書くと、そのプロジェクトだけ変えられる)
2. `projects.json` の `{ "フォルダ名": "読み上げる名前" }`
3. フォルダ名そのもの

英単語の読みがおかしいときは、`dictionary.json` に書いて `task dict` を実行する。VOICEVOX エンジンのユーザー辞書に登録されるので、フォルダ名や Claude の書いた文にも効く (VoicevoxRunCached 以外で VOICEVOX を使うときにも効く)。

```json
{
  "C#": "シーシャープ",
  "VS": { "reading": "ブイエス", "priority": 10 },
  "Opus": { "reading": "オーパス", "accent": 1 }
}
```

- エンジンがそのままでは読めない用語を登録してある。Windows / C# まわり (C#、.NET、LINQ、XAML、JSON、csproj、Win32 など) と .NET のライブラリ (Newtonsoft.Json、System.Text.Json、CommunityToolkit.Mvvm、Npgsql、Rx.NET、R3、log4net、Godot など) を中心に、プログラミング全般 (README、TODO、REST、Nginx、Vue.js、sudo、SaaS など) 、Web 系 (POST、PUT、Three.js、Chart.js、CAPTCHA、npx、Base64 など)、DB 系 (SELECT、JOIN、WHERE、NULL、VARCHAR、psql、Neo4j など)、インフラ・クラウド系 (kubectl、etcd、IAM、WAF、k3s、rsync、systemctl、Traefik など)、一般的な言葉 (Gmail、SDGs、5G、PS5、1st、Ver.、目途、デグレ など)、最近の用語 (Hono、htmx、n8n、ONNX、LoRA、A2A、1on1 など)、キャラクター名 (花隈千冬。文の中で「ハナクマセンフユ」になる) も広く入れている。登録前にエンジンの読みを確かめ、読み間違えるものだけを入れている
- `priority` を上げると、ほかの単語の一部にも当たりやすくなる (`sed` を 10 にすると `sedan` が「セドアン」になったので外した。`VS` を 10 にしたので、小文字の `vs` も「ブイエス」と読む。`Hono` を 10 にすると `Honolulu` が「ホノ・ルール」になったので、`Honolulu` も登録して守っている)
- 読みはカタカナ。`accent` はアクセント核の位置 (何拍目の後で下がるか)。省略時は後ろから 3 拍目 (外来語や略語でよくある位置。「シーシャ'ープ」「ドットネ'ット」)
- `priority` は 0〜10 (省略時は 5)。エンジンの辞書の読みに負けるとき (`VS` が「バーサス」、`.NET` が「ネット」になる) に上げる
- 大文字と小文字は区別される (`JSON` と `json` は別に登録する)。ハイフンを含む表記 (`Hyper-V`、`UTF-8`) は、エンジンがハイフンで区切ってしまうので効かない
- 登録済みの単語は読みを更新し、`dictionary.json` に無い単語は消さない (VOICEVOX の画面で登録したものを残す)
- 登録後、その単語を含む読み上げ文のキャッシュを作り直す (VOICEVOX のキャラクターだけ)。ユーザー辞書は PC ごとなので、別の PC では `task dict` をもう一度実行する

### VOICEPEAK / CeVIO AI の読み

VOICEPEAK / CeVIO AI には `dictionary.json` が効かないので、`readings.json` に書いた表記を、読み上げる前にフックが読みに置き換える (VOICEVOX のキャラクターでは置き換えない)。

```json
{
  "千冬": "ちふゆ",
  "冥鳴": "めいめい",
  "猫使": "ねこつか"
}
```

- CeVIO AI が読み間違えるキャラクター名を入れてある (文の中の「千冬」を「センフユ」、「冥鳴ひまり」を「メエナひまり」、「猫使ビィ」を「ネコシビィ」と読む)。ほかのキャラクター名は正しく読むことを確かめた。VOICEPEAK は読みを調べる手段が無いので確かめていない
- 読みはひらがなで書く (CeVIO AI ではひらがなのほうが前後とつながって自然に読める)。単純な文字列の置き換えなので、ほかの言葉の一部にも当たる。短すぎる表記は避ける
- 置き換えたあとの文でキャッシュするので、`readings.json` を変えたら `task warm-cache` をやり直す (定型文に置き換える表記が無ければ不要)
- それぞれのソフトのユーザー辞書 (CeVIO AI の単語辞書、VOICEPEAK のユーザー辞書) に登録してもよい。こちらは PC ごとに画面から登録する

## 必要なもの

- [VOICEVOX](https://voicevox.hiroshiba.jp/) (エンジンは VoicevoxRunCached が自動で起動する)
- [voicevox-run-cached](https://github.com/ted-sharp/voicevox-run-cached) 3.1 以降 (`--engine` 対応版) の `VoicevoxRunCached.exe` — そのリポジトリで `task install` すると既定の場所 (`%LOCALAPPDATA%\Programs\VoicevoxRunCached\`) に入る。違う場所に入れたときは環境変数 `VOICEVOX_RUN_CACHED_EXE` で指定する。古い版だとフックが鳴らない (`task install` が注意を出す)
- (任意) [VOICEPEAK](https://www.ah-soft.com/voice/) / [CeVIO AI](https://cevio.jp/) — そのエンジンのキャラクターを使うときだけ
- MSYS2 / Git Bash の bash と `jq` (`task dict` には `curl` も使う。Git for Windows に入っている)
- [Task](https://taskfile.dev) (無くても可)

## 組み込み / 取り外し

```bash
task install                      # 組み込む (キャラクターは前回のまま。初回は tsumugi)
task install CHARACTER=zundamon   # キャラクターを選んで組み込む
task characters                   # キャラクターの一覧 (* が今のもの)
task dict                         # dictionary.json を VOICEVOX のユーザー辞書に登録
task warm-cache                   # 今のキャラクターの読み上げ文を事前合成 (定型文・projects.json の編集後、キャラクターの切り替え後に)
task uninstall                    # 取り除く
```

- Task が無ければ `bash install.sh [キャラクター]` などを直接実行してもよい
- 何度実行しても同じ結果になる。`settings.json` の実行前の内容は `settings.json.bak` に残る
- フックはこのリポジトリのスクリプトを直接呼ぶので、スクリプトや `characters/`・`projects.json` の編集は再インストールなしで反映される (リポジトリを移動したら `task install` を再実行)
- 古い版は `~/.claude/CLAUDE.md` に `@…/VOICE.md` を書き込んでいた。`task install` / `task uninstall` はそのブロックを見つけたら取り除く (`CLAUDE.md.bak` に保存)

## 環境変数

| 変数 | 意味 |
|---|---|
| `VOICEVOX_HOOK` | `off` で常に止める / `on` で非対話のセッションでも動かす |
| `VOICEVOX_CHARACTER` | キャラクターを一時的に変える (プロジェクトの `.claude/settings.local.json` の `env` に書けば、そのプロジェクトだけ声も口調も変わる) |
| `VOICEVOX_PROJECT_NAME` | 通知の先頭に付ける名前 |
| `VOICEVOX_RUN_CACHED_EXE` | `VoicevoxRunCached.exe` の場所 |
| `VOICEVOX_URL` | `task dict` が使うエンジンの URL (既定は VoicevoxRunCached の `appsettings.json` の `BaseUrl`) |

## ファイル

| ファイル | 役割 |
|---|---|
| `voicevox-hook.sh` | Stop / Notification フック。読み上げる文を決めて再生する |
| `voice-rules.sh` | SessionStart フック。`🔊` 行のルールと口調を出力する |
| `config.sh` | 共通設定 (キャラクターの決定、エンジンと話者、exe の場所、非対話の判定) |
| `VOICE.md` | Claude Code に `🔊` 行を書かせる共通ルール |
| `characters/` | キャラクターごとのエンジン・話者・定型文・口調 |
| `projects.json` | フォルダ名 → 読み上げる名前 |
| `dictionary.json` | VOICEVOX のユーザー辞書に登録する単語 (VOICEPEAK / CeVIO AI には効かない) |
| `readings.json` | VOICEPEAK / CeVIO AI で読み上げる前に置き換える表記と読み |
| `Taskfile.yml` | `task install` などの入口 |
| `install.sh` / `uninstall.sh` / `lib.sh` | `~/.claude/settings.json` への組み込み・取り外し |
| `characters.sh` | キャラクターの一覧 |
| `dict.sh` | ユーザー辞書への登録 |
| `warm-cache.sh` | 読み上げ文の事前合成 |

## 動作確認

再生せずに、何を読み上げるかだけ確かめる (`VOICEVOX_CHARACTER` で選択中以外のキャラクターも試せる):

```bash
jq -n '{hook_event_name:"Stop", last_assistant_message:"本文\n🔊 できたよ！"}' | VOICEVOX_RUN_CACHED_EXE=echo bash voicevox-hook.sh
# → -- できたよ！ --engine voicevox -s 8
jq -n --arg cwd 'C:\git\sttify' '{hook_event_name:"Notification", notification_type:"idle_prompt", cwd:$cwd}' | VOICEVOX_CHARACTER=zundamon VOICEVOX_RUN_CACHED_EXE=echo bash voicevox-hook.sh
# → -- エスティーティーファイ、ボクのこと、忘れてないのだ？ --engine voicevox -s 3  (定型文はランダム)
jq -n '{hook_event_name:"Stop", last_assistant_message:"本文"}' | VOICEVOX_CHARACTER=chifuyu VOICEVOX_RUN_CACHED_EXE=echo bash voicevox-hook.sh
# → -- できました！確認してください。 --engine cevio -s 花隈千冬  (🔊 行が無いので Stop の定型文)
bash voice-rules.sh   # SessionStart で渡す内容
```

## 実装メモ (Windows / MSYS2 の落とし穴)

- Windows 版 jq は既定で CRLF を出力するので、常に `jq -b` を使う
- Windows ではプロセスの起動が 1 回 0.2〜0.3 秒かかるので、フックは `dirname` などを使わず、判定を jq 1 回にまとめている
- Windows 版 curl に日本語の引数を渡すと文字化けするので、URL のクエリは jq の `@uri` でエンコードしてから渡す
- コマンドラインで jq.exe に `C:\…` を含む JSON を書くと `\` が崩れる。テストでは `--arg` で渡す (フックの入力は stdin なので影響しない)
- MSYS2 の grep / awk は CR を読み飛ばすので、CRLF の判定は `tr -dc '\r' | wc -c` で行う
- Claude Code の Hooks では終了コード 2 がブロッキング扱いになる。`VoicevoxRunCached` は 2 を返さないので、失敗しても Claude は止まらない
