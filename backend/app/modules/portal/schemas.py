from datetime import datetime
from decimal import Decimal
from typing import List, Optional
import uuid
from pydantic import BaseModel, ConfigDict, EmailStr, Field


class CustomerRegisterRequest(BaseModel):
    full_name: str = Field(..., min_length=2, max_length=150)
    phone: str = Field(..., min_length=8, max_length=50)
    email: Optional[EmailStr] = None
    password: str = Field(..., min_length=8, max_length=100)


class CustomerLoginRequest(BaseModel):
    phone_or_email: str = Field(..., min_length=3, max_length=255)
    password: str = Field(..., min_length=6, max_length=100)


class CustomerUserResponse(BaseModel):
    model_config = ConfigDict(from_attributes=True)

    id: uuid.UUID
    full_name: str
    phone: str
    email: Optional[str] = None
    user_type: str = "customer"


class CustomerAuthResponseData(BaseModel):
    user: CustomerUserResponse
    access_token: str
    token_type: str = "bearer"
    expires_in: int


class CustomerAuthResponse(BaseModel):
    success: bool = True
    data: CustomerAuthResponseData


class CustomerOrderItemResponse(BaseModel):
    model_config = ConfigDict(from_attributes=True)

    id: uuid.UUID
    service_name: str
    unit: str
    unit_price: Decimal
    quantity: Decimal
    subtotal: Decimal
    notes: Optional[str] = None


class CustomerOrderTimelineResponse(BaseModel):
    model_config = ConfigDict(from_attributes=True)

    id: uuid.UUID
    previous_status: Optional[str] = None
    new_status: str
    notes: Optional[str] = None
    created_at: datetime


class CustomerOrderSummary(BaseModel):
    model_config = ConfigDict(from_attributes=True)

    id: uuid.UUID
    order_number: str
    status: str
    payment_status: str
    total_amount: Decimal
    paid_amount: Decimal
    remaining_amount: Decimal
    total_weight: Decimal = Decimal("0.00")
    total_pieces: int = 0
    estimated_completion_at: Optional[datetime] = None
    created_at: datetime
    tracking_token: str
    business_name: str
    outlet_name: str
    item_count: int


class CustomerOrderDetailResponse(CustomerOrderSummary):
    items: List[CustomerOrderItemResponse]
    timeline: List[CustomerOrderTimelineResponse]
