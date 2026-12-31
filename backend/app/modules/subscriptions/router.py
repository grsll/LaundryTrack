from fastapi import APIRouter, Depends, status
from sqlalchemy.ext.asyncio import AsyncSession
from app.core.database import get_db
from app.core.dependencies import get_current_tenant, get_current_user, require_roles
from app.modules.subscriptions.schemas import ChangePlanRequest, SubscriptionUsageResponse
from app.modules.subscriptions.service import SubscriptionService
from app.modules.tenants.models import Tenant
from app.modules.users.models import User

router = APIRouter(prefix="/subscriptions", tags=["SaaS Subscriptions & Quota"])


@router.get(
    "/current",
    response_model=SubscriptionUsageResponse,
    status_code=status.HTTP_200_OK,
    summary="Status Langganan & Kuota Tenant",
)
async def get_current_subscription(
    tenant: Tenant = Depends(get_current_tenant),
    current_user: User = Depends(get_current_user),
    db: AsyncSession = Depends(get_db),
):
    service = SubscriptionService(db)
    return await service.get_usage(tenant.id)


@router.post(
    "/change-plan",
    response_model=SubscriptionUsageResponse,
    status_code=status.HTTP_200_OK,
    summary="Ubah Paket Langganan SaaS",
)
async def change_subscription_plan(
    payload: ChangePlanRequest,
    tenant: Tenant = Depends(get_current_tenant),
    current_user: User = Depends(require_roles("owner")),
    db: AsyncSession = Depends(get_db),
):
    service = SubscriptionService(db)
    return await service.change_plan(tenant.id, payload.plan)
