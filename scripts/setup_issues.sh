#!/bin/bash

# GitHub CLI (gh) を使用して、docs/issues/ 内の Markdown ファイルから Issue を一括作成するスクリプト

if ! command -v gh &> /dev/null; then
    echo "Error: GitHub CLI (gh) がインストールされていません。"
    echo "インストール方法: brew install gh (macOS) など"
    exit 1
fi

# ログイン状態の確認
if ! gh auth status &> /dev/null; then
    echo "Error: GitHub にログインしていません。'gh auth login' を実行してください。"
    exit 1
fi

ISSUE_DIR="docs/issues"

if [ ! -d "$ISSUE_DIR" ]; then
    echo "Error: $ISSUE_DIR ディレクトリが見つかりません。"
    exit 1
fi

# ファイル名でソートして順次作成
# ファイル名が issue1_..., issue10_... となる場合に備えて -V (version sort) を使用
files=$(ls "$ISSUE_DIR"/issue*.md | sort -V)

for file in $files; do
    echo "Creating issue from $file..."

    # 最初の '#' で始まる行をタイトルとして抽出
    title=$(grep -m 1 "^# " "$file" | sed 's/^# //')

    if [ -z "$title" ]; then
        title=$(basename "$file")
    fi

    # 本文は1行目のタイトル行を除く（GitHub Issue のタイトルと重複しないようにする）
    body_file=$(mktemp)
    tail -n +2 "$file" > "$body_file"
    gh issue create --title "$title" --body-file "$body_file"
    rm -f "$body_file"

    # APIのレート制限を考慮して少し待機
    sleep 1
done

echo "完了しました！各自のリポジトリの 'Issues' タブを確認してください。"
