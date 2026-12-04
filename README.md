# slack-mcp-kit

自分の Slack アカウントを、AI（Muse / Claude Code / ChatGPT など）から「検索・閲覧」できるようにする、MCP サーバーのセットアップキットです。
サーバーは、自分の Cloudflare アカウントの Worker として動きます。AI が進められるところまで進め、**秘密情報の入力だけを人間が行う**作りです。

> このキットは、友達など、信頼できる人にだけ渡す前提です。公開範囲は自分で管理してください。

## 注意（必ず読んでください）
- **規約・ポリシーのリスク**: この方式は、ブラウザにログインしている自分のセッション情報（`xoxc-` トークンと `d` クッキー）を使います。Slack の公式なアプリ連携ではありません。Slack の利用規約や、ワークスペース（学校・組織）のルールに触れる可能性があります。**使う前に、自分の責任で確認してください。** 管理者の許可が取れるなら、公式の連携を優先してください。
- **権限**: このサーバーは、自分のアカウントと同じ権限で動きます。投稿や削除もできる作りです。AI には「書き込む前に文面を確認する」ルールを守らせてください（`AGENTS.md` に入っています）。
- **秘密情報**: トークン、クッキー、接続URL（認証キー入り）は、パスワードと同じです。チャット、GitHub、スクリーンショットに載せないでください。漏れたら、Slack からログアウトし直し、`MCP_AUTH_TOKEN` を作り直してください。
- **他人のアカウントは使わない**: 自分の Slack アカウントだけを使ってください。

## 必要なもの
- Node.js（推奨 20 以上）、`git`
- Cloudflare アカウント（無料プランで可）
- Claude Code か、MCP を追加できる ChatGPT
- Slack の自分のアカウント（ブラウザでログイン済み）

## いちばん簡単な進め方（AI に任せる）
1. このリポジトリを `git clone` して、フォルダで Claude Code を開く。
2. こう頼む:
   > AGENTS.md を読んで、その通りにセットアップを進めて。秘密情報は私が自分で入力するから、扱わないで。
3. AI が、インストール、型チェック、Cloudflare へのデプロイまで進めます。途中で、次の3つだけ、あなたが行います。
   - `npx wrangler login`（ブラウザで Cloudflare の許可を押す）
   - Slack の `xoxc-` トークンと `d` クッキーを取り出す
   - `bash scripts/setup-secrets.sh` に、その2つを貼り付ける

## 人間がやる作業の詳細
### xoxc トークン
1. Chrome で app.slack.com を開き、対象のワークスペースの画面にする。
2. 開発者ツール（Mac は `Cmd + Option + I`）の Console を開く。貼り付けを拒否されたら、`allow pasting` と入力して Enter。
3. 次を貼り付けて Enter（`T0XXXXXXX` は、URL に出ている team ID）:
   ```js
   JSON.parse(localStorage.localConfig_v2).teams["T0XXXXXXX"].token
   ```
   出てきた `xoxc-...` をコピーする。

### d クッキー
開発者ツールの Application タブ → Cookies → `https://app.slack.com` の、名前が `d` の行の Value（`xoxd-...`）をコピーする。値の中の `%` 付きの記号は、変えずにそのまま使う。

### スクリプトの実行
```bash
bash scripts/setup-secrets.sh
```
聞かれたら、Worker の URL、呼び名、`xoxc-`、`xoxd-` の順に入力します。貼り付けた内容は画面に表示されません。スクリプトが、Cloudflare の Secret の登録と、Claude Code への MCP 登録、接続確認までやります。最後に `tools/list HTTP: 200` と出れば成功です。

## 使い方
- Claude Code を再起動して、`list_workspaces` → `auth_test` を試す。自分のアカウントが出れば成功です。
- Muse（Meta の個人 AI エージェント）で使う場合は、`docs/MUSE_SETUP.md` を見てください。デプロイした Worker を、Muse のカスタムコネクタとして接続する手順です。
- ChatGPT でも使う場合は、`docs/CHATGPT_PROMPT.md` を使います。接続URLは、`setup-secrets.sh` の最後の質問でコピーできます。

## 中身
| パス | 説明 |
|---|---|
| `AGENTS.md` / `CLAUDE.md` | AI 向けの指示書（秘密情報を扱わない、書き込み前に確認する、など） |
| `scripts/setup-secrets.sh` | Secret の登録と MCP 登録を、非表示入力でまとめて行うスクリプト |
| `docs/MUSE_SETUP.md` | Muse のカスタムコネクタとして接続する手順 |
| `docs/CHATGPT_PROMPT.md` | ChatGPT 用のプロンプトの雛形 |
| `docs/SERVER_README.md` | サーバー本体の元の README（英語） |
| `src/` ほか | MCP サーバー本体（Cloudflare Worker / TypeScript） |

## 出どころ
サーバー本体のコード（`src/` など）は、前任者から引き継いだものです。公開リポジトリではありません。再配布してよいかは、元の作者に確認してください。
