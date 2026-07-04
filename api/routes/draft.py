"""
POST /draft/generate — 合同生成 SSE 流式接口。

Request body：
  { "messages": [ {"role":"user","content":"..."}, ... ], "mode": "draft" }

Stream frames：
  data: {"type":"text","content":"..."}
  data: {"type":"field_update","fields":[{id,value}]}
  data: {"type":"completeness","total":3,"count":12}
  data: {"type":"contract_preview","text":"..."}
  data: {"type":"done"}
"""

from __future__ import annotations

import json
import re
from typing import AsyncIterator

from fastapi import APIRouter
from fastapi.responses import StreamingResponse
from pydantic import BaseModel, Field

from prompts.draft import SYSTEM
from schemas.sse_types import SSEType, FIELD_IDS
from services.deepseek import stream_chat

router = APIRouter()


class DraftRequest(BaseModel):
    messages: list[dict] = Field(
        ...,
        description="前端聊天历史，OpenAI 消息格式（role/content）。最后一条通常是用户最新消息。",
    )
    mode: str = "draft"


# 特殊标记正则
_RE_FIELD_UPDATE = re.compile(r"\[FIELD_UPDATE:\s*(\{.*?\})\s*\]")
_RE_COMPLETENESS = re.compile(r"\[COMPLETENESS:\s*(\d+)\s*/\s*(\d+)\s*\]")
_RE_CONTRACT_PREVIEW = re.compile(r"\[CONTRACT_PREVIEW:\s*(.*?)(?=\n|$)\]*", re.DOTALL)


def _sse(frame: dict) -> bytes:
    return f"data: {json.dumps(frame, ensure_ascii=False)}\n\n".encode("utf-8")


def _parse_and_strip(text: str) -> tuple[str, list[dict]]:
    """
    在模型输出文本里寻找结构化标记，把它们替换成空白，
    同时生成对应的 SSE 帧列表。
    """
    frames: list[dict] = []

    # FIELD_UPDATE
    def _on_field(m: re.Match) -> str:
        try:
            kv = json.loads(m.group(1))
        except json.JSONDecodeError:
            return ""
        fields = []
        for k, v in kv.items():
            if k in FIELD_IDS:
                fields.append({"id": k, "value": str(v)})
        if fields:
            frames.append({"type": SSEType.FIELD_UPDATE, "fields": fields})
        return ""

    text = _RE_FIELD_UPDATE.sub(_on_field, text)

    # COMPLETENESS
    def _on_comp(m: re.Match) -> str:
        total, count = int(m.group(1)), int(m.group(2))
        frames.append({"type": SSEType.COMPLETENESS, "total": total, "count": count})
        return ""

    text = _RE_COMPLETENESS.sub(_on_comp, text)

    # CONTRACT_PREVIEW
    def _on_preview(m: re.Match) -> str:
        preview_text = m.group(1).strip()
        # 转义过的 \n → 真实换行
        preview_text = preview_text.replace("\\n", "\n")
        frames.append({"type": SSEType.CONTRACT_PREVIEW, "text": preview_text})
        return ""

    text = _RE_CONTRACT_PREVIEW.sub(_on_preview, text)

    return text, frames


async def _event_stream(messages: list[dict]) -> AsyncIterator[bytes]:
    # 把 system prompt 拼接在最前
    full_messages = [{"role": "system", "content": SYSTEM}] + messages

    buffer = ""
    try:
        async for token in stream_chat(full_messages):
            buffer += token
            # 当 buffer 尾部出现标记起始标记 [XXX: 时，可能尚未写完，保留；其余下发
            # 为避免把半个标记拆到两个 SSE帧，只有当尾部没有未闭合标记时下发文本
            if "[" in buffer and not buffer.endswith("]"):
                # 最后一个 [ 在末尾（没闭合），保留 buffer，继续攒 token
                continue
            # 整个 buffer 都可以下发
            frames_text = _flush_text(buffer)
            for b in frames_text:
                yield b
            buffer = ""
        # 循环结束 buffer 里可能还有残留（包括标记）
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


def _chunk(s: str, size: int = 32) -> list[str]:
    """把文本切成较小块以便前端逐字显示"""
    return [s[i:i + size] for i in range(0, len(s), size)]


def _flush_text(buffer: str, emit_completeness: bool = True, emit_field: bool = True) -> list[bytes]:
    """从 buffer 里尝试解析标记，并输出所有可用帧"""
    clean, frames = _parse_and_strip(buffer)
    out: list[bytes] = []
    for f in frames:
        out.append(_sse(f))
    if clean.strip():
        for piece in _chunk(clean):
            out.append(_sse({"type": SSEType.TEXT, "content": piece}))
    return out


def _stream_wrapper(messages: list[dict]) -> AsyncIterator[bytes]:
    # 不让 StreamingResponse 抛任何错误帧拿不到
    inner = _event_stream(messages)

    async def gen():
        async for b in inner:
            yield b

    return gen()


@router.post("/draft/generate")
async def draft_generate(req: DraftRequest):
    gen = _stream_wrapper(req.messages)
    return StreamingResponse(gen, media_type="text/event-stream", headers={
        "Cache-Control": "no-cache",
        "Connection": "keep-alive",
        "X-Accel-Buffering": "no",
    })
