#!/bin/bash

# Azure Static Web Apps へのデプロイスクリプト
# 使用方法: ./deploy-static-web-app.sh <resource-group> <app-name> <location>

set -e

RESOURCE_GROUP=${1:-sts-test-rg}
APP_NAME=${2:-sts-test-app}
LOCATION=${3:-japaneast}

echo "=== Azure Static Web Apps デプロイスクリプト ==="
echo "リソースグループ: $RESOURCE_GROUP"
echo "アプリ名: $APP_NAME"
echo "ロケーション: $LOCATION"
echo ""

# リソースグループの存在確認
if ! az group show --name $RESOURCE_GROUP &>/dev/null; then
    echo "リソースグループを作成中..."
    az group create --name $RESOURCE_GROUP --location $LOCATION
fi

# Static Web Apps拡張機能のインストール確認
if ! az extension show --name staticwebapp &>/dev/null; then
    echo "Static Web Apps拡張機能をインストール中..."
    az extension add --name staticwebapp
fi

# Static Web Appの存在確認
if az staticwebapp show --name $APP_NAME --resource-group $RESOURCE_GROUP &>/dev/null; then
    echo "Static Web Appは既に存在します: $APP_NAME"
    echo ""
    echo "環境変数を設定しますか？ (y/n)"
    read -r response
    if [[ "$response" =~ ^([yY][eE][sS]|[yY])$ ]]; then
        if [ ! -f .env ]; then
            echo "エラー: .envファイルが見つかりません"
            echo ".env.exampleをコピーして.envを作成し、必要な環境変数を設定してください"
            exit 1
        fi
        
        source .env
        
        if [ -z "$AZURE_RESOURCE" ] || [ -z "$MODEL_DEPLOYMENT_NAME" ] || [ -z "$AZURE_OPENAI_API_KEY" ]; then
            echo "エラー: 必要な環境変数が設定されていません"
            echo "AZURE_RESOURCE, MODEL_DEPLOYMENT_NAME, AZURE_OPENAI_API_KEY を設定してください"
            exit 1
        fi
        
        echo "環境変数を設定中..."
        az staticwebapp appsettings set \
            --name $APP_NAME \
            --resource-group $RESOURCE_GROUP \
            --setting-names \
                AZURE_RESOURCE=$AZURE_RESOURCE \
                MODEL_DEPLOYMENT_NAME=$MODEL_DEPLOYMENT_NAME \
                AZURE_OPENAI_API_KEY=$AZURE_OPENAI_API_KEY
        
        echo "環境変数の設定が完了しました"
    fi
else
    echo "Static Web Appを作成中..."
    echo ""
    echo "GitHubと連携してデプロイしますか？ (y/n)"
    echo "  y: GitHubリポジトリと連携（推奨、自動デプロイ）"
    echo "  n: 手動デプロイ（デプロイトークン方式）"
    read -r response
    
    if [[ "$response" =~ ^([yY][eE][sS]|[yY])$ ]]; then
        # GitHub連携
        echo ""
        echo "GitHub認証を行います..."
        az staticwebapp create \
            --name $APP_NAME \
            --resource-group $RESOURCE_GROUP \
            --location $LOCATION \
            --app-location "/" \
            --output-location "index.html" \
            --api-location "api" \
            --login-with-github
        
        echo ""
        echo "GitHubリポジトリを選択してください。"
        echo "デプロイが完了したら、環境変数を設定してください："
        echo ""
        echo "  az staticwebapp appsettings set \\"
        echo "    --name $APP_NAME \\"
        echo "    --resource-group $RESOURCE_GROUP \\"
        echo "    --setting-names \\"
        echo "      AZURE_RESOURCE=<your-azure-resource> \\"
        echo "      MODEL_DEPLOYMENT_NAME=<your-model-deployment-name> \\"
        echo "      AZURE_OPENAI_API_KEY=<your-api-key>"
    else
        # 手動デプロイ
        az staticwebapp create \
            --name $APP_NAME \
            --resource-group $RESOURCE_GROUP \
            --location $LOCATION \
            --app-location "/" \
            --output-location "index.html" \
            --api-location "api" \
            --sku Free
        
        echo ""
        echo "デプロイトークンを取得中..."
        DEPLOY_TOKEN=$(az staticwebapp secrets list \
            --name $APP_NAME \
            --resource-group $RESOURCE_GROUP \
            --query "properties.apiKey" \
            --output tsv)
        
        echo ""
        echo "=== デプロイトークン ==="
        echo "$DEPLOY_TOKEN"
        echo ""
        echo "このトークンを使用してデプロイできます："
        echo ""
        echo "  # SWA CLIをインストール"
        echo "  npm install -g @azure/static-web-apps-cli"
        echo ""
        echo "  # デプロイ"
        echo "  swa deploy ./ \\"
        echo "    --deployment-token $DEPLOY_TOKEN \\"
        echo "    --app-name $APP_NAME \\"
        echo "    --resource-group $RESOURCE_GROUP \\"
        echo "    --env production"
        echo ""
        
        # 環境変数の設定
        if [ -f .env ]; then
            source .env
            
            if [ -n "$AZURE_RESOURCE" ] && [ -n "$MODEL_DEPLOYMENT_NAME" ] && [ -n "$AZURE_OPENAI_API_KEY" ]; then
                echo "環境変数を設定しますか？ (y/n)"
                read -r env_response
                if [[ "$env_response" =~ ^([yY][eE][sS]|[yY])$ ]]; then
                    echo "環境変数を設定中..."
                    az staticwebapp appsettings set \
                        --name $APP_NAME \
                        --resource-group $RESOURCE_GROUP \
                        --setting-names \
                            AZURE_RESOURCE=$AZURE_RESOURCE \
                            MODEL_DEPLOYMENT_NAME=$MODEL_DEPLOYMENT_NAME \
                            AZURE_OPENAI_API_KEY=$AZURE_OPENAI_API_KEY
                    echo "環境変数の設定が完了しました"
                fi
            fi
        fi
    fi
fi

# URLの取得
echo ""
echo "=== デプロイ完了 ==="
APP_URL=$(az staticwebapp show \
    --name $APP_NAME \
    --resource-group $RESOURCE_GROUP \
    --query "defaultHostname" \
    --output tsv)

echo "アプリURL: https://$APP_URL"
echo ""
echo "次のステップ:"
echo "1. ブラウザで https://$APP_URL にアクセス"
echo "2. 環境変数が設定されていない場合は、Azure Portalで設定"
echo "3. 動作確認を行う"
