from decimal import Decimal
from typing import List, Optional
from pydantic import BaseModel, ConfigDict


class ReportSummaryResponse(BaseModel):
    model_config = ConfigDict(from_attributes=True)

    period: str
    total_revenue: Decimal
    total_receivables: Decimal
    total_orders: int
    active_orders: int
    completed_orders: int
    cancelled_orders: int
    total_weight_kg: Decimal
    total_pieces: int


class PaymentMethodSummary(BaseModel):
    model_config = ConfigDict(from_attributes=True)

    method: str
    label: str
    transaction_count: int
    total_amount: Decimal


class TopServiceSummary(BaseModel):
    model_config = ConfigDict(from_attributes=True)

    service_name: str
    order_count: int
    total_quantity: Decimal
    total_revenue: Decimal
