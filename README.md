# GPT Realtime API - WebRTC Demo

このプロジェクトは、Azure OpenAI GPT Realtime APIをWebRTC経由で使用するデモアプリケーションです。

## 前提条件

- Python 3.8以上
- Azure サブスクリプション
- Azure OpenAI リソース（サポートされているリージョンで作成）
- 以下のいずれかのモデルがデプロイされていること:
  - `gpt-4o-realtime-preview`
  - `gpt-4o-mini-realtime-preview`
  - `gpt-realtime`
  - `gpt-realtime-mini`

## セットアップ

### 方法1: Docker Composeを使用（推奨）

#### 1. 環境変数の設定

`.env.example`を`.env`にコピーして、実際の値を設定してください：

```bash
cp .env.example .env
```

`.env`ファイルを編集：

```
AZURE_RESOURCE=your-azure-resource-name
MODEL_DEPLOYMENT_NAME=your-model-deployment-name
AZURE_OPENAI_API_KEY=your-api-key-here  # オプション
```

#### 2. Docker Composeで起動

```bash
docker compose up
```

これで以下が起動します：
- **バックエンドサーバー**: `http://localhost:5001`（hot reload対応）
- **フロントエンド**: `http://localhost:8000`

#### 3. ブラウザでアクセス

ブラウザで`http://localhost:8000`にアクセスしてください。

#### 4. 停止

```bash
docker compose down
```

### 方法2: ローカル環境で実行

#### 1. 依存関係のインストール

```bash
pip install -r requirements.txt
```

#### 2. 環境変数の設定

`.env.example`を`.env`にコピーして、実際の値を設定してください：

```bash
cp .env.example .env
```

`.env`ファイルを編集：

```
AZURE_RESOURCE=your-azure-resource-name
MODEL_DEPLOYMENT_NAME=your-model-deployment-name
```

#### 3. Azure認証の設定

このアプリケーションは`DefaultAzureCredential`を使用してAzureに認証します。以下のいずれかの方法で認証を設定してください：

- **Azure CLI**: `az login`を実行
- **環境変数**: `AZURE_CLIENT_ID`, `AZURE_CLIENT_SECRET`, `AZURE_TENANT_ID`を設定
- **マネージドID**: Azure環境で実行する場合

詳細は[Azure Identity ドキュメント](https://learn.microsoft.com/ja-jp/python/api/azure-identity/azure.identity.defaultazurecredential)を参照してください。

#### 4. サーバーの起動

```bash
python app.py
```

サーバーは`http://localhost:5001`で起動します。

#### 5. ブラウザでアプリケーションを開く

`index.html`をブラウザで開くか、ローカルサーバーでホストしてください：

```bash
# Pythonの簡易HTTPサーバーを使用する場合
python -m http.server 8000
```

その後、ブラウザで`http://localhost:8000`にアクセスしてください。

## 使用方法

1. ブラウザでアプリケーションを開く
2. 「セッション開始」ボタンをクリック
3. テキストメッセージを入力して「送信」ボタンをクリック
4. AIからの音声応答が再生されます
5. 「セッション終了」ボタンでセッションを終了

## ファイル構成

- `app.py`: Flaskバックエンドサーバー（エフェメラルトークン生成）
- `index.html`: WebRTCクライアント（フロントエンド）
- `requirements.txt`: Python依存関係
- `.env.example`: 環境変数のテンプレート

## トラブルシューティング

### 認証エラー

- Azure CLIでログインしているか確認: `az account show`
- 環境変数が正しく設定されているか確認
- Azure OpenAIリソースへのアクセス権限があるか確認

### セッション接続エラー

- Azure OpenAIリソースが正しいリージョンにあるか確認
- モデルが正しくデプロイされているか確認
- ブラウザのコンソールでエラーメッセージを確認

### 音声が再生されない

- ブラウザのオーディオ設定を確認
- ブラウザのコンソールでエラーメッセージを確認
- HTTPS接続が必要な場合があります（一部のブラウザでは）

## 参考資料

### Azure OpenAI Realtime API
- [WebRTC経由でGPT Realtime APIを使用する](https://learn.microsoft.com/ja-jp/azure/ai-foundry/openai/how-to/realtime-audio-webrtc?view=foundry-classic)
- [Azure OpenAI ドキュメント](https://learn.microsoft.com/ja-jp/azure/ai-foundry/openai/)
- [Azure OpenAI Realtime API 概要](https://learn.microsoft.com/ja-jp/azure/ai-foundry/openai/concepts/realtime-api?view=foundry-classic)
- [Azure OpenAI Realtime API リファレンス](https://learn.microsoft.com/ja-jp/azure/ai-foundry/openai/reference/realtime-api?view=foundry-classic)

### OpenAI Realtime API (ネイティブ版 - 参考)
- [OpenAI Realtime API ドキュメント](https://platform.openai.com/docs/guides/realtime)
- [OpenAI Realtime API サーバー制御 (Sideband Connections)](https://platform.openai.com/docs/guides/realtime-server-controls)
- [OpenAI Realtime API リファレンス](https://platform.openai.com/docs/api-reference/realtime)

### 認証とセキュリティ
- [Azure Identity ドキュメント](https://learn.microsoft.com/ja-jp/python/api/azure-identity/azure.identity.defaultazurecredential)
- [Azure OpenAI 認証](https://learn.microsoft.com/ja-jp/azure/ai-foundry/openai/how-to/authentication?view=foundry-classic)

### WebSocket/WebRTC
- [WebSocket API (MDN)](https://developer.mozilla.org/ja/docs/Web/API/WebSocket)
- [WebRTC API (MDN)](https://developer.mozilla.org/ja/docs/Web/API/WebRTC_API)

## Azureへのデプロイ

このプロジェクトをAzureにデプロイする方法は2つあります：

### 方法1: Azure Static Web Appsのみ（推奨・シンプル）

フロントエンドとバックエンド（Azure Functions）を1つのStatic Web Appにデプロイします。

**クイックスタート:**

1. Azure CLIでログイン: `az login`
2. Static Web Appを作成（詳細は[AZURE_STATIC_WEB_APPS.md](./AZURE_STATIC_WEB_APPS.md)を参照）
3. 環境変数を設定
4. GitHubにプッシュして自動デプロイ

詳細な手順は[AZURE_STATIC_WEB_APPS.md](./AZURE_STATIC_WEB_APPS.md)を参照してください。

### 方法2: Azure Container Apps

バックエンドをContainer Apps、フロントエンドをStatic Web Appsに分離してデプロイします。

**クイックスタート:**

1. Azure CLIでログイン: `az login`
2. デプロイスクリプトを実行: `./deploy.sh`
3. バックエンドURLを取得して、`config.js`を更新
4. フロントエンドをAzure Static Web Appsにデプロイ

詳細な手順は[AZURE_DEPLOYMENT.md](./AZURE_DEPLOYMENT.md)を参照してください。
