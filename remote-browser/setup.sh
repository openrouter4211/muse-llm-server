#!/usr/bin/env bash
# setup.sh - リモートブラウザの初回セットアップ (GitHub Codespaces 想定)
#
# 入れるもの: Chromium / TigerVNC / noVNC + websockify / Openbox / 日本語フォント
# 既存の LLM サーバー (llama-server, ポート8080) には一切触れません。
# 何度実行しても大丈夫なように作っています (冪等)。
#
# VNC パスワードについて:
#   コードには直書きしません。次のどちらかで渡してください。
#   1) 環境変数 VNC_PASSWORD (Codespaces の Secrets 推奨)
#   2) ファイル ~/.remote-browser/vnc_password.txt (権限 600 で置く)
#   どちらも無い場合はランダムなパスワードを生成して
#   ~/.remote-browser/vnc_password.txt (権限 600) に保存します。
#   パスワードの値そのものは画面にもログにも出しません。

set -euo pipefail

RB_HOME="${HOME}/.remote-browser"
mkdir -p "${RB_HOME}/run" "${RB_HOME}/logs" "${HOME}/.vnc"
chmod 700 "${RB_HOME}"

echo "==> パッケージをインストールします (sudo が必要です)"
SUDO=""
if [ "$(id -u)" -ne 0 ]; then
  SUDO="sudo"
fi

${SUDO} apt-get update

# Chromium のパッケージ名は環境 (Debian / Ubuntu) で違うので順に試す
CHROMIUM_PKG=""
for pkg in chromium chromium-browser google-chrome-stable; do
  if apt-cache show "${pkg}" >/dev/null 2>&1; then
    # Ubuntu の chromium-browser は snap ラッパーの場合があり Codespaces では動かない。
    # 実バイナリが入る chromium (Debian 系) を最優先にする。
    CHROMIUM_PKG="${pkg}"
    break
  fi
done

PACKAGES="tigervnc-standalone-server tigervnc-common tigervnc-tools novnc websockify openbox xterm dbus-x11 fonts-noto-cjk fonts-liberation ca-certificates curl openssl"
if [ -n "${CHROMIUM_PKG}" ]; then
  PACKAGES="${CHROMIUM_PKG} ${PACKAGES}"
else
  echo "警告: apt で入る Chromium パッケージが見つかりませんでした。" >&2
  echo "      その場合は Google Chrome の .deb を手動で入れてください (README 参照)。" >&2
fi

# shellcheck disable=SC2086
${SUDO} apt-get install -y --no-install-recommends ${PACKAGES}

echo "==> VNC パスワードを用意します"
PASS_FILE="${RB_HOME}/vnc_password.txt"
if [ -n "${VNC_PASSWORD:-}" ]; then
  printf '%s\n' "${VNC_PASSWORD}" > "${PASS_FILE}"
  chmod 600 "${PASS_FILE}"
  echo "    環境変数 VNC_PASSWORD から設定しました (値は表示しません)"
elif [ -f "${PASS_FILE}" ]; then
  chmod 600 "${PASS_FILE}"
  echo "    既存の ${PASS_FILE} を使います"
else
  # 24文字のランダムパスワードを生成してファイルにだけ保存する
  # (tr | head だと SIGPIPE で pipefail に引っかかるため openssl / python3 を使う)
  if command -v openssl >/dev/null 2>&1; then
    openssl rand -base64 32 | tr -dc 'A-Za-z0-9' | cut -c1-24 > "${PASS_FILE}"
  else
    python3 -c 'import secrets, string; print("".join(secrets.choice(string.ascii_letters + string.digits) for _ in range(24)))' > "${PASS_FILE}"
  fi
  printf '\n' >> "${PASS_FILE}"
  chmod 600 "${PASS_FILE}"
  echo "    ランダムなパスワードを生成し ${PASS_FILE} に保存しました (権限 600)"
  echo "    確認するときは Codespace のターミナルで: cat ~/.remote-browser/vnc_password.txt"
fi

# TigerVNC 用のパスワードファイルを作成 (値は出力しない)
# vncpasswd は tigervnc-tools パッケージに入っている (環境により tigervncpasswd という名前)
mkdir -p "${HOME}/.vnc"
chmod 700 "${HOME}/.vnc"
VNCPASSWD_BIN="$(command -v vncpasswd || command -v tigervncpasswd || true)"
if [ -z "${VNCPASSWD_BIN}" ]; then
  echo "vncpasswd が見つかりません。tigervnc-tools が入っているか確認してください。" >&2
  exit 1
fi
"${VNCPASSWD_BIN}" -f < "${PASS_FILE}" > "${HOME}/.vnc/passwd"
chmod 600 "${HOME}/.vnc/passwd"

# VNC 起動時のデスクトップ設定 (Openbox + Chromium)
cat > "${HOME}/.vnc/xstartup" <<'XSTARTUP'
#!/bin/sh
unset SESSION_MANAGER
unset DBUS_SESSION_BUS_ADDRESS
export LANG=ja_JP.UTF-8
openbox-session &
sleep 1
exec /bin/sh "${HOME}/.remote-browser/launch-chromium.sh"
XSTARTUP
chmod +x "${HOME}/.vnc/xstartup"

# Chromium 起動ラッパー (プロファイルは LLM サーバーと無関係な専用フォルダ)
cat > "${RB_HOME}/launch-chromium.sh" <<'LAUNCH'
#!/bin/sh
CHROME_BIN=""
for bin in chromium chromium-browser google-chrome google-chrome-stable; do
  if command -v "${bin}" >/dev/null 2>&1; then
    CHROME_BIN="${bin}"
    break
  fi
done
if [ -z "${CHROME_BIN}" ]; then
  xterm -e "echo 'Chromium が見つかりません。setup.sh のログを確認してください。'; sleep 30" &
  exit 1
fi
PROFILE="${HOME}/.remote-browser/chromium-profile"
mkdir -p "${PROFILE}"
exec "${CHROME_BIN}" \
  --user-data-dir="${PROFILE}" \
  --no-sandbox \
  --disable-gpu \
  --no-first-run \
  --no-default-browser-check \
  --disable-dev-shm-usage \
  --window-size=1260,760 \
  "https://www.google.com/" "https://chatgpt.com/"
LAUNCH
chmod +x "${RB_HOME}/launch-chromium.sh"

echo ""
echo "セットアップ完了。次は ./start.sh を実行してください。"
echo "既存の LLM サーバー (ポート8080) には触れていません。"
