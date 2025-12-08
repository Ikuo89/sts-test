#!/bin/bash

# Azure Container Apps へのデプロイスクリプト
# 使用方法: ./deploy.sh <resource-group> <container-app-name> <acr-name>

set -e

RESOURCE_GROUP=${1:-sts-test-rg}
CONTAINER_APP_NAME=${2:-sts-test-backend}
ACR_NAME=${3:-sts-test-acr}
ENV_NAME=${4:-sts-test-env}
LOCATION=${5:-japaneast}

echo "=== Azure Container Apps デプロイスクリプト ==="
echo "リソースグループ: $RESOURCE_GROUP"
echo "Container App名: $CONTAINER_APP_NAME"
echo "ACR名: $ACR_NAME"
echo "環境名: $ENV_NAME"
echo ""

# リソースグループの存在確認
if ! az group show --name $RESOURCE_GROUP &>/dev/null; then
    echo "リソースグループを作成中..."
    az group create --name $RESOURCE_GROUP --location $LOCATION
fi

# Container Apps環境の存在確認
if ! az containerapp env show --name $ENV_NAME --resource-group $RESOURCE_GROUP &>/dev/null; then
    echo "Container Apps環境を作成中..."
    az containerapp env create \
        --name $ENV_NAME \
        --resource-group $RESOURCE_GROUP \
        --location $LOCATION
fi

# ACRの存在確認
if ! az acr show --name $ACR_NAME --resource-group $RESOURCE_GROUP &>/dev/null; then
    echo "Azure Container Registryを作成中..."
    az acr create \
        --resource-group $RESOURCE_GROUP \
        --name $ACR_NAME \
        --sku Basic \
        --admin-enabled true
fi

# イメージのビルドとプッシュ
echo "イメージをビルド中..."
az acr build --registry $ACR_NAME --image $CONTAINER_APP_NAME:latest .

# 環境変数の読み込み
if [ ! -f .env ]; then
    echo "エラー: .envファイルが見つかりません"
    echo ".env.exampleをコピーして.envを作成し、必要な環境変数を設定してください"
    exit 1
fi

# .envファイルから環境変数を読み込む
source .env

# 環境変数の確認
if [ -z "$AZURE_RESOURCE" ] || [ -z "$MODEL_DEPLOYMENT_NAME" ] || [ -z "$AZURE_OPENAI_API_KEY" ]; then
    echo "エラー: 必要な環境変数が設定されていません"
    echo "AZURE_RESOURCE, MODEL_DEPLOYMENT_NAME, AZURE_OPENAI_API_KEY を設定してください"
    exit 1
fi

# Container Appの存在確認と作成/更新
if az containerapp show --name $CONTAINER_APP_NAME --resource-group $RESOURCE_GROUP &>/dev/null; then
    echo "Container Appを更新中..."
    az containerapp update \
        --name $CONTAINER_APP_NAME \
        --resource-group $RESOURCE_GROUP \
        --image $ACR_NAME.azurecr.io/$CONTAINER_APP_NAME:latest \
        --set-env-vars \
            AZURE_RESOURCE=$AZURE_RESOURCE \
            MODEL_DEPLOYMENT_NAME=$MODEL_DEPLOYMENT_NAME \
            AZURE_OPENAI_API_KEY=$AZURE_OPENAI_API_KEY \
            PORT=5001 \
            FLASK_ENV=production
else
    echo "Container Appを作成中..."
    az containerapp create \
        --name $CONTAINER_APP_NAME \
        --resource-group $RESOURCE_GROUP \
        --environment $ENV_NAME \
        --image $ACR_NAME.azurecr.io/$CONTAINER_APP_NAME:latest \
        --target-port 5001 \
        --ingress external \
        --env-vars \
            AZURE_RESOURCE=$AZURE_RESOURCE \
            MODEL_DEPLOYMENT_NAME=$MODEL_DEPLOYMENT_NAME \
            AZURE_OPENAI_API_KEY=$AZURE_OPENAI_API_KEY \
            PORT=5001 \
            FLASK_ENV=production
fi

# URLの取得
echo ""
echo "=== デプロイ完了 ==="
BACKEND_URL=$(az containerapp show \
    --name $CONTAINER_APP_NAME \
    --resource-group $RESOURCE_GROUP \
    --query "properties.configuration.ingress.fqdn" \
    --output tsv)

echo "バックエンドURL: https://$BACKEND_URL"
echo ""
echo "次のステップ:"
echo "1. index.html内のバックエンドURLを https://$BACKEND_URL に更新"
echo "2. フロントエンドをAzure Static Web Appsにデプロイ"
