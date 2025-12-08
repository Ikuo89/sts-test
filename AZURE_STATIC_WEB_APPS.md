# Azure Static Web Apps のみでのデプロイ手順

このプロジェクトをAzure Static Web Appsのみでデプロイする手順です。フロントエンドとバックエンド（Azure Functions）の両方を1つのStatic Web Appにデプロイします。

## 前提条件

- Azure CLIがインストールされていること
- Azureサブスクリプションがあること
- GitHubアカウント（推奨）または手動デプロイ用のリポジトリ

## アーキテクチャ

- **フロントエンド**: 静的HTMLファイル（`index.html`）
- **バックエンド**: Azure Functions（`/api/` 配下）
  - `/api/websocket-url` - WebSocket URL取得エンドポイント
  - `/api/token` - エフェメラルトークン生成エンドポイント（オプション）
  - `/api/health` - ヘルスチェックエンドポイント

## デプロイ手順

### 1. Azure CLIでログイン

```bash
az login
az account set --subscription <your-subscription-id>
```

### 2. リソースグループの作成

```bash
az group create --name sts-test-rg --location japaneast
```

### 3. Azure Static Web Appの作成

#### 方法A: GitHubリポジトリと連携（推奨）

```bash
# Static Web Apps拡張機能をインストール
az extension add --name staticwebapp

# Static Web Appを作成（GitHubと連携）
az staticwebapp create \
  --name sts-test-app \
  --resource-group sts-test-rg \
  --location japaneast \
  --app-location "/" \
  --output-location "index.html" \
  --api-location "api" \
  --login-with-github
```

このコマンドを実行すると、GitHub認証が求められ、自動的にGitHub Actionsワークフローが作成されます。

#### 方法B: 手動デプロイ

```bash
# Static Web Appを作成（デプロイトークン方式）
az staticwebapp create \
  --name sts-test-app \
  --resource-group sts-test-rg \
  --location japaneast \
  --app-location "/" \
  --output-location "index.html" \
  --api-location "api" \
  --sku Free
```

デプロイトークンを取得：

```bash
az staticwebapp secrets list \
  --name sts-test-app \
  --resource-group sts-test-rg \
  --query "properties.apiKey" \
  --output tsv
```

### 4. 環境変数の設定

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

**重要**: APIキーなどの機密情報は、Azure Key Vaultを使用することを推奨します（後述）。

### 5. デプロイの実行

#### GitHub連携の場合

コードをGitHubにプッシュすると、自動的にデプロイが開始されます：

```bash
git add .
git commit -m "Deploy to Azure Static Web Apps"
git push origin main
```

GitHub Actionsのワークフローが自動的に実行され、デプロイが完了します。

#### 手動デプロイの場合

[Azure Static Web Apps CLI (SWA CLI)](https://azure.github.io/static-web-apps-cli/)を使用：

```bash
# SWA CLIをインストール
npm install -g @azure/static-web-apps-cli

# デプロイ
swa deploy ./ \
  --deployment-token <your-deployment-token> \
  --app-name sts-test-app \
  --resource-group sts-test-rg \
  --env production
```

### 6. 動作確認

1. Azure PortalでStatic Web AppのURLを確認
2. ブラウザでアクセス
3. ブラウザの開発者ツール（F12）を開く
4. コンソールで「Backend URL:」が正しく表示されているか確認
5. 「セッション開始」ボタンをクリックして動作確認

## プロジェクト構成

```
sts-test/
├── api/                    # Azure Functions（バックエンド）
│   ├── websocket-url/
│   │   └── __init__.py     # WebSocket URL取得
│   ├── token/
│   │   └── __init__.py      # エフェメラルトークン生成（オプション）
│   └── health/
│       └── __init__.py      # ヘルスチェック
├── index.html              # フロントエンド
├── config.js               # 設定ファイル
├── host.json               # Azure Functions設定
├── requirements-functions.txt  # Azure Functions依存関係
├── staticwebapp.config.json    # Static Web Apps設定
└── .github/workflows/
    └── azure-static-web-apps.yml  # GitHub Actionsワークフロー
```

## 環境変数の管理

### Azure Portalでの設定

1. Azure PortalでStatic Web Appを開く
2. 「設定」→「アプリケーション設定」を選択
3. 「アプリケーション設定」セクションで環境変数を追加

### Azure Key Vaultを使用する場合（推奨）

機密情報（APIキーなど）はAzure Key Vaultで管理することを推奨します：

```bash
# Key Vaultを作成
az keyvault create \
  --name sts-test-kv \
  --resource-group sts-test-rg \
  --location japaneast

# シークレットを保存
az keyvault secret set \
  --vault-name sts-test-kv \
  --name "AzureOpenAI-API-Key" \
  --value <your-api-key>

# Static Web AppにKey Vault参照を設定
az staticwebapp appsettings set \
  --name sts-test-app \
  --resource-group sts-test-rg \
  --setting-names \
    AZURE_OPENAI_API_KEY="@Microsoft.KeyVault(SecretUri=https://sts-test-kv.vault.azure.net/secrets/AzureOpenAI-API-Key/)"
```

## ローカル開発

### 1. Azure Functions Core Toolsのインストール

```bash
# macOS
brew tap azure/functions
brew install azure-functions-core-tools@4

# または npm
npm install -g azure-functions-core-tools@4 --unsafe-perm true
```

### 2. 依存関係のインストール

```bash
pip install -r requirements-functions.txt
```

### 3. 環境変数の設定

`.env`ファイルを作成：

```
AZURE_RESOURCE=your-azure-resource-name
MODEL_DEPLOYMENT_NAME=your-model-deployment-name
AZURE_OPENAI_API_KEY=your-api-key-here
```

### 4. ローカルで実行

```bash
# Azure Functionsを起動
func start --python

# 別のターミナルで静的ファイルサーバーを起動（オプション）
python -m http.server 8000
```

ブラウザで `http://localhost:8000` にアクセスしてください。

## トラブルシューティング

### API Functionsが404エラーを返す

- `api/` ディレクトリが正しく配置されているか確認
- `host.json` が存在するか確認
- Azure Portalで「Functions」セクションを確認し、Functionsが正しくデプロイされているか確認

### 環境変数が読み込まれない

- Azure Portalで環境変数が正しく設定されているか確認
- 環境変数を変更した場合は、再デプロイが必要な場合があります
- Functionsのログを確認：Azure Portal → Static Web App → 「Functions」→ ログを確認

### CORSエラー

- `host.json`のCORS設定を確認
- 各FunctionのCORSヘッダーが正しく設定されているか確認

### WebSocket接続エラー

- Azure OpenAIリソースが正しいリージョンにあるか確認
- APIキーが正しく設定されているか確認
- ブラウザのコンソールでエラーメッセージを確認

## カスタムドメインの設定

```bash
az staticwebapp hostname set \
  --name sts-test-app \
  --resource-group sts-test-rg \
  --hostname <your-custom-domain>
```

## コスト

Azure Static Web Appsの無料プランでは：
- 月間100GBの帯域幅
- 無制限の認証
- カスタムドメイン対応

詳細は[Azure Static Web Appsの価格](https://azure.microsoft.com/ja-jp/pricing/details/app-service/static/)を参照してください。

## 参考リンク

- [Azure Static Web Apps ドキュメント](https://learn.microsoft.com/ja-jp/azure/static-web-apps/)
- [Azure Functions ドキュメント](https://learn.microsoft.com/ja-jp/azure/azure-functions/)
- [Azure Static Web Apps CLI](https://azure.github.io/static-web-apps-cli/)
