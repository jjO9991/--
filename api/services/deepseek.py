"""
DeepSeek API 封装 — 纯 stream 调用。
不允许在日志、print、异常消息中泄露合同正文。
"""

from __future__ import annotations

import json
import os
from typing import AsyncIterator

import httpx
from dotenv import load_dotenv

load_dotenv()

DEEPSEEK_BASE_URL = "https://api.deepseek.com/v1"
DEEPSEEK_MODEL = "deepseek-chat"
TIMEOUT_SECONDS = 60

_api_key = os.getenv("DEEPSEEK_API_KEY")


def _get_client() -> httpx.AsyncClient:
    if not _api_key:
        raise RuntimeError("DEEPSEEK_API_KEY 未在 .env 中配置")
    return httpx.AsyncClient(
        base_url=DEEPSEEK_BASE_URL,
        headers={
            "Authorization": f"Bearer {_api_key}",
            "Content-Type": "application/json",
        },
        timeout=TIMEOUT_SECONDS,
    )


async def stream_chat(messages: list[dict]) -> AsyncIterator[str]:
    """
    调用 DeepSeek chat/completions stream=True，
    逐个 yield 文本 token（choices[].delta.content）。
    仅在异常时抛出 RuntimeError，内部不打印合同正文。
    """
    client = _get_client()
    try:
        async with client.stream(
            "POST",
            "/chat/completions",
            json={
                "model": DEEPSEEK_MODEL,
                "messages": messages,
                "stream": True,
            },
        ) as resp:
            if resp.status_code != 200:
                # 不把 resp.text() 直接塞进异常，可能含 key
                raise RuntimeError(f"DeepSeek API 返回状态码 {resp.status_code}")

            async for line in resp.aiter_lines():
                if not line:
                    continue
                if line.startswith("data:"):
                    payload = line[5:].strip()
                else:
                    payload = line.strip()
                if payload == "[DONE]":
                    return
                try:
                    obj = json.loads(payload)
                except json.JSONDecodeError:
                    continue

                try:
                    delta = obj["choices"][0]["delta"]
                    piece = delta.get("content")
                    if piece:
                        yield piece
                except (KeyError, IndexError, TypeError):
                    # 可能是 DeepSeek 的错误帧 — 不暴露原文
                    if "error" in obj:
                        raise RuntimeError("DeepSeek 返回错误帧")
                    continue
    except httpx.TimeoutException:
        raise RuntimeError("DeepSeek 请求超时")
    except httpx.HTTPError as e:
        raise RuntimeError(f"DeepSeek 网络错误: {type(e).__name__}")
    finally:
        await client.aclose()
