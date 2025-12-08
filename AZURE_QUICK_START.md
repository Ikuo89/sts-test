# Azure クイックスタートガイド

このガイドでは、このプロジェクトをAzureにデプロイする最短手順を説明します。

## 前提条件

- Azure CLIがインストールされていること
- Azureサブスクリプションがあること
- `.env`ファイルが設定されていること

## 手順

### 1. Azure CLIでログイン

```bash
az login
az account set --subscription <your-subscription-id>
```

### 2. デプロイスクリプトの実行

```bash
./deploy.sh
```

または、カスタムパラメータを指定：

```bash
./deploy.sh <resource-group> <container-app-name> <acr-name> <env-name> <location>
```

例：
```bash
./deploy.sh sts-test-rg sts-test-backend sts-test-acr sts-test-env japaneast
```

### 3. バックエンドURLの取得

デプロイ完了後、バックエンドURLが表示されます。このURLをコピーしてください。

例：
```
バックエンドURL: https://sts-test-backend.xxxxx.azurecontainerapps.io
```

### 4. フロントエンドの設定

#### 方法A: config.jsを直接編集

`config.js`ファイルを開き、`BACKEND_URL_AZURE`の値を更新：

```javascript
const BACKEND_URL_AZURE = 'https://sts-test-backend.xxxxx.azurecontainerapps.io';
```

#### 方法B: Azure Static Web Appsの環境変数を使用

Azure Static Web Appsの設定で環境変数`BACKEND_URL`を設定すると、自動的に使用されます。

### 5. フロントエンドのデプロイ

#### Azure Static Web Appsを使用する場合

1. Azure PortalでStatic Web Appを作成
2. GitHubリポジトリと連携（推奨）または手動デプロイ
3. 環境変数`BACKEND_URL`を設定（オプション）

#### 手動デプロイの場合

```bash
# Static Web Apps拡張機能をインストール
az extension add --name staticwebapp

# Static Web Appを作成
az staticwebapp create \
  --name sts-test-frontend \
  --resource-group sts-test-rg \
  --location japaneast \
  --source . \
  --app-location "/" \
  --output-location "index.html"
```

### 6. 動作確認

1. フロントエンドのURLにアクセス
2. ブラウザの開発者ツール（F12）を開く
3. コンソールで「Backend URL:」が正しく表示されているか確認
4. 「セッション開始」ボタンをクリックして動作確認

## トラブルシューティング

### バックエンドに接続できない

- `config.js`の`BACKEND_URL_AZURE`が正しく設定されているか確認
- ブラウザのコンソールでエラーメッセージを確認
- CORSエラーの場合は、バックエンドのCORS設定を確認

### CORSエラーが発生する

`app.py`のCORS設定を確認：

```python
CORS(app)  # すべてのオリジンを許可
```

または、特定のオリジンのみ許可：

```python
CORS(app, origins=["https://your-frontend-domain.azurestaticapps.net"])
```

### 環境変数が読み込まれない

- Container Appの環境変数設定を確認
- `.env`ファイルが正しく設定されているか確認
- デプロイ後に環境変数を更新した場合は、再デプロイが必要

## 次のステップ

- [AZURE_DEPLOYMENT.md](./AZURE_DEPLOYMENT.md)で詳細な設定方法を確認
- Azure Key Vaultを使用してAPIキーを安全に管理
- カスタムドメインの設定
- スケーリング設定の最適化
