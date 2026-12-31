from typing import List, Optional
from fastapi import APIRouter, Depends, Query, Response, status
from sqlalchemy.ext.asyncio import AsyncSession
from app.core.database import get_db
from app.core.dependencies import get_current_tenant, require_roles
from app.modules.reports.schemas import (
    PaymentMethodSummary,
    ReportSummaryResponse,
    TopServiceSummary,
)
from app.modules.reports.service import ReportService
from app.modules.tenants.models import Tenant
from app.modules.users.models import User

router = APIRouter(prefix="/reports", tags=["Business Analytics & Financial Reports"])


@router.get(
    "/summary",
    response_model=ReportSummaryResponse,
    status_code=status.HTTP_200_OK,
    summary="Ringkasan Omzet & Metrik Operasional",
)
async def get_report_summary(
    period: str = Query("month", pattern="^(today|week|month|all)$"),
    tenant: Tenant = Depends(get_current_tenant),
    current_user: User = Depends(require_roles("owner", "admin")),
    db: AsyncSession = Depends(get_db),
):
    service = ReportService(db)
    return await service.get_summary(tenant.id, period)


@router.get(
    "/payment-methods",
    response_model=List[PaymentMethodSummary],
    status_code=status.HTTP_200_OK,
    summary="Rincian Kas Berdasarkan Metode Pembayaran",
)
async def get_payment_methods(
    period: str = Query("month", pattern="^(today|week|month|all)$"),
    tenant: Tenant = Depends(get_current_tenant),
    current_user: User = Depends(require_roles("owner", "admin")),
    db: AsyncSession = Depends(get_db),
):
    service = ReportService(db)
    return await service.get_payment_methods(tenant.id, period)


@router.get(
    "/top-services",
    response_model=List[TopServiceSummary],
    status_code=status.HTTP_200_OK,
    summary="Daftar Layanan Terpopuler & Kontribusi Omzet",
)
async def get_top_services(
    limit: int = Query(5, ge=1, le=20),
    tenant: Tenant = Depends(get_current_tenant),
    current_user: User = Depends(require_roles("owner", "admin")),
    db: AsyncSession = Depends(get_db),
):
    service = ReportService(db)
    return await service.get_top_services(tenant.id, limit)


@router.get(
    "/export",
    status_code=status.HTTP_200_OK,
    summary="Ekspor Laporan Transaksi CSV",
)
async def export_csv_report(
    period: str = Query("month", pattern="^(today|week|month|all)$"),
    tenant: Tenant = Depends(get_current_tenant),
    current_user: User = Depends(require_roles("owner", "admin")),
    db: AsyncSession = Depends(get_db),
):
    service = ReportService(db)
    csv_content = await service.export_csv(tenant.id, period)
    filename = f"laporan_laundry_{period}_{tenant.slug}.csv"
    return Response(
        content=csv_content,
        media_type="text/csv",
        headers={"Content-Disposition": f"attachment; filename={filename}"},
    )
