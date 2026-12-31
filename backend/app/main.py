import logging
from contextlib import asynccontextmanager
from fastapi import FastAPI, Request, status
from fastapi.middleware.cors import CORSMiddleware
from fastapi.responses import JSONResponse
from starlette.middleware.base import BaseHTTPMiddleware
from app.core.config import settings
from app.core.database import engine, check_db_health
from app.core.exceptions import AppException
from app.modules.health.router import router as health_router
from app.modules.auth.router import router as auth_router
from app.modules.customers.router import router as customers_router
from app.modules.services.router import router as services_router
from app.modules.orders.router import router as orders_router
from app.modules.payments.router import router as payments_router
from app.modules.tracking.router import router as tracking_router
from app.modules.receipts.router import router as receipts_router
from app.modules.portal.router import router as portal_router
from app.modules.reports.router import router as reports_router
from app.modules.subscriptions.router import router as subscriptions_router

# Configure logging
logging.basicConfig(
    level=logging.DEBUG if settings.DEBUG else logging.INFO,
    format="%(asctime)s - %(name)s - %(levelname)s - %(message)s",
)
logger = logging.getLogger(__name__)


@asynccontextmanager
async def lifespan(app: FastAPI):
    """Lifecycle events for FastAPI startup and shutdown."""
    logger.info("Initializing LaundryTrack Backend API...")
    is_db_ready = await check_db_health()
    if is_db_ready:
        logger.info("Successfully connected to VPS PostgreSQL (laundrytrack_db).")
    else:
        logger.warning("Could not establish initial connection to VPS PostgreSQL.")
    yield
    logger.info("Shutting down LaundryTrack Backend API...")
    await engine.dispose()
    logger.info("Database connection pool closed.")


# Security Headers Middleware
class SecurityHeadersMiddleware(BaseHTTPMiddleware):
    async def dispatch(self, request: Request, call_next):
        response = await call_next(request)
        response.headers["X-Content-Type-Options"] = "nosniff"
        response.headers["X-Frame-Options"] = "DENY"
        response.headers["Referrer-Policy"] = "strict-origin-when-cross-origin"
        return response


# Prefix Normalization Middleware (Resilience against reverse proxy subpath variations)
class PrefixNormalizationMiddleware(BaseHTTPMiddleware):
    async def dispatch(self, request: Request, call_next):
        path = request.scope.get("path", "")
        if path == "/laundry":
            request.scope["path"] = "/"
            if "raw_path" in request.scope:
                request.scope["raw_path"] = b"/"
        elif path.startswith("/laundry/"):
            while path.startswith("/laundry/"):
                path = path[len("/laundry"):]
            request.scope["path"] = path
            if "raw_path" in request.scope:
                request.scope["raw_path"] = path.encode("latin-1")
        return await call_next(request)


# Determine API documentation availability
is_production = settings.ENVIRONMENT == "production"

app = FastAPI(
    title=settings.APP_NAME,
    description="LaundryTrack — Smart Multi-Tenant Laundry Management System API",
    version=settings.APP_VERSION,
    docs_url=None if is_production else "/docs",
    redoc_url=None if is_production else "/redoc",
    openapi_url=None if is_production else f"{settings.API_V1_PREFIX}/openapi.json",
    lifespan=lifespan,
)

# Attach Middlewares
app.add_middleware(SecurityHeadersMiddleware)
app.add_middleware(PrefixNormalizationMiddleware)
app.add_middleware(
    CORSMiddleware,
    allow_origins=settings.CORS_ORIGINS,
    allow_origin_regex=r"^https?://(localhost|127\.0\.0\.1)(:[0-9]+)?$" if (not is_production or settings.DEBUG) else None,
    allow_credentials=True,
    allow_methods=["GET", "POST", "PUT", "PATCH", "DELETE", "OPTIONS"],
    allow_headers=["*"],
)


# Standard Application Exception Handlers
@app.exception_handler(AppException)
async def app_exception_handler(request: Request, exc: AppException):
    return JSONResponse(status_code=exc.status_code, content=exc.detail)


@app.exception_handler(Exception)
async def unhandled_exception_handler(request: Request, exc: Exception):
    logger.exception(f"Unhandled exception during request {request.url.path}: {exc}")
    return JSONResponse(
        status_code=status.HTTP_500_INTERNAL_SERVER_ERROR,
        content={
            "success": False,
            "error": {
                "code": "INTERNAL_SERVER_ERROR",
                "message": "Terjadi kesalahan internal pada server. Silakan hubungi admin.",
                "details": [],
            },
        },
    )


# Mount Routers
app.include_router(health_router, prefix=settings.API_V1_PREFIX)
app.include_router(auth_router, prefix=settings.API_V1_PREFIX)
app.include_router(customers_router, prefix=settings.API_V1_PREFIX)
app.include_router(services_router, prefix=settings.API_V1_PREFIX)
app.include_router(orders_router, prefix=settings.API_V1_PREFIX)
app.include_router(payments_router, prefix=settings.API_V1_PREFIX)
app.include_router(tracking_router, prefix=settings.API_V1_PREFIX)
app.include_router(receipts_router, prefix=settings.API_V1_PREFIX)
app.include_router(portal_router, prefix=settings.API_V1_PREFIX)
app.include_router(reports_router, prefix=settings.API_V1_PREFIX)
app.include_router(subscriptions_router, prefix=settings.API_V1_PREFIX)


@app.get("/", tags=["Root"])
async def root():
    return {
        "app": settings.APP_NAME,
        "version": settings.APP_VERSION,
        "status": "online",
        "docs": None if is_production else "/docs",
        "health": f"{settings.API_V1_PREFIX}/health",
    }
