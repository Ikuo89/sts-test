#!/bin/bash

# ローカル開発環境を起動するスクリプト
# Flaskバックエンドとフロントエンドの静的ファイルサーバーを起動

set -e

echo "=== ローカル開発環境を起動します ==="
echo ""

# 依存関係の確認
if ! python3 -c "import flask" 2>/dev/null; then
    echo "Flaskがインストールされていません。インストール中..."
    pip3 install -r requirements.txt
fi

# .envファイルの確認
if [ ! -f .env ]; then
    echo "警告: .envファイルが見つかりません"
    echo "env.exampleをコピーして.envを作成し、環境変数を設定してください"
fi

# バックエンドサーバー（Flask）をバックグラウンドで起動
echo "バックエンドサーバーを起動中... (http://localhost:5001)"
python3 app.py &
BACKEND_PID=$!

# 少し待ってからフロントエンドサーバーを起動
sleep 2

# フロントエンドサーバー（静的ファイル）を起動
echo "フロントエンドサーバーを起動中... (http://localhost:8000)"
cd /Users/hayakawaikuo/projects/sts-test
python3 -m http.server 8000 &
FRONTEND_PID=$!

echo ""
echo "=== サーバーが起動しました ==="
echo "バックエンド: http://localhost:5001"
echo "フロントエンド: http://localhost:8000"
echo ""
echo "ブラウザで http://localhost:8000 にアクセスしてください"
echo ""
echo "停止するには Ctrl+C を押してください"

# シグナルハンドラーを設定
trap "echo ''; echo 'サーバーを停止中...'; kill $BACKEND_PID $FRONTEND_PID 2>/dev/null; exit" INT TERM

# プロセスが終了するまで待機
wait
