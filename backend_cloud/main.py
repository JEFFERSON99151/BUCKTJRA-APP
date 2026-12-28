from __future__ import annotations

import os
from typing import Any

from fastapi import FastAPI, HTTPException
from pydantic import BaseModel, Field

app = FastAPI(
    title="BUCKTJRA Commerce API",
    version="0.1.0",
    description="API inicial da plataforma BUCKTJRA.",
)

class Product(BaseModel):
    id: str
    name: str
    description: str = ""
    price: float = Field(ge=0)
    currency: str = "BRL"
    image_url: str | None = None

class ChatRequest(BaseModel):
    message: str = Field(min_length=1, max_length=8000)

@app.get("/health")
async def health() -> dict[str, str]:
    return {"status": "ok", "service": "bucktjra-api"}

@app.get("/v1/config")
async def config() -> dict[str, Any]:
    return {
        "service": "BUCKTJRA",
        "supabase_configured": bool(os.getenv("SUPABASE_URL") and os.getenv("SUPABASE_ANON_KEY")),
        "ai_configured": bool(os.getenv("LITELLM_BASE_URL") and os.getenv("LITELLM_API_KEY")),
    }

@app.get("/v1/products", response_model=list[Product])
async def products() -> list[Product]:
    # Sem banco conectado, retorna catálogo vazio em vez de inventar produtos.
    return []

@app.post("/v1/copilot")
async def copilot(request: ChatRequest) -> dict[str, str]:
    if not os.getenv("LITELLM_BASE_URL") or not os.getenv("LITELLM_API_KEY"):
        raise HTTPException(status_code=503, detail="Assistente de IA ainda não configurado no servidor.")
    raise HTTPException(status_code=501, detail="O adaptador LiteLLM será habilitado na próxima etapa.")
