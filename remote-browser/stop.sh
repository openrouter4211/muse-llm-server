#!/usr/bin/env bash
# stop.sh - リモートブラウザだけを止める (LLM サーバーには触れない)
set -uo pipefail

RB_HOME="${HOME}/.remote-browser"
RUN_DIR="${RB_HOME}/run"

if [ -f "${RUN_DIR}/websockify.pid" ]; then
  PID="$(cat "${RUN_DIR}/websockify.pid")"
  if kill -0 "${PID}" 2>/dev/null; then
    kill "${PID}" && echo "websockify (pid ${PID}) を止めました"
  fi
  rm -f "${RUN_DIR}/websockify.pid"
fi

if command -v vncserver >/dev/null 2>&1; then
  vncserver -kill :1 2>/dev/null && echo "TigerVNC :1 を止めました" || echo "TigerVNC :1 は動いていませんでした"
fi

echo "完了。LLM サーバー (ポート8080) には触れていません。"
