import json
import azure.functions as func


def main(req: func.HttpRequest) -> func.HttpResponse:
    """Health check endpoint."""
    headers = {
        "Content-Type": "application/json",
        "Access-Control-Allow-Origin": "*",
        "Access-Control-Allow-Methods": "GET, OPTIONS",
        "Access-Control-Allow-Headers": "Content-Type",
    }

    # OPTIONSリクエスト（CORS preflight）の処理
    if req.method == "OPTIONS":
        return func.HttpResponse("", status_code=200, headers=headers)

    return func.HttpResponse(
        json.dumps({"status": "ok"}),
        status_code=200,
        headers=headers
    )
