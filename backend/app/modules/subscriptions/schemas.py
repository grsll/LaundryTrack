from datetime import datetime
from decimal import Decimal
from typing import Optional
import uuid
from pydantic import BaseModel, ConfigDict, Field


class PlanTier(BaseModel):
    id: str
    name: str
    price: Decimal
    price_formatted: str
    max_orders_per_month: Optional[int]
    max_outlets: int
    description: str


PLAN_TIERS = {
    "free": PlanTier(
        id="free",
        name="Free Trial",
        price=Decimal("0.00"),
        price_formatted="Rp0",
        max_orders_per_month=50,
        max_outlets=1,
        description="Ideal untuk laundry mikro dan uji coba awal.",
    ),
    "starter": PlanTier(
        id="starter",
        name="Starter",
        price=Decimal("39000.00"),
        price_formatted="Rp39.000/bln",
        max_orders_per_month=300,
        max_outlets=2,
        description="Cocok untuk laundry skala kecil dengan transaksi reguler.",
    ),
    "business": PlanTier(
        id="business",
        name="Business Pro",
        price=Decimal("79000.00"),
        price_formatted="Rp79.000/bln",
        max_orders_per_month=None,
        max_outlets=10,
        description="Tanpa batas pesanan bulanan, multi-outlet, & fitur lengkap.",
    ),
}


class SubscriptionUsageResponse(BaseModel):
    model_config = ConfigDict(from_attributes=True)

    plan: str
    status: str
    plan_name: str
    price_formatted: str
    orders_used_this_month: int
    max_orders_per_month: Optional[int]
    usage_percentage: float
    max_outlets: int
    outlets_count: int
    expires_at: Optional[datetime] = None
    is_limit_reached: bool = False


class ChangePlanRequest(BaseModel):
    plan: str = Field(..., pattern="^(free|starter|business)$")
