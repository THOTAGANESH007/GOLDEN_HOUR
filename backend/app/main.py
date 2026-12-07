"""
Golden Hour — FastAPI Application Entry Point
"""
import sentry_sdk
from fastapi import FastAPI
from fastapi.middleware.cors import CORSMiddleware
from fastapi.openapi.docs import get_swagger_ui_html
from fastapi.openapi.utils import get_openapi
from slowapi import _rate_limit_exceeded_handler
from slowapi.errors import RateLimitExceeded

from app.config import get_settings
from app.core.observability import AdminObservabilityMiddleware, configure_structured_logging
from app.middleware.rate_limiter import limiter
from app.middleware.tenant_middleware import TenantMiddleware

configure_structured_logging()

# ── Routers ────────────────────────────────────────────────────────────────────
from app.api.v1.auth import router as auth_router
from app.api.v1.profile import router as profile_router
from app.api.v1.qr import router as qr_router
from app.api.v1.notifications import router as notifications_router
from app.api.v1.documents import router as documents_router
from app.api.v1.scan_events import router as scan_events_router
from app.api.v1.contacts import router as contacts_router
from app.api.v1.location import router as location_router, handle_location_websocket
from app.api.v1.wearable import router as wearable_router
from app.api.v1.ai import router as ai_router
from app.api.v1.forum import router as forum_router, handle_forum_websocket
from app.api.v1.admin.analytics import router as admin_analytics_router
from app.api.v1.admin.audit import router as admin_audit_router
from app.api.v1.admin.auth import router as admin_auth_router
from app.api.v1.admin.documents import router as admin_documents_router
from app.api.v1.admin.notifications import router as admin_notifications_router
from app.api.v1.admin.qr import router as admin_qr_router
from app.api.v1.admin.settings import router as admin_settings_router
from app.api.v1.admin.users import router as admin_users_router
from app.api.v1.admin.forum import router as admin_forum_router
from app.api.v1.admin.tenants import router as admin_tenants_router
from app.api.v1.admin.reports import router as admin_reports_router
from app.api.v1.sos import router as sos_router
from app.api.v1.reminders import router as reminders_router
from app.api.v1.family import router as family_router
from app.api.v1.nearby import router as nearby_router
from app.api.v1.timeline import router as timeline_router

settings = get_settings()

# ── Sentry ─────────────────────────────────────────────────────────────────────
if settings.sentry_dsn:
    sentry_sdk.init(
        dsn=settings.sentry_dsn,
        traces_sample_rate=0.2,
        environment=settings.app_env,
    )

# ── App factory ────────────────────────────────────────────────────────────────
app = FastAPI(
    title="Golden Hour API",
    description=(
        "Universal Medical Emergency QR Code System — "
        "scan a QR → get critical medical info instantly → notify family."
    ),
    version="1.0.0",
    docs_url="/docs" if not settings.is_production else None,
    redoc_url="/redoc" if not settings.is_production else None,
)

# ── Rate limiter ───────────────────────────────────────────────────────────────
app.state.limiter = limiter
app.add_exception_handler(RateLimitExceeded, _rate_limit_exceeded_handler)

# ── CORS ───────────────────────────────────────────────────────────────────────
ALLOWED_ORIGINS = [
    "https://goldenhr.pages.dev",
    "https://goldenhr.ganeshthota656.workers.dev",
    "http://localhost:3000",
    "http://localhost:5173",
]

app.add_middleware(
    CORSMiddleware,
    allow_origins=ALLOWED_ORIGINS,
    allow_origin_regex=r"^https://.*\.(pages|workers)\.dev$",
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)
app.add_middleware(TenantMiddleware)
app.add_middleware(AdminObservabilityMiddleware)

# ── Routes ─────────────────────────────────────────────────────────────────────
API_PREFIX = "/api/v1"

app.include_router(auth_router, prefix=API_PREFIX)
app.include_router(profile_router, prefix=API_PREFIX)
app.include_router(qr_router, prefix=API_PREFIX)
app.include_router(notifications_router, prefix=API_PREFIX)
app.include_router(documents_router, prefix=API_PREFIX)
app.include_router(scan_events_router, prefix=API_PREFIX)
app.include_router(contacts_router, prefix=API_PREFIX)
app.include_router(location_router, prefix=API_PREFIX)
app.include_router(wearable_router, prefix=API_PREFIX)
app.include_router(ai_router, prefix=API_PREFIX)
app.include_router(forum_router, prefix=API_PREFIX)
app.include_router(admin_analytics_router, prefix=API_PREFIX)
app.include_router(admin_audit_router, prefix=API_PREFIX)
app.include_router(admin_auth_router, prefix=API_PREFIX)
app.include_router(admin_documents_router, prefix=API_PREFIX)
app.include_router(admin_notifications_router, prefix=API_PREFIX)
app.include_router(admin_qr_router, prefix=API_PREFIX)
app.include_router(admin_settings_router, prefix=API_PREFIX)
app.include_router(admin_users_router, prefix=API_PREFIX)
app.include_router(admin_forum_router, prefix=API_PREFIX)
app.include_router(admin_tenants_router, prefix=API_PREFIX)
app.include_router(admin_reports_router, prefix=API_PREFIX)
app.include_router(sos_router, prefix=API_PREFIX)
app.include_router(reminders_router, prefix=API_PREFIX)
app.include_router(family_router, prefix=API_PREFIX)
app.include_router(nearby_router, prefix=API_PREFIX)
app.include_router(timeline_router, prefix=API_PREFIX)

# ── WebSockets ─────────────────────────────────────────────────────────────────
app.websocket("/ws/location")(handle_location_websocket)
app.websocket("/ws/forum")(handle_forum_websocket)


# ── Health check ───────────────────────────────────────────────────────────────
@app.get("/health", tags=["Health"])
async def health_check():
    return {
        "status": "healthy",
        "service": "Golden Hour API",
        "version": "1.0.0",
        "env": settings.app_env,
    }


@app.get("/admin/openapi.json", include_in_schema=False)
async def admin_openapi_schema():
    """OpenAPI schema scoped to Admin Panel endpoints."""
    full_schema = get_openapi(
        title="Golden Hour Admin Panel API",
        version="1.0.0",
        description="Administrative RBAC, Audit Log, Analytics, Settings, and Notification endpoints.",
        routes=app.routes,
    )
    admin_paths = {
        path: spec
        for path, spec in full_schema.get("paths", {}).items()
        if "/admin/" in path or path.endswith("/admin")
    }
    full_schema["paths"] = admin_paths
    return full_schema


@app.get("/admin/docs", include_in_schema=False)
async def admin_swagger_docs():
    """Render Swagger UI dedicated to Admin Panel endpoints."""
    return get_swagger_ui_html(
        openapi_url="/admin/openapi.json",
        title="Golden Hour Admin API — Swagger Docs",
    )


# ── Privacy Policy ────────────────────────────────────────────────────────────
from fastapi.responses import HTMLResponse

@app.get("/privacy", tags=["Legal"], response_class=HTMLResponse)
async def privacy_policy():
    html_content = """
    <!DOCTYPE html>
    <html lang="en">
    <head>
        <meta charset="UTF-8">
        <meta name="viewport" content="width=device-width, initial-scale=1.0">
        <title>Privacy Policy - Golden Hour</title>
        <style>
            body { font-family: -apple-system, BlinkMacSystemFont, "Segoe UI", Roboto, Helvetica, Arial, sans-serif; line-height: 1.6; max-width: 800px; margin: 40px auto; padding: 0 20px; color: #333; }
            h1 { color: #d32f2f; }
            h2 { color: #1976d2; margin-top: 24px; }
            p { margin-bottom: 16px; }
        </style>
    </head>
    <body>
        <h1>Privacy Policy for Golden Hour</h1>
        <p><strong>Effective Date:</strong> October 2026</p>
        <p>Golden Hour is committed to protecting your privacy and medical information. This Privacy Policy describes how we handle information in our universal medical emergency QR code application.</p>
        <h2>1. Information We Collect</h2>
        <p>We collect essential emergency contact details and medical info you choose to disclose (such as blood group, allergies, emergency contacts) to display to first responders during an emergency.</p>
        <h2>2. How We Use Information</h2>
        <p>Information is used solely to provide life-saving alerts and critical details during emergency QR code scans.</p>
        <h2>3. Data Deletion</h2>
        <p>Users may request complete deletion of their account and emergency profile at any time through the app or by contacting support at support@goldenhr.in.</p>
        <h2>4. Contact Us</h2>
        <p>If you have any questions, contact us at support@goldenhr.in.</p>
    </body>
    </html>
    """
    return HTMLResponse(content=html_content, status_code=200)

