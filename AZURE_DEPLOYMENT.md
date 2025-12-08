# Azure Container Apps へのデプロイ手順

このプロジェクトをAzure Container Appsにデプロイする手順です。

## 前提条件

- Azure CLIがインストールされていること
- Azureサブスクリプションがあること
- Dockerがインストールされていること（ローカルビルドの場合）

## 方法1: Azure Container Apps（推奨）

### 1. Azure CLIでログイン

```bash
az login
az account set --subscription <your-subscription-id>
```

### 2. リソースグループの作成

```bash
az group create --name sts-test-rg --location japaneast
```

### 3. Container Apps環境の作成

```bash
az containerapp env create \
  --name sts-test-env \
  --resource-group sts-test-rg \
  --location japaneast
```

### 4. コンテナレジストリの作成（オプション）

既存のAzure Container Registry (ACR)がある場合はスキップしてください。

```bash
az acr create \
  --resource-group sts-test-rg \
  --name sts-test-acr \
  --sku Basic \
  --admin-enabled true
```

### 5. イメージのビルドとプッシュ

```bash
# ACRにログイン
az acr login --name sts-test-acr

# イメージをビルド
docker build -t sts-test-backend:latest .

# イメージをACRにプッシュ
az acr build --registry sts-test-acr --image sts-test-backend:latest .
```

### 6. 環境変数の設定

`.env`ファイルを確認し、以下の環境変数を準備します：

- `AZURE_RESOURCE`: Azure OpenAIリソース名
- `MODEL_DEPLOYMENT_NAME`: モデルデプロイメント名
- `AZURE_OPENAI_API_KEY`: Azure OpenAI APIキー

### 7. Container Appの作成

#### バックエンド（Flask）のデプロイ

```bash
az containerapp create \
  --name sts-test-backend \
  --resource-group sts-test-rg \
  --environment sts-test-env \
  --image sts-test-acr.azurecr.io/sts-test-backend:latest \
  --target-port 5001 \
  --ingress external \
  --env-vars \
    AZURE_RESOURCE=<your-azure-resource> \
    MODEL_DEPLOYMENT_NAME=<your-model-deployment-name> \
    AZURE_OPENAI_API_KEY=<your-api-key> \
    PORT=5001 \
    FLASK_ENV=production
```

#### フロントエンド（Nginx）のデプロイ

フロントエンドは静的ファイルなので、以下のいずれかの方法でデプロイできます：

**方法A: Azure Static Web Apps（推奨・完全統合版）**

Azure Static Web Appsのみでフロントエンドとバックエンド（Azure Functions）をデプロイする方法です。

```bash
# Static Web Apps拡張機能をインストール
az extension add --name staticwebapp

# Static Web Appを作成（API Functionsも含む）
az staticwebapp create \
  --name sts-test-app \
  --resource-group sts-test-rg \
  --location japaneast \
  --source . \
  --app-location "/" \
  --output-location "index.html" \
  --api-location "api"
```

**環境変数の設定:**

Azure PortalまたはAzure CLIで環境変数を設定します：

```bash
az staticwebapp appsettings set \
  --name sts-test-app \
  --resource-group sts-test-rg \
  --setting-names \
    AZURE_RESOURCE=<your-azure-resource> \
    MODEL_DEPLOYMENT_NAME=<your-model-deployment-name> \
    AZURE_OPENAI_API_KEY=<your-api-key>
```

詳細な手順は[AZURE_STATIC_WEB_APPS.md](./AZURE_STATIC_WEB_APPS.md)を参照してください。

**方法B: Container AppでNginxをデプロイ**

Container AppsでNginxを使用する場合は、カスタムDockerfileを作成する必要があります。

```bash
# Nginx用のDockerfileを作成してからデプロイ
az containerapp create \
  --name sts-test-frontend \
  --resource-group sts-test-rg \
  --environment sts-test-env \
  --image <your-acr>.azurecr.io/sts-test-frontend:latest \
  --target-port 80 \
  --ingress external \
  --min-replicas 1 \
  --max-replicas 1
```

**注意**: この方法は推奨されません。Azure Static Web Apps（方法A）を使用することを強く推奨します。

### 8. CORS設定の確認

バックエンドのContainer App URLを取得し、フロントエンドからアクセスできるようにCORSが正しく設定されているか確認してください。

```bash
# バックエンドのURLを取得
az containerapp show \
  --name sts-test-backend \
  --resource-group sts-test-rg \
  --query "properties.configuration.ingress.fqdn" \
  --output tsv
```

### 9. フロントエンドのバックエンドURLを更新

`index.html`内のバックエンドURLをContainer AppのURLに変更してください。

## 方法2: Azure App Service for Containers

### 1. App Serviceプランの作成

```bash
az appservice plan create \
  --name sts-test-plan \
  --resource-group sts-test-rg \
  --is-linux \
  --sku B1
```

### 2. Web Appの作成（バックエンド）

```bash
az webapp create \
  --name sts-test-backend \
  --resource-group sts-test-rg \
  --plan sts-test-plan \
  --deployment-container-image-name sts-test-acr.azurecr.io/sts-test-backend:latest
```

### 3. 環境変数の設定

```bash
az webapp config appsettings set \
  --name sts-test-backend \
  --resource-group sts-test-rg \
  --settings \
    AZURE_RESOURCE=<your-azure-resource> \
    MODEL_DEPLOYMENT_NAME=<your-model-deployment-name> \
    AZURE_OPENAI_API_KEY=<your-api-key> \
    PORT=5001 \
    WEBSITES_PORT=5001
```

### 4. フロントエンドのデプロイ

フロントエンドはAzure Static Web Appsを使用することを推奨します。

## 方法3: Azure Static Web Apps + Azure Functions（軽量版）

フロントエンドをStatic Web Apps、バックエンドをAzure Functionsにデプロイする方法です。

詳細は別途ドキュメントを参照してください。

## トラブルシューティング

### コンテナが起動しない

- ログを確認: `az containerapp logs show --name sts-test-backend --resource-group sts-test-rg`
- 環境変数が正しく設定されているか確認
- ポート番号が正しいか確認（5001）

### CORSエラー

- バックエンドのCORS設定を確認
- フロントエンドのURLが許可されているか確認

### Azure OpenAI API接続エラー

- APIキーが正しく設定されているか確認
- Azure OpenAIリソースが正しいリージョンにあるか確認
- ネットワークアクセス設定を確認

## セキュリティのベストプラクティス

1. **APIキーの管理**: Azure Key Vaultを使用してAPIキーを管理することを推奨します
2. **HTTPSの強制**: Container AppsはデフォルトでHTTPSをサポートしています
3. **認証の追加**: 必要に応じてAzure AD認証を追加してください

## コスト最適化

- 開発環境では最小構成（最小レプリカ数1）を使用
- 本番環境では適切なスケーリング設定を構成
- Azure Static Web Appsは無料プランで利用可能

## 参考リンク

- [Azure Container Apps ドキュメント](https://learn.microsoft.com/ja-jp/azure/container-apps/)
- [Azure Static Web Apps ドキュメント](https://learn.microsoft.com/ja-jp/azure/static-web-apps/)
- [Azure App Service ドキュメント](https://learn.microsoft.com/ja-jp/azure/app-service/)
