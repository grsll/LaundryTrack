from datetime import timedelta
from decimal import Decimal
from typing import List, Optional
import uuid
import sqlalchemy as sa
from sqlalchemy.ext.asyncio import AsyncSession
from sqlalchemy.orm import selectinload
from fastapi import HTTPException, status
from app.core.config import settings
from app.core.security import create_access_token, hash_password, verify_password
from app.modules.customers.models import Customer
from app.modules.orders.models import Order
from app.modules.outlets.models import Outlet
from app.modules.portal.schemas import (
    CustomerAuthResponseData,
    CustomerLoginRequest,
    CustomerOrderDetailResponse,
    CustomerOrderItemResponse,
    CustomerOrderSummary,
    CustomerOrderTimelineResponse,
    CustomerRegisterRequest,
    CustomerUserResponse,
)
from app.modules.tenants.models import Tenant
from app.modules.users.models import User, UserType


class CustomerPortalService:
    def __init__(self, db: AsyncSession):
        self.db = db

    async def register_customer(self, payload: CustomerRegisterRequest) -> CustomerAuthResponseData:
        phone_clean = payload.phone.strip()
        email_clean = payload.email.strip().lower() if payload.email else f"customer_{phone_clean}@laundrytrack.internal"

        # Check existing user with phone
        stmt = sa.select(User).where(User.phone == phone_clean)
        existing = (await self.db.execute(stmt)).scalar_one_or_none()
        if existing:
            raise HTTPException(
                status_code=status.HTTP_409_CONFLICT,
                detail={"error": {"code": "PHONE_ALREADY_REGISTERED", "message": "Nomor WhatsApp/telepon sudah terdaftar sebagai akun portal."}},
            )

        # Check existing user with email
        stmt = sa.select(User).where(User.email == email_clean)
        existing_email = (await self.db.execute(stmt)).scalar_one_or_none()
        if existing_email:
            raise HTTPException(
                status_code=status.HTTP_409_CONFLICT,
                detail={"error": {"code": "EMAIL_ALREADY_REGISTERED", "message": "Email sudah terdaftar."}},
            )

        new_user = User(
            full_name=payload.full_name.strip(),
            phone=phone_clean,
            email=email_clean,
            hashed_password=hash_password(payload.password),
            user_type=UserType.CUSTOMER.value,
            is_active=True,
            is_verified=True,
        )
        self.db.add(new_user)
        await self.db.commit()
        await self.db.refresh(new_user)

        # Create access token
        claims = {
            "sub": str(new_user.id),
            "user_type": UserType.CUSTOMER.value,
            "phone": new_user.phone,
            "name": new_user.full_name,
        }
        token = create_access_token(claims, expires_delta=timedelta(days=7))

        return CustomerAuthResponseData(
            user=CustomerUserResponse.model_validate(new_user),
            access_token=token,
            expires_in=7 * 86400,
        )

    async def login_customer(self, payload: CustomerLoginRequest) -> CustomerAuthResponseData:
        identifier = payload.phone_or_email.strip()

        stmt = sa.select(User).where(
            sa.or_(User.phone == identifier, User.email == identifier.lower())
        )
        user = (await self.db.execute(stmt)).scalar_one_or_none()

        if not user or not verify_password(payload.password, user.hashed_password):
            raise HTTPException(
                status_code=status.HTTP_401_UNAUTHORIZED,
                detail={"error": {"code": "INVALID_CREDENTIALS", "message": "Nomor telepon/email atau kata sandi portal salah."}},
            )

        if not user.is_active:
            raise HTTPException(
                status_code=status.HTTP_403_FORBIDDEN,
                detail={"error": {"code": "ACCOUNT_INACTIVE", "message": "Akun portal Anda dinonaktifkan."}},
            )

        if user.user_type != UserType.CUSTOMER.value:
            raise HTTPException(
                status_code=status.HTTP_403_FORBIDDEN,
                detail={"error": {"code": "NOT_A_CUSTOMER", "message": "Akun ini terdaftar sebagai staf, silakan gunakan login kasir/pemilik."}},
            )

        claims = {
            "sub": str(user.id),
            "user_type": UserType.CUSTOMER.value,
            "phone": user.phone,
            "name": user.full_name,
        }
        token = create_access_token(claims, expires_delta=timedelta(days=7))

        return CustomerAuthResponseData(
            user=CustomerUserResponse.model_validate(user),
            access_token=token,
            expires_in=7 * 86400,
        )

    async def _get_customer_ids(self, phone: str) -> List[uuid.UUID]:
        stmt = sa.select(Customer.id).where(Customer.phone == phone)
        res = await self.db.execute(stmt)
        return list(res.scalars().all())

    async def list_orders(self, current_user: User) -> List[CustomerOrderSummary]:
        customer_ids = await self._get_customer_ids(current_user.phone)
        if not customer_ids:
            return []

        stmt = (
            sa.select(Order, Tenant.name.label("business_name"), Outlet.name.label("outlet_name"))
            .join(Tenant, Order.tenant_id == Tenant.id)
            .join(Outlet, Order.outlet_id == Outlet.id)
            .where(Order.customer_id.in_(customer_ids))
            .options(selectinload(Order.items))
            .order_by(Order.created_at.desc())
        )
        rows = (await self.db.execute(stmt)).all()

        summaries = []
        for order, business_name, outlet_name in rows:
            total_weight = sum((it.quantity for it in order.items if it.unit_snapshot.lower() == "kg"), Decimal("0.00"))
            total_pieces = sum((int(it.quantity) for it in order.items if it.unit_snapshot.lower() in ("pcs", "item")), 0)
            summaries.append(
                CustomerOrderSummary(
                    id=order.id,
                    order_number=order.order_number,
                    status=order.status,
                    payment_status=order.payment_status,
                    total_amount=order.total_amount,
                    paid_amount=order.paid_amount,
                    remaining_amount=order.remaining_amount,
                    total_weight=total_weight,
                    total_pieces=total_pieces,
                    estimated_completion_at=order.estimated_completion_at,
                    created_at=order.created_at,
                    tracking_token=order.tracking_token,
                    business_name=business_name,
                    outlet_name=outlet_name,
                    item_count=len(order.items),
                )
            )
        return summaries

    async def get_order_detail(self, current_user: User, order_id: uuid.UUID) -> CustomerOrderDetailResponse:
        customer_ids = await self._get_customer_ids(current_user.phone)
        if not customer_ids:
            raise HTTPException(
                status_code=status.HTTP_404_NOT_FOUND,
                detail={"error": {"code": "ORDER_NOT_FOUND", "message": "Pesanan tidak ditemukan atau bukan milik Anda."}},
            )

        stmt = (
            sa.select(Order, Tenant.name.label("business_name"), Outlet.name.label("outlet_name"))
            .join(Tenant, Order.tenant_id == Tenant.id)
            .join(Outlet, Order.outlet_id == Outlet.id)
            .where(Order.id == order_id, Order.customer_id.in_(customer_ids))
            .options(
                selectinload(Order.items),
                selectinload(Order.status_logs),
            )
        )
        result = (await self.db.execute(stmt)).first()
        if not result:
            raise HTTPException(
                status_code=status.HTTP_404_NOT_FOUND,
                detail={"error": {"code": "ORDER_NOT_FOUND", "message": "Pesanan tidak ditemukan atau bukan milik Anda."}},
            )

        order, business_name, outlet_name = result
        total_weight = sum((it.quantity for it in order.items if it.unit_snapshot.lower() == "kg"), Decimal("0.00"))
        total_pieces = sum((int(it.quantity) for it in order.items if it.unit_snapshot.lower() in ("pcs", "item")), 0)

        return CustomerOrderDetailResponse(
            id=order.id,
            order_number=order.order_number,
            status=order.status,
            payment_status=order.payment_status,
            total_amount=order.total_amount,
            paid_amount=order.paid_amount,
            remaining_amount=order.remaining_amount,
            total_weight=total_weight,
            total_pieces=total_pieces,
            estimated_completion_at=order.estimated_completion_at,
            created_at=order.created_at,
            tracking_token=order.tracking_token,
            business_name=business_name,
            outlet_name=outlet_name,
            item_count=len(order.items),
            items=[
                CustomerOrderItemResponse(
                    id=it.id,
                    service_name=it.service_name_snapshot,
                    unit=it.unit_snapshot,
                    unit_price=it.unit_price_snapshot,
                    quantity=it.quantity,
                    subtotal=it.subtotal,
                    notes=it.notes,
                )
                for it in order.items
            ],
            timeline=[CustomerOrderTimelineResponse.model_validate(tl) for tl in order.status_logs],
        )
