"""
契合 (QieHe) 后端 — FastAPI 入口。
挂载合同生成 / 审查两个 SSE 流式路由。
"""

from __future__ import annotations

from fastapi import FastAPI
from fastapi.middleware.cors import CORSMiddleware

from routes.draft import router as draft_router
from routes.review import router as review_router

app = FastAPI(title="契合 QieHe API", version="0.1.0")

# 本地 iOS 模拟器调试用，实际部署可按需收紧
app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],
    allow_credentials=False,
    allow_methods=["*"],
    allow_headers=["*"],
)


@app.get("/health")
async def health():
    return {"status": "ok"}


app.include_router(draft_router)
app.include_router(review_router)


if __name__ == "__main__":
    import uvicorn

    uvicorn.run("main:app", host="0.0.0.0", port=8000, reload=True)
