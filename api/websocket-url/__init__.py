import os
import json
import logging
import azure.functions as func

# Azure Functions用のログ設定
logging.basicConfig(level=logging.INFO)
logger = logging.getLogger(__name__)


def main(req: func.HttpRequest) -> func.HttpResponse:
    """Get WebSocket URL for Realtime API."""
    try:
        # CORSヘッダーを設定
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

        # 環境変数から設定を取得
        azure_resource = os.environ.get("AZURE_RESOURCE")
        model_deployment = os.environ.get("MODEL_DEPLOYMENT_NAME")
        azure_api_key = os.environ.get("AZURE_OPENAI_API_KEY")

        # 必須パラメータのチェック
        if not azure_resource:
            return func.HttpResponse(
                json.dumps({"error": "AZURE_RESOURCE environment variable is not set"}),
                status_code=500,
                headers=headers
            )

        if not model_deployment:
            return func.HttpResponse(
                json.dumps({"error": "MODEL_DEPLOYMENT_NAME environment variable is not set"}),
                status_code=500,
                headers=headers
            )

        if not azure_api_key:
            return func.HttpResponse(
                json.dumps({
                    "error": "AZURE_OPENAI_API_KEY environment variable is not set. API key is required for WebSocket connections to avoid Teams authentication."
                }),
                status_code=500,
                headers=headers
            )

        # Build WebSocket URL
        # GA version: wss://{resource}.openai.azure.com/openai/v1/realtime?model={deployment-name}
        websocket_url = f"wss://{azure_resource}.openai.azure.com/openai/v1/realtime?model={model_deployment}"

        # APIキーのみを使用（Bearer tokenは使用しない）
        auth_info = {
            "api_key": azure_api_key
        }

        response_data = {
            "websocket_url": websocket_url,
            "auth": auth_info
        }

        logger.info(f"WebSocket URL generated for resource: {azure_resource}")

        return func.HttpResponse(
            json.dumps(response_data),
            status_code=200,
            headers=headers
        )

    except Exception as e:
        error_msg = f"Unexpected error: {str(e)}"
        logger.error(error_msg, exc_info=True)
        return func.HttpResponse(
            json.dumps({"error": error_msg, "type": "unexpected_error"}),
            status_code=500,
            headers=headers
        )
