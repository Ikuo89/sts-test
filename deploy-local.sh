#!/bin/bash

# ローカルからAzure Static Web Appsへ直接デプロイするスクリプト
# 使用方法: ./deploy-local.sh <deployment-token> [app-name] [resource-group]

set -e

DEPLOY_TOKEN=${1}
APP_NAME=${2:-sts-test-app}
RESOURCE_GROUP=${3:-sts-test-rg}

if [ -z "$DEPLOY_TOKEN" ]; then
    echo "エラー: デプロイトークンが必要です"
    echo ""
    echo "使用方法:"
    echo "  ./deploy-local.sh <deployment-token> [app-name] [resource-group]"
    echo ""
    echo "例:"
    echo "  ./deploy-local.sh YOUR_DEPLOYMENT_TOKEN"
    echo "  ./deploy-local.sh YOUR_DEPLOYMENT_TOKEN sts-test-app sts-test-rg"
    echo ""
    echo "デプロイトークンの取得方法:"
    echo "1. Azure PortalでStatic Web Appを開く"
    echo "2. 「管理」→「デプロイトークン」から取得"
    echo ""
    echo "または、Azure CLIを使用:"
    echo "  az staticwebapp secrets list \\"
    echo "    --name $APP_NAME \\"
    echo "    --resource-group $RESOURCE_GROUP \\"
    echo "    --query 'properties.apiKey' \\"
    echo "    --output tsv"
    exit 1
fi

# Node.jsのパスを設定（miseを使用している場合）
if [ -d "$HOME/.local/share/mise/installs/node" ]; then
    NODE_VERSION=$(ls -1 "$HOME/.local/share/mise/installs/node" | head -1)
    export PATH="$HOME/.local/share/mise/installs/node/$NODE_VERSION/bin:$PATH"
fi

# SWA CLIがインストールされているか確認
if ! command -v swa &> /dev/null; then
    echo "SWA CLIがインストールされていません。インストール中..."
    npm install -g @azure/static-web-apps-cli
fi

echo "=== Azure Static Web Apps へのローカルデプロイ ==="
echo "アプリ名: $APP_NAME"
echo "リソースグループ: $RESOURCE_GROUP"
echo ""

# デプロイの実行
# 親ディレクトリからデプロイする必要があるため、プロジェクト名を取得
PROJECT_DIR=$(basename "$(pwd)")
PARENT_DIR=$(dirname "$(pwd)")

echo "デプロイを開始します..."
cd "$PARENT_DIR" && swa deploy "$PROJECT_DIR/" \
    --deployment-token "$DEPLOY_TOKEN" \
    --app-name "$APP_NAME" \
    --resource-group "$RESOURCE_GROUP" \
    --api-location "$PROJECT_DIR/api" \
    --api-language "python" \
    --api-version "3.9" \
    --env production

echo ""
echo "=== デプロイ完了 ==="
echo "アプリのURLを確認するには:"
echo "  az staticwebapp show --name $APP_NAME --resource-group $RESOURCE_GROUP --query defaultHostname --output tsv"
