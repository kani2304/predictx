"""
AI Copilot API — streams Claude or Gemini responses for maintenance questions.
Switch providers by setting AI_PROVIDER=claude (default) or AI_PROVIDER=gemini in .env
"""

import json
import os
import httpx
import google.generativeai as genai
from fastapi import APIRouter, Depends
from fastapi.responses import StreamingResponse
from pydantic import BaseModel
from typing import AsyncGenerator

from services.firebase_admin import get_db
from services.jwt_middleware import verify_token

router = APIRouter()

# ── Provider config ────────────────────────────────────────────────────────────
ANTHROPIC_API_KEY = os.getenv("ANTHROPIC_API_KEY", "")
ANTHROPIC_URL     = "https://api.anthropic.com/v1/messages"

GEMINI_API_KEY    = os.getenv("GEMINI_API_KEY", "")
AI_PROVIDER       = os.getenv("AI_PROVIDER", "claude").lower()  # "claude" or "gemini"

if GEMINI_API_KEY:
    genai.configure(api_key=GEMINI_API_KEY)

# ── Shared system prompt ───────────────────────────────────────────────────────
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
    messages: list[dict]           # [{role, content}]
    machineContext: str | None = None
    machineId:     str | None = None


@router.post("/chat")
async def copilot_chat(
    req: ChatRequest,
    token: dict = Depends(verify_token),
):
    """Stream a response from the configured AI provider (Claude or Gemini)."""
    system = SYSTEM_PROMPT
    if req.machineContext:
        system += f"\n\nCurrent machine context:\n{req.machineContext}"

    # Log usage to Firestore
    try:
        get_db().collection("copilot_logs").add({
            "uid":       token.get("uid"),
            "machineId": req.machineId,
            "turns":     len(req.messages),
            "provider":  AI_PROVIDER,
        })
    except Exception:
        pass

    SSE_HEADERS = {
        "Cache-Control":               "no-cache",
        "X-Accel-Buffering":           "no",
        "Access-Control-Allow-Origin": "*",
    }

    if AI_PROVIDER == "gemini":
        return StreamingResponse(
            _stream_gemini(req.messages, system),
            media_type="text/event-stream",
            headers=SSE_HEADERS,
        )
    else:
        return StreamingResponse(
            _stream_claude(req.messages, system),
            media_type="text/event-stream",
            headers=SSE_HEADERS,
        )


# ── Claude streaming ───────────────────────────────────────────────────────────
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


# ── Gemini streaming ───────────────────────────────────────────────────────────
async def _stream_gemini(
    messages: list[dict], system: str
) -> AsyncGenerator[str, None]:
    """Yield SSE data lines from the Gemini streaming API."""
    try:
        model = genai.GenerativeModel(
            model_name="gemini-1.5-flash",
            system_instruction=system,
        )

        # Convert [{role, content}] → Gemini history format
        # Gemini uses "user" / "model" roles; all but the last message go into history
        history = []
        for msg in messages[:-1]:
            history.append({
                "role":  "user" if msg["role"] == "user" else "model",
                "parts": [msg["content"]],
            })

        chat     = model.start_chat(history=history)
        last_msg = messages[-1]["content"]

        response = await chat.send_message_async(last_msg, stream=True)
        async for chunk in response:
            text = chunk.text
            if text:
                yield f"data: {json.dumps({'text': text})}\n\n"

        yield "data: [DONE]\n\n"

    except Exception as e:
        yield f"data: {json.dumps({'error': str(e)})}\n\n"
