"""
AI Copilot API — streams Claude responses for maintenance questions.
Uses Anthropic's Messages API with server-sent events (SSE).
"""

import json
import os
import httpx
from fastapi import APIRouter, Depends
from fastapi.responses import StreamingResponse
from pydantic import BaseModel
from typing import AsyncGenerator

from services.firebase_admin import get_db
from services.jwt_middleware import verify_token

router = APIRouter()

ANTHROPIC_API_KEY = os.getenv("ANTHROPIC_API_KEY", "")
ANTHROPIC_URL     = "https://api.anthropic.com/v1/messages"

SYSTEM_PROMPT = """
You are PredictX Copilot, an expert AI maintenance engineer with deep knowledge of:
- Industrial machinery (lathes, mills, pumps, motors, conveyors, compressors)
- Predictive maintenance techniques and IIoT sensor data interpretation
- Root cause analysis and failure modes (bearing, gear, belt, seal, shaft)
- Safety protocols, OSHA standards and lockout/tagout procedures
- Lubrication, alignment, balancing and vibration analysis

Always structure responses with:
1. Direct answer / diagnosis
2. Root cause (if applicable)  
3. Step-by-step maintenance instructions
4. Safety precautions
5. Urgency: Immediate / Within 24h / Within 7 days / Scheduled

Be concise but complete. Use numbered lists for instructions.
"""


class ChatRequest(BaseModel):
    messages: list[dict]          # [{role, content}]
    machineContext: str | None = None
    machineId:     str | None = None


@router.post("/chat")
async def copilot_chat(
    req: ChatRequest,
    token: dict = Depends(verify_token),
):
    """Stream a response from Claude for the given chat history."""
    system = SYSTEM_PROMPT
    if req.machineContext:
        system += f"\n\nCurrent machine context:\n{req.machineContext}"

    # Log usage to Firestore
    try:
        get_db().collection("copilot_logs").add({
            "uid":       token.get("uid"),
            "machineId": req.machineId,
            "turns":     len(req.messages),
        })
    except Exception:
        pass

    return StreamingResponse(
        _stream_claude(req.messages, system),
        media_type="text/event-stream",
        headers={
            "Cache-Control":               "no-cache",
            "X-Accel-Buffering":           "no",
            "Access-Control-Allow-Origin": "*",
        },
    )


async def _stream_claude(
    messages: list[dict], system: str
) -> AsyncGenerator[str, None]:
    """Yield SSE data lines from the Anthropic streaming API."""
    payload = {
        "model":      "claude-sonnet-4-20250514",
        "max_tokens": 1024,
        "system":     system,
        "messages":   messages,
        "stream":     True,
    }
    headers = {
        "Content-Type":      "application/json",
        "x-api-key":         ANTHROPIC_API_KEY,
        "anthropic-version": "2023-06-01",
    }

    async with httpx.AsyncClient(timeout=60) as client:
        async with client.stream(
            "POST", ANTHROPIC_URL, json=payload, headers=headers
        ) as resp:
            if resp.status_code != 200:
                body = await resp.aread()
                yield f"data: {json.dumps({'error': body.decode()})}\n\n"
                return

            async for line in resp.aiter_lines():
                if not line.startswith("data: "):
                    continue
                data = line[6:].strip()
                if data == "[DONE]":
                    yield "data: [DONE]\n\n"
                    break
                try:
                    parsed = json.loads(data)
                    if parsed.get("type") == "content_block_delta":
                        text = parsed["delta"].get("text", "")
                        if text:
                            yield f"data: {json.dumps({'text': text})}\n\n"
                except Exception:
                    pass
