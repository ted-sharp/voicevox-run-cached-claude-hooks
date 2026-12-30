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
- **括弧は書かせず、書かれても引用の括弧は取り除く**。どのエンジンも括弧を読まず、開きも閉じも同じ短い間 (VOICEVOX で 0.4〜0.5 秒) にするだけなので、聞き手には括弧の種類も範囲も分からない
  - `VOICE.md` で `🔊` 行に括弧を使わないよう頼んでいる
  - それでも書かれたときのために、フックが「」『』【】を取り除いてから読み上げる (「完了」と → 「カンリョー、ト」と不自然に切れるのが「完了と」になる)。丸括弧は取ると補足が本文に混ざって意味が変わるので、間のまま残す (`config.sh` の `speech_text`)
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
- `dictionary.json` (`task dict`) は VOICEVOX のユーザー辞書なので効かない。代わりに `replacements.json` で、読み上げる前に表記を読みに置き換える ([VOICEPEAK / CeVIO AI の読みの置き換え](#voicepeak--cevio-ai-の読みの置き換え-replacementsjson))。英単語は `VOICE.md` のルールどおり `🔊` 行に書かせない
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

- エンジンがそのままでは読めない用語を登録してある。Windows / C# まわり (C#、.NET、LINQ、XAML、JSON、csproj、Win32 など) と .NET のライブラリ (Newtonsoft.Json、System.Text.Json、CommunityToolkit.Mvvm、Npgsql、Rx.NET、R3、log4net、Godot など) を中心に、プログラミング全般 (README、TODO、REST、Nginx、Vue.js、sudo、SaaS など) 、Web 系 (POST、PUT、Three.js、Chart.js、CAPTCHA、npx、Base64 など)、DB 系 (SELECT、JOIN、WHERE、NULL、VARCHAR、psql、Neo4j など)、インフラ・クラウド系 (kubectl、etcd、IAM、WAF、k3s、rsync、systemctl、Traefik など)、一般的な言葉 (Gmail、SDGs、5G、PS5、1st、Ver.、目途、デグレ など)、最近の用語 (Hono、htmx、n8n、ONNX、LoRA、A2A、1on1 など)、医療系 (DICOM、PACS、HL7、FHIR、SpO2、HbA1c、mmHg、褥瘡、嚥下、口腔、偽陽性、細胞診 など)、ゲーム系 (Emu、MAME、PCSX2、Steam、PvP、MOD、roguelike、UE5、VSync、鍛冶、初見殺し、同接 など)、3D 系 (Houdini、NURBS、NeRF、quaternion、Euler、Bezier、LiDAR、DX12、6DoF、四元数、視錐台、被写界深度、大域照明 など)、音声・オーディオ系 (VOICEPEAK、FFmpeg、WASAPI、ASIO、kHz、dB、FLAC、話速、音高 など)、AI まわり (CLAUDE.md、llama.cpp、HuggingFace、tokenizer、Copilot、Haiku、JSONL など)、電子工作系 (ESP32、RaspberryPi、I2C、UART、Arduino、MOSFET など)、セキュリティ系 (SHA256、JWT、CORS、CSRF、OWASP、平文 など) も広く入れている。登録前にエンジンの読みを確かめ、読み間違えるものだけを入れている
- キャラクター名: VOICEVOX・CeVIO AI・VOICEPEAK の日本語のキャラクター (VOICEVOX 44 人、CeVIO AI 14 人、VOICEPEAK 24 人。公式のふりがなで正しい読みを確かめた) の名前を「次は○○で鳴ります」のような文に入れて確かめ、読み間違えるもの (花隈千冬、剣崎雌雄、小夜/SAYO、夏色花梨、小春六花、双葉湊音、彩澄しゅお、重音テト、星界、狐子、裏命、羽累 など) を入れている。`六花` は優先度を 9 にしないと文の中で「ロッカ」になるので、`六花亭` も登録して守っている。`IA` と `ONE` は一般の英語の読みを壊すので入れていない
- 登録しても元の読みのままのときは `priority` を上げる (`HIS`、`PET`、`EMU`、`口腔`、`火傷`、`鍛冶` などは 10 にした)。上げすぎるとほかの言葉を壊すので、効く中でいちばん低い値にする (`悪心` は 10 だと「最悪心が折れる」が「サイオシン」になるので 9、`小技` は 6。`音高` は 10 だと「音高い」が「オンコウイ」に、`平文` は 10 だと「太平文庫」が「フトヒラブンコ」になるので、どちらも 9)
- `裏面` は「ウラメン」にしている (3D やゲーム、物の裏側の面ではこちらで、カードや用紙の裏でも通じる)。「リメン」と読む決まった言い方は別に登録して守っている (`裏面工作`、`裏面史`、`裏面参照`、`裏面記載`、`裏面照射`、`裏面に続く`、`裏面に記載`、`表裏面`)。`replacements.json` にも同じ語を `裏面` より先に入れてある
- `priority` を上げると、ほかの単語の一部にも当たりやすくなる (`sed` を 10 にすると `sedan` が「セドアン」になったので外した。`VS` を 10 にしたので、小文字の `vs` も「ブイエス」と読む。`Hono` を 10 にすると `Honolulu` が「ホノ・ルール」になったので、`Honolulu` も登録して守っている)
- 読みはカタカナ。`accent` はアクセント核の位置 (何拍目の後で下がるか)。省略時は後ろから 3 拍目 (外来語や略語でよくある位置。「シーシャ'ープ」「ドットネ'ット」)
- `priority` は 0〜10 (省略時は 5)。エンジンの辞書の読みに負けるとき (`VS` が「バーサス」、`.NET` が「ネット」になる) に上げる
- 大文字と小文字は区別される (`JSON` と `json` は別に登録する)。ハイフンを含む表記 (`Hyper-V`、`UTF-8`) は、エンジンがハイフンで区切ってしまうので効かない
- 登録済みの単語は読みを更新し、`dictionary.json` に無い単語は消さない (VOICEVOX の画面で登録したものを残す)
- 登録後、その単語を含む読み上げ文のキャッシュを作り直す (VOICEVOX のキャラクターだけ)。ユーザー辞書は PC ごとなので、別の PC では `task dict` をもう一度実行する

### VOICEPEAK / CeVIO AI の読みの置き換え (`replacements.json`)

VOICEPEAK / CeVIO AI には `dictionary.json` が効かないので、**フックが読み上げる文の文字列を置き換える**。`replacements.json` は「表記 → 読み」の置き換え表で、VOICEVOX 以外のキャラクターのときだけ、書いてある順に置き換えてから合成する (VOICEVOX のキャラクターでは置き換えない)。

```json
{
  "千冬": "チフユ",
  "波音リツ": "ナミネリツ",
  "No.7": "ナンバーセブン"
}
```

- キャラクター名を入れてある。VOICEVOX・CeVIO AI・VOICEPEAK の日本語のキャラクターの名前を CeVIO AI に「次は○○で鳴ります」のような文で読ませ (外部連携の発音記号の取得で確かめた)、読み間違えるものを入れた。VOICEVOX のキャラクターの多く (波音リツ →「ナミオンリツ」、青山龍星 →「アオヤマリュウホシ」など) と、CeVIO / VOICEPEAK のキャラクターのうち文の中で崩れるもの (六花、湊音、星界など) が入っている
- 医療系・ゲーム系・3D 系の用語も入れてある (DICOM、PACS、FHIR、褥瘡、嚥下、口腔、Emu、PCSX2、roguelike、鍛冶、Houdini、NURBS、quaternion、四元数、視錐台 など)。`dictionary.json` に足した語を CeVIO AI に読ませ、読み間違えるもののうち、ほかの言葉の一部に当たりにくいものだけを入れた。短い略語 (`RIS`、`HIS`、`PET`、`MOD`、`TAS` は `RISC`、`HISTORY`、`MODE`、`TASK` に当たる) と、ほかの言葉に当たる漢字 (`悪心` は「最悪心が」、`小技` は「最小技術」、`入外` は「輸入外車」) は入れていない
- 音声・オーディオ系、AI まわり、電子工作系、セキュリティ系の用語も同じやり方で入れてある (FFmpeg、WASAPI、kHz、CLAUDE.md、HuggingFace、ESP32、I2C、SHA256、JWT、疎結合、採番 など)。ほかの言葉に当たる語は、長い表記を先に書いて守っている (`wav` の前に `waveform` と `wave`、`ASIO` の前に `CASIO`、`Hz` の前に `kHz`、`話速` の前に `会話速` と `電話速`、`音高` の前に `音高い` と `音高く`、`平文` の前に `公平文`)。守りきれない語は入れていない (`dB` は `loadBalancer` や `feedBack`、`OGG` は `LOGGER` や `TOGGLE`、`SHA` は `SHARED` や `SHADER`、`Pi` は `Pipeline`、`p値` は `tmp値` に当たる。`SHA256` や `SHA-256` のように数字まで書いた形は入れてある)
- VOICEPEAK は読みを調べる手段が無いので確かめていないが、同じ置き換えがかかる
- 読みはカタカナで書く (ひらがなだと前後のひらがなとつながって区切りが変わる。CeVIO AI で「次はなみねりつで」が「じは…」になった)。例外は `Emu` の「えみゅ」で、CeVIO AI はカタカナの「エミュ」を「エミユ」と読むのでひらがなにしている (`Cocos2d` も「ココスツーディー」だと崩れるので「ココスツウディー」、`被写界深度` は「ヒシャカイ」が「ヒシヤカイ」になるので「ひしゃかい深度」)
- 単純な文字列の置き換えなので、ほかの言葉の一部にも当たる。ふつうの言葉と重なる表記はフルネームで書く (`波音` は「なみおと」、`雨晴` は地名なので `波音リツ`・`雨晴はう` にしている)。短い表記と長い表記が重なるときは、長いほうを先に書く
- 置き換えたあとの文でキャッシュするので、`replacements.json` を変えたら `task warm-cache` をやり直す (定型文に置き換える表記が無ければ不要)
- それぞれのソフトのユーザー辞書に登録してもよい (`replacements.json` で置き換えたあとの文が辞書にかかる)。辞書は PC ごとなので、画面から登録する
  - CeVIO AI: 「トーク」メニューの「単語の登録」で、表記 (全角) と読み (全角カナ) を入れ、アクセントの位置をクリックして登録する。登録した単語は「トーク」メニューの「辞書の管理」で直せる。まとめて登録する機能は無いが、「続けて登録する」をオンにすると画面を閉じずに次の単語を入れられる ([単語の登録と辞書の管理](https://cevio.jp/guide/cevio_ai/talktrack/talk_06/))
  - VOICEPEAK: 上のバーのユーザー辞書のアイコンから「単語の追加」を選び、単語・発音 (カタカナ)・アクセント・品詞・優先度 (標準は 5) を入れて保存する ([辞書登録](https://www.ah-soft.com/voice/manual/05_dictionary.html))
  - VOICEPEAK の設定フォルダの `dic.json` を書き換えて登録する方法がネットで紹介されているが、非公式なので使わない。Windows で試したところ、最初に読み込んだ内容がどこかに保存され、そのあと `dic.json` を変えたり消したりしても反映されなかった
  - 登録しても、キャッシュ済みの文は前の読みのまま鳴る (`task warm-cache` は無い文だけ合成する)。作り直すときは `VoicevoxRunCached.exe -- <文> --engine <名前> -s <話者> --no-play --refresh` を実行する (`<文>` は `replacements.json` で置き換えたあとの文。キャッシュはその文で引く)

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
| `replacements.json` | VOICEPEAK / CeVIO AI で、読み上げる前に文を置き換える表 (表記 → 読み) |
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
