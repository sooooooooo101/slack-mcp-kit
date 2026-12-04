#!/usr/bin/env bash
# 対話式セットアップ。秘密情報は「非表示入力」で受け取り、画面・ファイル・コマンドライン引数に残さない。
# 実行場所: リポジトリのルートで `bash scripts/setup-secrets.sh`
# 前提: `pnpm install` と `npx wrangler login` と `pnpm run deploy` が済んでいること。
set -euo pipefail
cd "$(dirname "$0")/.."

read -rp "デプロイした Worker のURL（例 https://slack-mcp-server.xxxx.workers.dev）: " URL
URL="${URL%/}"
case "$URL" in https://*.workers.dev) ;; *) echo "https://*.workers.dev の形式ではありません。中止します。"; exit 1;; esac
read -rp "ワークスペースの呼び名（半角英数字、例 team1）: " TEAM_NAME
[[ "$TEAM_NAME" =~ ^[A-Za-z0-9_-]+$ ]] || { echo "半角英数字のみにしてください。"; exit 1; }
read -rp "Claude Code に登録する名前（既定 slack-mcp）: " MCP_NAME
MCP_NAME="${MCP_NAME:-slack-mcp}"

echo
echo "貼り付けた内容は画面に表示されません。"
read -rsp "1/2  xoxc- トークンを貼り付けて Enter: " XOXC; echo
read -rsp "2/2  d クッキー（xoxd-...）を貼り付けて Enter: " XOXD; echo
case "$XOXC" in xoxc-*) ;; *) echo "xoxc- で始まっていません。中止します。"; exit 1;; esac
case "$XOXD" in xoxd-*) ;; *) echo "xoxd- で始まっていません。中止します。"; exit 1;; esac

MCP_TOKEN="$(openssl rand -hex 32)"
WS_JSON="$(XOXC="$XOXC" XOXD="$XOXD" TEAM_NAME="$TEAM_NAME" node -e '
  process.stdout.write(JSON.stringify([{name: process.env.TEAM_NAME, token: process.env.XOXC, cookie: process.env.XOXD, default: true}]))')"

echo "-> Cloudflare に Secret を登録中..."
printf '%s' "$MCP_TOKEN" | npx wrangler secret put MCP_AUTH_TOKEN >/dev/null
printf '%s' "$WS_JSON"   | npx wrangler secret put SLACK_WORKSPACES >/dev/null

if command -v claude >/dev/null 2>&1; then
  echo "-> Claude Code に MCP を登録中 ($MCP_NAME)..."
  claude mcp remove "$MCP_NAME" -s user >/dev/null 2>&1 || true
  claude mcp add -s user --transport http "$MCP_NAME" "$URL/mcp" --header "Authorization: Bearer $MCP_TOKEN" >/dev/null
else
  echo "-> claude コマンドが見つからないため、Claude Code への登録は省略しました。"
fi

echo "-> 接続確認..."
CODE="$(curl -s -o /dev/null -w '%{http_code}' -A 'slack-mcp-handoff-kit/1.0' -X POST "$URL/mcp" \
  -H "Authorization: Bearer $MCP_TOKEN" \
  -H 'content-type: application/json' -H 'accept: application/json, text/event-stream' \
  -d '{"jsonrpc":"2.0","id":1,"method":"tools/list"}')"
echo "tools/list HTTP: $CODE (200 なら成功)"

echo
read -rp "ChatGPT 用の接続URL（認証キー入り）をクリップボードにコピーしますか？ [y/N]: " ANS
if [[ "${ANS:-N}" =~ ^[Yy]$ ]] && command -v pbcopy >/dev/null 2>&1; then
  printf '%s' "$URL/mcp/$MCP_TOKEN" | pbcopy
  echo "コピーしました。ChatGPT のコネクタ設定に貼り付けたら、別の文字をコピーして上書きしてください。"
fi

unset XOXC XOXD MCP_TOKEN WS_JSON
echo "完了。Claude Code を再起動してください。"
