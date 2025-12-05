import os
import threading
import time

import requests
from azure.identity import DefaultAzureCredential
from dotenv import load_dotenv

from flask import Flask, jsonify, request
from flask_cors import CORS

# Load environment variables from .env file
load_dotenv()

app = Flask(__name__)
CORS(app)  # Enable CORS for all routes

# Session configuration
session_config = {
    "session": {
        "type": "realtime",
        "model": os.getenv("MODEL_DEPLOYMENT_NAME", "<your model deployment name>"),
        "instructions": "You are a helpful assistant.",
        "audio": {
            "output": {
                "voice": "marin",
            },
        },
    },
}

# Get configuration from environment variables
azure_resource = os.getenv("AZURE_RESOURCE")  # e.g., 'your-azure-resource'
azure_api_key = os.getenv("AZURE_OPENAI_API_KEY")  # Optional: API key for authentication
resource_scope = "https://cognitiveservices.azure.com/.default"

# Token caching variables
cached_token = None
token_expiry = 0
token_lock = threading.Lock()


def get_bearer_token(resource_scope: str) -> str:
    """Get a bearer token using DefaultAzureCredential or API key with caching."""
    global cached_token, token_expiry

    # If API key is provided, use it directly (no caching needed)
    if azure_api_key:
        return azure_api_key

    # Otherwise, use DefaultAzureCredential
    current_time = time.time()

    # Check if we have a valid cached token (with 5 minute buffer before expiry)
    with token_lock:
        if cached_token and current_time < (token_expiry - 300):
            return cached_token

    # Get a new token
    try:
        credential = DefaultAzureCredential()
        token = credential.get_token(resource_scope)

        with token_lock:
            cached_token = token.token
            token_expiry = token.expires_on

        print(f"Acquired new bearer token, expires at: {time.ctime(token_expiry)}")
        return cached_token

    except Exception as e:
        print(f"Error acquiring token: {e}")
        raise


@app.route("/token", methods=["POST"])
def get_token():
    """Generate ephemeral token for WebRTC session."""
    try:
        if not azure_resource:
            return jsonify({"error": "AZURE_RESOURCE environment variable is not set"}), 500

        # Get bearer token
        bearer_token = get_bearer_token(resource_scope)

        # Get custom session config from request if provided
        # Use get_json with silent=True to avoid exception when body is empty
        custom_config = request.get_json(silent=True) or {}
        config = {**session_config, **custom_config}

        # Request ephemeral token from Azure OpenAI
        url = f"https://{azure_resource}.openai.azure.com/openai/v1/realtime/client_secrets"

        # Use API key header if API key is provided, otherwise use Bearer token
        if azure_api_key:
            headers = {"api-key": azure_api_key, "Content-Type": "application/json"}
        else:
            headers = {"Authorization": f"Bearer {bearer_token}", "Content-Type": "application/json"}

        print(f"Requesting token from: {url}")
        print(f"Config: {config}")
        print(f"Using API key: {bool(azure_api_key)}")
        print(f"Headers: {headers}")

        response = requests.post(url, json=config, headers=headers)

        # レスポンスの詳細をログに出力
        print(f"Response status: {response.status_code}")
        print(f"Response headers: {dict(response.headers)}")
        print(f"Response text (first 500 chars): {response.text[:500]}")

        # エラーレスポンスの詳細をログに出力
        if not response.ok:
            error_detail = {
                "status_code": response.status_code,
                "response_text": response.text,
                "response_headers": dict(response.headers),
                "request_url": url,
                "request_config": config,
            }
            print(f"Error response: {error_detail}")
            return jsonify(
                {
                    "error": f"Azure OpenAI API error: {response.status_code}",
                    "detail": response.text,
                    "url": url,
                    "status_code": response.status_code,
                }
            ), response.status_code

        # JSONレスポンスの解析を試みる
        try:
            token_data = response.json()
            # session_urlを構築(エフェメラルトークンとセッションIDを使用)
            # Microsoft Learnの記事によると、session_urlはclient_secretsレスポンスに含まれるはずですが、
            # 含まれていない場合は、エフェメラルトークンを使用してWebRTCエンドポイントに接続します
            ephemeral_token = token_data.get("value")
            session_id = token_data.get("session", {}).get("id")
            if ephemeral_token and session_id:
                # WebRTCセッションURLを構築(エフェメラルトークンをクエリパラメータとして使用)
                # 注意: 実際のエンドポイント形式はAPIバージョンによって異なる可能性があります
                session_url = f"wss://{azure_resource}.openai.azure.com/openai/v1/realtime/sessions/{session_id}?token={ephemeral_token}"
                token_data["session_url"] = session_url
            return jsonify(token_data)
        except ValueError as e:
            # JSON解析に失敗した場合
            error_msg = f"Failed to parse JSON response: {e!s}"
            print(f"JSON parse error: {error_msg}")
            print(f"Response text: {response.text}")
            return jsonify(
                {"error": error_msg, "response_text": response.text, "status_code": response.status_code}
            ), 500

    except requests.exceptions.RequestException as e:
        error_msg = f"Request error: {e!s}"
        print(error_msg)
        import traceback

        traceback.print_exc()
        return jsonify({"error": error_msg, "type": "request_error"}), 500
    except ValueError as e:
        # JSON解析エラーの場合
        error_msg = f"JSON parsing error: {e!s}"
        print(error_msg)
        import traceback

        traceback.print_exc()
        return jsonify({"error": error_msg, "type": "json_parse_error"}), 500
    except Exception as e:
        error_msg = f"Unexpected error: {e!s}"
        print(error_msg)
        import traceback

        traceback.print_exc()
        # エラーメッセージから詳細を抽出
        error_detail = {"error": error_msg, "type": "unexpected_error"}
        if "400" in str(e):
            error_detail["hint"] = "Azure OpenAI API returned 400 Bad Request. Check API key and endpoint URL."
        return jsonify(error_detail), 500


@app.route("/health", methods=["GET"])
def health():
    """Health check endpoint."""
    return jsonify({"status": "ok"})


if __name__ == "__main__":
    if not azure_resource:
        print("Warning: AZURE_RESOURCE environment variable is not set")
    port = int(os.getenv("PORT", 5001))  # デフォルトを5001に変更(macOSのAirPlayと競合を避けるため)
    host = os.getenv("HOST", "0.0.0.0")  # Dockerコンテナ内で動作するため0.0.0.0にバインド
    print(f"Starting server on http://{host}:{port}")
    app.run(debug=True, host=host, port=port)
