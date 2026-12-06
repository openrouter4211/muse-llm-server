#!/usr/bin/env bash
# start.sh - リモートブラウザ起動 (TigerVNC :1 / noVNC ポート6080)
#
# - VNC:        localhost:5901 (ディスプレイ :1)
# - noVNC:      http://localhost:6080/vnc.html  (Codespaces のポート転送で開く)
# - 既存の LLM サーバー (ポート8080) は停止・再起動しません。
# - すでに起動している場合は二重起動しません。

set -euo pipefail

RB_HOME="${HOME}/.remote-browser"
RUN_DIR="${RB_HOME}/run"
LOG_DIR="${RB_HOME}/logs"
mkdir -p "${RUN_DIR}" "${LOG_DIR}"

DISPLAY_NUM=1
VNC_PORT=5901
NOVNC_PORT=6080

if [ ! -f "${HOME}/.vnc/passwd" ]; then
  echo "先に ./setup.sh を実行してください (~/.vnc/passwd がありません)" >&2
  exit 1
fi

echo "==> TigerVNC を起動します (ディスプレイ :${DISPLAY_NUM}, ポート ${VNC_PORT})"
if pgrep -a Xvnc >/dev/null 2>&1 && pgrep -a Xvnc | grep -q ":${DISPLAY_NUM}"; then
  echo "    すでに起動しています"
else
  vncserver ":${DISPLAY_NUM}" \
    -geometry 1280x800 \
    -depth 24 \
    -localhost yes \
    -SecurityTypes VncAuth \
    >> "${LOG_DIR}/vncserver.log" 2>&1
  echo "    起動しました (ログ: ${LOG_DIR}/vncserver.log)"
fi

echo "==> noVNC (websockify) を起動します (ポート ${NOVNC_PORT})"
NOVNC_WEB="/usr/share/novnc"
if [ ! -d "${NOVNC_WEB}" ]; then
  echo "noVNC が見つかりません (${NOVNC_WEB})。setup.sh を実行してください。" >&2
  exit 1
fi

if [ -f "${RUN_DIR}/websockify.pid" ] && kill -0 "$(cat "${RUN_DIR}/websockify.pid")" 2>/dev/null; then
  echo "    すでに起動しています (pid $(cat "${RUN_DIR}/websockify.pid"))"
else
  nohup websockify --web "${NOVNC_WEB}" "${NOVNC_PORT}" "localhost:${VNC_PORT}" \
    > "${LOG_DIR}/websockify.log" 2>&1 &
  echo $! > "${RUN_DIR}/websockify.pid"
  sleep 1
  if kill -0 "$(cat "${RUN_DIR}/websockify.pid")" 2>/dev/null; then
    echo "    起動しました (pid $(cat "${RUN_DIR}/websockify.pid"))"
  else
    echo "    起動に失敗しました。ログを確認してください: ${LOG_DIR}/websockify.log" >&2
    exit 1
  fi
fi

cat <<EOF

起動完了。
- Codespaces の「ポート」タブでポート ${NOVNC_PORT} を開いてください。
  (URL は https://<codespace名>-${NOVNC_PORT}.app.github.dev の形になります)
- ブラウザで /vnc.html が開いたら「接続」を押し、
  VNC パスワード (Codespace のターミナルで
  cat ~/.remote-browser/vnc_password.txt で確認) を入力してください。
- ポートの公開範囲は「Private」のままにしてください (パスワードがあっても公開しない)。
- 止めるときは ./stop.sh です。LLM サーバー (ポート8080) は止まりません。
EOF
