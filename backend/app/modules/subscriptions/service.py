from datetime import datetime, timezone
import uuid
import sqlalchemy as sa
from sqlalchemy.ext.asyncio import AsyncSession
from fastapi import HTTPException, status
from app.modules.orders.models import Order
from app.modules.outlets.models import Outlet
from app.modules.subscriptions.models import Subscription
from app.modules.subscriptions.schemas import PLAN_TIERS, SubscriptionUsageResponse


class SubscriptionService:
    def __init__(self, db: AsyncSession):
        self.db = db

    async def get_usage(self, tenant_id: uuid.UUID) -> SubscriptionUsageResponse:
        # 1. Fetch Subscription
        stmt_sub = sa.select(Subscription).where(Subscription.tenant_id == tenant_id)
        sub = (await self.db.execute(stmt_sub)).scalar_one_or_none()

        plan_key = sub.plan.lower() if sub else "free"
        plan_info = PLAN_TIERS.get(plan_key, PLAN_TIERS["free"])

        # 2. Count orders in current month (UTC)
        now = datetime.now(timezone.utc)
        start_of_month = datetime(now.year, now.month, 1, tzinfo=timezone.utc)

        stmt_orders = (
            sa.select(sa.func.count(Order.id))
            .where(
                Order.tenant_id == tenant_id,
                Order.created_at >= start_of_month,
            )
        )
        orders_count = (await self.db.execute(stmt_orders)).scalar() or 0

        # 3. Count outlets
        stmt_outlets = (
            sa.select(sa.func.count(Outlet.id))
            .where(Outlet.tenant_id == tenant_id)
        )
        outlets_count = (await self.db.execute(stmt_outlets)).scalar() or 0

        # 4. Calculate usage percentage & limit reached
        if plan_info.max_orders_per_month:
            usage_pct = min(100.0, (orders_count / plan_info.max_orders_per_month) * 100.0)
            is_limit_reached = orders_count >= plan_info.max_orders_per_month
        else:
            usage_pct = 0.0
            is_limit_reached = False

        return SubscriptionUsageResponse(
            plan=plan_key,
            status=sub.status if sub else "active",
            plan_name=plan_info.name,
            price_formatted=plan_info.price_formatted,
            orders_used_this_month=orders_count,
            max_orders_per_month=plan_info.max_orders_per_month,
            usage_percentage=round(usage_pct, 1),
            max_outlets=plan_info.max_outlets,
            outlets_count=outlets_count,
            expires_at=sub.expires_at if sub else None,
            is_limit_reached=is_limit_reached,
        )

    async def change_plan(self, tenant_id: uuid.UUID, new_plan: str) -> SubscriptionUsageResponse:
        if new_plan not in PLAN_TIERS:
            raise HTTPException(
                status_code=status.HTTP_400_BAD_REQUEST,
                detail={"error": {"code": "INVALID_PLAN", "message": f"Paket '{new_plan}' tidak valid."}},
            )

        stmt_sub = sa.select(Subscription).where(Subscription.tenant_id == tenant_id)
        sub = (await self.db.execute(stmt_sub)).scalar_one_or_none()

        if not sub:
            sub = Subscription(tenant_id=tenant_id, plan=new_plan, status="active")
            self.db.add(sub)
        else:
            sub.plan = new_plan
            sub.status = "active"

        await self.db.commit()
        return await self.get_usage(tenant_id)
