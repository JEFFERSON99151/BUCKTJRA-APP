from __future__ import annotations

import json
import os
import secrets
import uuid
from datetime import datetime, timezone
from pathlib import Path
from typing import Any

from fastapi import Depends, FastAPI, Header, HTTPException
from pydantic import BaseModel, Field
from sqlalchemy import JSON, DateTime, Float, Integer, String, create_engine, select
from sqlalchemy.orm import DeclarativeBase, Mapped, Session, mapped_column, sessionmaker

APP_DIR = Path(__file__).resolve().parent
DEFAULT_STATE = APP_DIR.parent / "store_config" / "live_store_state.json"
DATABASE_URL = os.getenv("DATABASE_URL", f"sqlite:///{APP_DIR / 'bucktjra.db'}")
if DATABASE_URL.startswith("postgres://"):
    DATABASE_URL = DATABASE_URL.replace("postgres://", "postgresql+psycopg://", 1)
elif DATABASE_URL.startswith("postgresql://") and "+psycopg" not in DATABASE_URL:
    DATABASE_URL = DATABASE_URL.replace("postgresql://", "postgresql+psycopg://", 1)
connect_args = {"check_same_thread": False} if DATABASE_URL.startswith("sqlite") else {}
engine = create_engine(DATABASE_URL, connect_args=connect_args, pool_pre_ping=True)
SessionLocal = sessionmaker(bind=engine, expire_on_commit=False)

class Base(DeclarativeBase):
    pass

class StoreState(Base):
    __tablename__ = "store_state"
    id: Mapped[int] = mapped_column(Integer, primary_key=True, default=1)
    payload: Mapped[dict[str, Any]] = mapped_column(JSON, nullable=False)
    updated_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), default=lambda: datetime.now(timezone.utc))

class Order(Base):
    __tablename__ = "orders"
    id: Mapped[str] = mapped_column(String(40), primary_key=True)
    tracking_code: Mapped[str] = mapped_column(String(40), unique=True, index=True)
    payload: Mapped[dict[str, Any]] = mapped_column(JSON, nullable=False)
    status: Mapped[str] = mapped_column(String(80), default="Pedido recebido")
    created_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), default=lambda: datetime.now(timezone.utc))

class CheckoutItem(BaseModel):
    product_id: str = Field(min_length=1, max_length=80)
    quantity: int = Field(gt=0, le=99)
    variant: str = ""

class CheckoutRequest(BaseModel):
    customer_name: str = Field(min_length=2, max_length=120)
    address: str = Field(min_length=5, max_length=500)
    payment_method: str = Field(min_length=2, max_length=40)
    items: list[CheckoutItem] = Field(min_length=1, max_length=50)
    coupon: str | None = None
    client_order_id: str | None = Field(default=None, min_length=8, max_length=40)
    shipping: float = Field(default=0, ge=0, le=10000)
    delivery_note: str = ""

class OrderStatusUpdate(BaseModel):
    status: str = Field(min_length=3, max_length=80)

class AdminUpdate(BaseModel):
    products: dict[str, dict[str, float | int]] = Field(default_factory=dict)
    coupons: dict[str, int] | None = None
    accent_hex: str | None = None
    announcement: str | None = None
    banner_title: str | None = None
    banner_subtitle: str | None = None
    maintenance_mode: bool | None = None
    free_shipping: bool | None = None

def get_db():
    db = SessionLocal()
    try:
        yield db
    finally:
        db.close()

def load_initial_state() -> dict[str, Any]:
    if DEFAULT_STATE.exists():
        try:
            return json.loads(DEFAULT_STATE.read_text(encoding="utf-8"))
        except (OSError, json.JSONDecodeError):
            pass
    return {"schema_version": 1, "products": [], "coupons": {}, "catalog_overrides": {},
            "accent_hex": "#8B5CF6", "maintenance_mode": False, "flash_free_shipping": False}

def current_state(db: Session) -> dict[str, Any]:
    row = db.get(StoreState, 1)
    if row is None:
        row = StoreState(id=1, payload=load_initial_state())
        db.add(row)
        db.commit()
        db.refresh(row)
    return dict(row.payload)

def require_admin(x_admin_key: str | None = Header(default=None)) -> None:
    expected = os.getenv("ADMIN_API_KEY", "")
    if len(expected) < 32:
        raise HTTPException(status_code=503, detail="Admin API is not configured securely")
    if not x_admin_key or not secrets.compare_digest(x_admin_key, expected):
        raise HTTPException(status_code=401, detail="Invalid admin key")

app = FastAPI(title="BUCKTJRA Store API", version="4.1.0")

@app.on_event("startup")
def startup() -> None:
    Base.metadata.create_all(engine)
    with SessionLocal() as db:
        current_state(db)

@app.get("/health")
def health() -> dict[str, str]:
    return {"status": "ok", "service": "bucktjra-api"}

@app.get("/api/store/sync")
def store_sync(db: Session = Depends(get_db)) -> dict[str, Any]:
    state = current_state(db)
    state["server_time"] = datetime.now(timezone.utc).isoformat()
    return state

@app.post("/api/admin/store/update", dependencies=[Depends(require_admin)])
def update_store(update: AdminUpdate, db: Session = Depends(get_db)) -> dict[str, Any]:
    row = db.get(StoreState, 1)
    state = current_state(db)
    overrides = dict(state.get("catalog_overrides", {}))
    products = {str(p.get("id")): p for p in state.get("products", []) if isinstance(p, dict) and p.get("id")}
    for product_id, values in update.products.items():
        if product_id not in products and product_id not in overrides:
            raise HTTPException(status_code=404, detail=f"Unknown product: {product_id}")
        if "price" in values and float(values["price"]) <= 0:
            raise HTTPException(status_code=422, detail="Price must be positive")
        if "stock" in values and int(values["stock"]) < 0:
            raise HTTPException(status_code=422, detail="Stock cannot be negative")
        overrides[product_id] = {**overrides.get(product_id, {}), **values}
    state["catalog_overrides"] = overrides
    if update.coupons is not None:
        if any(not (1 <= abs(int(value)) <= 90) for value in update.coupons.values()):
            raise HTTPException(status_code=422, detail="Coupon values must be between 1 and 90")
        state["coupons"] = update.coupons
    for field, value in (("accent_hex", update.accent_hex), ("secret_announcement", update.announcement),
                         ("promo_banner_title", update.banner_title), ("promo_banner_subtitle", update.banner_subtitle),
                         ("maintenance_mode", update.maintenance_mode), ("flash_free_shipping", update.free_shipping)):
        if value is not None:
            if field == "accent_hex" and (len(value) != 7 or not value.startswith("#")):
                raise HTTPException(status_code=422, detail="Invalid accent color")
            state[field] = value
    state["updated_at"] = datetime.now(timezone.utc).isoformat()
    row.payload = state
    row.updated_at = datetime.now(timezone.utc)
    db.commit()
    return {"ok": True, "state": state}

@app.post("/api/orders/checkout")
def checkout(request: CheckoutRequest, db: Session = Depends(get_db)) -> dict[str, Any]:
    try:
        if DATABASE_URL.startswith('sqlite'):
            db.connection().exec_driver_sql('BEGIN IMMEDIATE')
        locked_row = db.scalar(select(StoreState).where(StoreState.id == 1).with_for_update())
        state = dict(locked_row.payload) if locked_row is not None else current_state(db)
        if request.client_order_id:
            existing_order = db.get(Order, request.client_order_id)
            if existing_order is not None:
                db.rollback()
                return {"ok": True, "order": existing_order.payload, "store": current_state(db), "replayed": True}
        if state.get("maintenance_mode"):
            raise HTTPException(status_code=503, detail="Store is under maintenance")
        products = {str(item.get("id")): item for item in state.get("products", []) if isinstance(item, dict)}
        overrides = state.get("catalog_overrides", {})
        subtotal = 0.0
        normalized = []
        for item in request.items:
            product = products.get(item.product_id)
            if product is None:
                raise HTTPException(status_code=404, detail=f"Product not found: {item.product_id}")
            override = overrides.get(item.product_id, {})
            price = float(override.get("price", product.get("price", 0)))
            stock = int(override.get("stock", product.get("stock", 0)))
            if stock < item.quantity:
                raise HTTPException(status_code=409, detail=f"Insufficient stock: {item.product_id}")
            subtotal += price * item.quantity
            normalized.append({"product_id": item.product_id, "name": product.get("name", item.product_id),
                               "unit_price": price, "quantity": item.quantity, "variant": item.variant})
        discount = 0.0
        if request.coupon:
            coupon_value = state.get("coupons", {}).get(request.coupon.upper())
            if coupon_value is None:
                raise HTTPException(status_code=422, detail="Invalid coupon")
            discount = subtotal * int(coupon_value) / 100 if int(coupon_value) > 0 else (min(subtotal, float(-int(coupon_value))) if subtotal >= 200 else 0.0)
        server_shipping = 0.0 if state.get("flash_free_shipping") or subtotal >= 199 else 19.90
        total = max(0.0, subtotal - discount + server_shipping)
        for item in normalized:
            product_id = item["product_id"]
            product = products[product_id]
            override = overrides.setdefault(product_id, {})
            stock = int(override.get("stock", product.get("stock", 0))) - int(item["quantity"])
            override["stock"] = stock
        state["catalog_overrides"] = overrides
        state["updated_at"] = datetime.now(timezone.utc).isoformat()
        row = db.get(StoreState, 1)
        row.payload = state
        row.updated_at = datetime.now(timezone.utc)
        order_id = request.client_order_id or ("BJR-" + uuid.uuid4().hex[:12].upper())
        tracking = "BJT-" + secrets.token_hex(5).upper()
        receipt = {"order_id": order_id, "tracking_code": tracking, "created_at": datetime.now(timezone.utc).isoformat(),
                   "customer_name": request.customer_name, "address": request.address, "items": normalized,
                   "subtotal": round(subtotal, 2), "discount": round(discount, 2),
                   "shipping": round(server_shipping, 2), "total": round(total, 2),
                   "payment_method": request.payment_method, "status": "Pedido recebido", "delivery_note": request.delivery_note}
        db.add(Order(id=order_id, tracking_code=tracking, payload=receipt, status="Pedido recebido"))
        db.commit()
        return {"ok": True, "order": receipt, "store": state}
    except HTTPException:
        db.rollback()
        raise
    except Exception:
        db.rollback()
        raise HTTPException(status_code=500, detail="Checkout transaction failed")

@app.get("/api/orders/{order_id}")
def get_order(order_id: str, db: Session = Depends(get_db)) -> dict[str, Any]:
    order = db.get(Order, order_id)
    if order is None:
        order = db.scalar(select(Order).where(Order.tracking_code == order_id))
    if order is None:
        raise HTTPException(status_code=404, detail="Order not found")
    return {"order": order.payload, "status": order.status, "tracking_code": order.tracking_code}


@app.patch("/api/admin/orders/{order_id}/status", dependencies=[Depends(require_admin)])
def update_order_status(order_id: str, update: OrderStatusUpdate, db: Session = Depends(get_db)) -> dict[str, Any]:
    allowed = {"Pedido recebido", "Pagamento confirmado", "Em preparação", "Enviado", "Em trânsito", "Saiu para entrega", "Entregue", "Cancelado"}
    if update.status not in allowed:
        raise HTTPException(status_code=422, detail="Unsupported delivery status")
    order = db.get(Order, order_id)
    if order is None:
        order = db.scalar(select(Order).where(Order.tracking_code == order_id))
    if order is None:
        raise HTTPException(status_code=404, detail="Order not found")
    order.status = update.status
    order.payload = {**order.payload, "status": update.status, "updated_at": datetime.now(timezone.utc).isoformat()}
    db.commit()
    return {"ok": True, "order": order.payload}
