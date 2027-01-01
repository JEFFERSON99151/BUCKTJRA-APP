# BUCKTJRA Store API

FastAPI service used by the Android application for global store state and transactional checkout.

## Local run

```bash
cd backend
python -m venv .venv
. .venv/bin/activate
pip install -r requirements.txt
export ADMIN_API_KEY="$(python -c 'import secrets; print(secrets.token_urlsafe(32))')"
uvicorn main:app --reload --port 8000
```

The service uses SQLite by default. Set `DATABASE_URL` to a PostgreSQL connection string for a shared deployment. PostgreSQL URLs beginning with `postgres://` are normalized to the psycopg SQLAlchemy driver.

## Deploy

The root `render.yaml` describes the Render web service, PostgreSQL database, generated `ADMIN_API_KEY`, and health check. The Android app uses the default Render service URL `https://bucktjra-api.onrender.com`; the public GitHub JSON snapshot is its fallback for read-only store display.

## Endpoints

- `GET /health`
- `GET /api/store/sync`
- `POST /api/admin/store/update` — requires `X-Admin-Key`
- `POST /api/orders/checkout` — atomic stock decrement and receipt creation
- `GET /api/orders/{order_id}`
- `PATCH /api/admin/orders/{order_id}/status` — requires `X-Admin-Key`

Keep `ADMIN_API_KEY` private. It must never be committed to Git or embedded in a distributed APK. Configure the generated Render value in the Admin Overlord screen when publishing store changes.

The API records checkout orders and stock changes. It does not process card, PIX, or boleto payments; a certified payment gateway and webhook integration are required before accepting real online payments.
