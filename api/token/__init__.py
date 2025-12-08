import os
import json
import logging
import requests
import azure.functions as func

# Azure Functions用のログ設定
logging.basicConfig(level=logging.INFO)
logger = logging.getLogger(__name__)

# Session configuration
session_config = {
    "session": {
        "type": "realtime",
        "model": os.environ.get("MODEL_DEPLOYMENT_NAME", "<your model deployment name>"),
        "instructions": "You are a helpful assistant.",
        "audio": {
            "output": {
                "voice": "marin",
            },
        },
    },
}


def main(req: func.HttpRequest) -> func.HttpResponse:
    """Generate ephemeral token for WebRTC session."""
    headers = {
        "Content-Type": "application/json",
        "Access-Control-Allow-Origin": "*",
        "Access-Control-Allow-Methods": "POST, OPTIONS",
        "Access-Control-Allow-Headers": "Content-Type",
    }

    # OPTIONSリクエスト（CORS preflight）の処理
    if req.method == "OPTIONS":
        return func.HttpResponse("", status_code=200, headers=headers)

    # POSTリクエストのみ処理
    if req.method != "POST":
        return func.HttpResponse(
            json.dumps({"error": "Method not allowed"}),
            status_code=405,
            headers=headers
        )

    try:
        # 環境変数から設定を取得
        azure_resource = os.environ.get("AZURE_RESOURCE")
        azure_api_key = os.environ.get("AZURE_OPENAI_API_KEY")

        if not azure_resource:
            return func.HttpResponse(
                json.dumps({"error": "AZURE_RESOURCE environment variable is not set"}),
                status_code=500,
                headers=headers
            )

        if not azure_api_key:
            return func.HttpResponse(
                json.dumps({
                    "error": "AZURE_OPENAI_API_KEY environment variable is not set. API key is required to avoid Teams authentication."
                }),
                status_code=500,
                headers=headers
            )

        # リクエストボディからカスタム設定を取得（オプション）
        try:
            req_body = req.get_json() or {}
        except ValueError:
            req_body = {}

        # セッション設定をマージ
        config = {**session_config, **req_body}

        # エフェメラルトークンをリクエスト
        url = f"https://{azure_resource}.openai.azure.com/openai/v1/realtime/client_secrets"

        # APIキーのみを使用
        request_headers = {
            "api-key": azure_api_key,
            "Content-Type": "application/json"
        }

        logger.info(f"Requesting token from: {url}")
        logger.info(f"Config: {config}")

        response = requests.post(url, json=config, headers=request_headers)

        logger.info(f"Response status: {response.status_code}")

        # エラーレスポンスの処理
        if not response.ok:
            error_detail = {
                "status_code": response.status_code,
                "response_text": response.text,
                "response_headers": dict(response.headers),
                "request_url": url,
            }
            logger.error(f"Error response: {error_detail}")
            return func.HttpResponse(
                json.dumps({
                    "error": f"Azure OpenAI API error: {response.status_code}",
                    "detail": response.text,
                    "url": url,
                    "status_code": response.status_code,
                }),
                status_code=response.status_code,
                headers=headers
            )

        # JSONレスポンスの解析
        try:
            token_data = response.json()
            # session_urlを構築
            ephemeral_token = token_data.get("value")
            session_id = token_data.get("session", {}).get("id")
            if ephemeral_token and session_id:
                # WebRTCセッションURLを構築
                session_url = f"wss://{azure_resource}.openai.azure.com/openai/v1/realtime/sessions/{session_id}?token={ephemeral_token}"
                token_data["session_url"] = session_url
            return func.HttpResponse(
                json.dumps(token_data),
                status_code=200,
                headers=headers
            )
        except ValueError as e:
            error_msg = f"Failed to parse JSON response: {str(e)}"
            logger.error(f"JSON parse error: {error_msg}")
            logger.error(f"Response text: {response.text}")
            return func.HttpResponse(
                json.dumps({
                    "error": error_msg,
                    "response_text": response.text,
                    "status_code": response.status_code
                }),
                status_code=500,
                headers=headers
            )

    except requests.exceptions.RequestException as e:
        error_msg = f"Request error: {str(e)}"
        logger.error(error_msg, exc_info=True)
        return func.HttpResponse(
            json.dumps({"error": error_msg, "type": "request_error"}),
            status_code=500,
            headers=headers
        )
    except Exception as e:
        error_msg = f"Unexpected error: {str(e)}"
        logger.error(error_msg, exc_info=True)
        error_detail = {"error": error_msg, "type": "unexpected_error"}
        if "400" in str(e):
            error_detail["hint"] = "Azure OpenAI API returned 400 Bad Request. Check API key and endpoint URL."
        return func.HttpResponse(
            json.dumps(error_detail),
            status_code=500,
            headers=headers
        )
