// Azureデプロイ用の設定ファイル
// このファイルはデプロイ時に環境に応じて書き換えることができます

// バックエンドURLの設定
// ローカル開発環境（Flaskサーバー）
const BACKEND_URL_LOCAL = 'http://localhost:5001';

// Azure Static Web Apps環境（API Functionsは同じオリジンを使用）
// Azure Static Web Appsでは、API Functionsは /api/ パスで自動的に利用可能
// そのため、バックエンドURLは現在のオリジンと同じになります
const getBackendUrl = () => {
    // 環境変数が設定されている場合はそれを使用（カスタムバックエンドURL）
    if (window.BACKEND_URL) {
        return window.BACKEND_URL;
    }

    // ローカルホストの場合はローカルFlaskサーバーを使用
    if (window.location.hostname === 'localhost' || window.location.hostname === '127.0.0.1') {
        return BACKEND_URL_LOCAL;
    }

    // Azure Static Web Apps環境では、API Functionsは同じオリジンで利用可能
    // /api/ パスは自動的にAzure Functionsにルーティングされる
    return window.location.origin;
};

// グローバルに公開
window.CONFIG = {
    BACKEND_URL: getBackendUrl()
};

// デバッグ用: コンソールに設定を出力
console.log('Backend URL:', window.CONFIG.BACKEND_URL);
