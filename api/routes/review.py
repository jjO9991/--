"""
POST /review/analyze — 合同审查 SSE 流式接口。

Request body：
  { "messages": [...历史消息], "stance": "lessee"|"landlord"|"neutral" }

Stream frames：
  data: {"type":"text","content":"..."}
  data: {"type":"risk_summary","high":2,"medium":1,"low":1}
  data: {"type":"risk_card","risk": {...}}
  data: {"type":"done"}
"""

from __future__ import annotations

import json
import re
from typing import AsyncIterator

from fastapi import APIRouter
from fastapi.responses import StreamingResponse
from pydantic import BaseModel, Field

from prompts.review import REVIEW_SYSTEM
from schemas.sse_types import SSEType
from services.deepseek import stream_chat

router = APIRouter()


class ReviewRequest(BaseModel):
    messages: list[dict] = Field(..., description="聊天历史")
    stance: str = Field("neutral", description="lessee | landlord | neutral")


_STANCE_LABELS = {
    "lessee": "承租方",
    "landlord": "出租方",
    "neutral": "中立",
}

_RE_RISK_SUMMARY = re.compile(r"\[RISK_SUMMARY:\s*(\{.*?\})\s*\]")
_RE_RISK_CARD = re.compile(r"\[RISK_CARD:\s*(\{.*?\})\s*\]")


def _sse(frame: dict) -> bytes:
    return f"data: {json.dumps(frame, ensure_ascii=False)}\n\n".encode("utf-8")


def _parse_and_strip(text: str) -> tuple[str, list[dict]]:
    frames: list[dict] = []

    def _on_summary(m: re.Match) -> str:
        try:
            kv = json.loads(m.group(1))
        except json.JSONDecodeError:
            return ""
        frames.append({
            "type": SSEType.RISK_SUMMARY,
            "high": kv.get("high", 0),
            "medium": kv.get("medium", 0),
            "low": kv.get("low", 0),
        })
        return ""

    def _on_card(m: re.Match) -> str:
        try:
            card = json.loads(m.group(1))
        except json.JSONDecodeError:
            return ""
        # 校验 level
        level = card.get("level", "medium")
        if level not in ("high", "medium", "low"):
            level = "medium"
        frames.append({
            "type": SSEType.RISK_CARD,
            "risk": {
                "level": level,
                "title": str(card.get("title", "")),
                "quote": str(card.get("quote", ""))[:120],
                "plainLanguage": str(card.get("plainLanguage", "")),
                "suggestion": str(card.get("suggestion", "")),
            },
        })
        return ""

    text = _RE_RISK_SUMMARY.sub(_on_summary, text)
    text = _RE_RISK_CARD.sub(_on_card, text)
    return text, frames


def _chunk(s: str, size: int = 32) -> list[str]:
    return [s[i:i + size] for i in range(0, len(s), size)]


async def _event_stream(messages: list[dict], stance: str) -> AsyncIterator[bytes]:
    stance_label = _STANCE_LABELS.get(stance, "中立")
    system_prompt = REVIEW_SYSTEM + f"\n\n用户立场：{stance_label}。"

    full_messages = [{"role": "system", "content": system_prompt}] + messages
    buffer = ""

    try:
        async for token in stream_chat(full_messages):
            buffer += token
            # 如有未闭合标记，先不下发文本
            if "[" in buffer and not buffer.endswith("]"):
                continue
            clean, frames = _parse_and_strip(buffer)
            for f in frames:
                yield _sse(f)
            if clean.strip():
                for piece in _chunk(clean):
                    yield _sse({"type": SSEType.TEXT, "content": piece})
            buffer = ""
        if buffer:
            clean, frames = _parse_and_strip(buffer)
            for f in frames:
                yield _sse(f)
            if clean.strip():
                for piece in _chunk(clean):
                    yield _sse({"type": SSEType.TEXT, "content": piece})
    except RuntimeError as e:
        yield _sse({"type": SSEType.ERROR, "content": str(e)})
    except Exception:
        yield _sse({"type": SSEType.ERROR, "content": "服务器内部错误"})
    finally:
        yield _sse({"type": SSEType.DONE})


def _stream_wrapper(messages: list[dict], stance: str):
    async def gen():
        async for b in _event_stream(messages, stance):
            yield b
    return gen()


@router.post("/review/analyze")
async def review_analyze(req: ReviewRequest):
    gen = _stream_wrapper(req.messages, req.stance)
    return StreamingResponse(gen, media_type="text/event-stream", headers={
        "Cache-Control": "no-cache",
        "Connection": "keep-alive",
        "X-Accel-Buffering": "no",
    })
