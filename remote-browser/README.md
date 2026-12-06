# リモートブラウザ試作

APIを使わず、サーバー（GitHub Codespaces）の中で動くブラウザを遠隔操作して
Google や ChatGPT の Web 版を開くための試作一式です。

## 仕組み

```
自分の端末のブラウザ
  └─ noVNC の画面 (ポート6080) ── websockify ── TigerVNC (:1 / ポート5901)
                                                        └─ Chromium (Google / ChatGPT を開く)
```

- ブラウザ本体は Codespace の中で動きます。自分の端末は画面を見て操作するだけです。
- 既存の LLM サーバー（Codespace「humble enigma」/ リポジトリ
  `github.com/openrouter4211/muse-llm-server`、llama-server・ポート8080）とは
  **別コンポーネント**として追加します。使うポート（5901 / 6080）もプロファイル置き場
  （`~/.remote-browser/`）も分けてあり、既存サーバーのファイルは消しません。

## ファイル

| ファイル | 役割 |
|---|---|
| `setup.sh` | 初回だけ実行。Chromium / TigerVNC / noVNC などを入れ、VNCパスワードを用意する |
| `start.sh` | VNC と noVNC を起動する（ポート6080） |
| `stop.sh` | リモートブラウザだけを止める |
| `index.html` | 入口サイト（Cloudflare Pages に Direct Upload する静的ページ） |
| `DEPLOY.md` | 公開までの手順と残作業 |
| `VERIFICATION.md` | この試作を作った環境での検証記録 |

## 起動手順（Codespace のターミナルで）

```bash
# 1) このフォルダのファイルを Codespace 内に置いた場所で
chmod +x setup.sh start.sh stop.sh

# 2) 初回だけ: パスワードを渡してセットアップ
#    Codespaces の Secrets に VNC_PASSWORD を登録しておくのが推奨。
#    何も渡さなければランダムパスワードが ~/.remote-browser/vnc_password.txt に保存される。
./setup.sh

# 3) 起動
./start.sh

# 4) Codespaces の「ポート」タブで 6080 を開く → /vnc.html で「接続」
#    VNC パスワードの確認:  cat ~/.remote-browser/vnc_password.txt
```

## 注意

- **VNCパスワードはコードに直書きしません。** 環境変数 `VNC_PASSWORD` か
  権限600のファイル `~/.remote-browser/vnc_password.txt` で渡します。
- ポート6080の公開範囲は **Private のまま**にしてください。
- ログイン（Google / ChatGPT）は、リモート画面の中で**本人が自分で**行います。
  パスワードや認証コードをこのリポジトリや入口サイトに書かないでください。
- ChatGPT はサーバー側IPを不審とみなして人間チェック（CAPTCHA等）を出すことが
  あります。その場合はそこで止まります。回避策は用意しません。
- Codespaces 無料枠はアイドルで自動停止します。止まっていたら Codespace を
  起動し直して `./start.sh` をもう一度実行してください。
  （無料枠は月120コア時間＝4コア機で約30時間までが目安）

## Chromium が apt で入らなかった場合

Ubuntu 系で `chromium-browser` が snap ラッパーしか無い環境では動きません。
その場合は Google Chrome 公式の .deb を入れてください（`start.sh` 側は
`google-chrome` コマンドも自動で探します）。
