#!/usr/bin/env bash
#
# init.lua では設定できない Rex.app の設定 (フォント・テーマ) を rex コマンドで
# 適用する。何度実行しても安全(冪等)。Rex.app を起動した状態で実行すること。
#
# 使い方: ~/.dotfiles/rex/apply-settings.sh [CLIENT]
#   CLIENT は `rex client ls` のラベルかID。省略時は接続中の Mac アプリを使う。

set -euo pipefail

FONT="UDEV Gothic NF"
FONT_SIZE=18
DARK_THEME="Dracula" # themes/ 配下のファイル名 (Ghostty形式)

REX_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

client="${1:-}"
if [[ -z "$client" ]]; then
    clients="$(rex client ls --json |
        jq -r '.clients[] | select(.info.kind == "app" and .info.platform == "macos") | .client_id')"
    if [[ -z "$clients" ]]; then
        echo "ERROR Rex.app が接続されていません -- 起動してから実行してください" >&2
        exit 1
    fi
    if [[ "$clients" == *$'\n'* ]]; then
        echo "ERROR Rex.app が複数接続されています -- CLIENT を引数で指定してください" >&2
        rex client ls >&2
        exit 1
    fi
    client="$clients"
fi

act() {
    rex -C "$client" do "$@"
}

act client.setting.terminal.typography.font value="$FONT"
echo "SET   フォント: $FONT"

act client.setting.terminal.typography.size value="$FONT_SIZE"
echo "SET   フォントサイズ: $FONT_SIZE"

# 取り込みを繰り返すとテーマが重複しうるので、未登録のときだけ取り込む
if err="$(act client.setting.themes.dark.palette value="$DARK_THEME" 2>&1)"; then
    echo "SET   ダークテーマ: $DARK_THEME"
elif [[ "$err" == *invalid_value* ]]; then
    act client.theme.import path="$REX_DIR/themes/$DARK_THEME"
    echo "SET   ダークテーマ: $DARK_THEME (新規取り込み)"
else
    echo "$err" >&2
    exit 1
fi
