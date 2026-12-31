from typing import List
import uuid
from fastapi import APIRouter, Depends, status
from sqlalchemy.ext.asyncio import AsyncSession
from app.core.database import get_db
from app.modules.portal.dependencies import get_current_customer_user
from app.modules.portal.schemas import (
    CustomerAuthResponse,
    CustomerLoginRequest,
    CustomerOrderDetailResponse,
    CustomerOrderSummary,
    CustomerRegisterRequest,
    CustomerUserResponse,
)
from app.modules.portal.service import CustomerPortalService
from app.modules.users.models import User

router = APIRouter(prefix="/portal", tags=["Customer Portal"])


@router.post(
    "/auth/register",
    response_model=CustomerAuthResponse,
    status_code=status.HTTP_201_CREATED,
    summary="Daftar Akun Portal Pelanggan",
)
async def register_customer(
    payload: CustomerRegisterRequest,
    db: AsyncSession = Depends(get_db),
):
    service = CustomerPortalService(db)
    data = await service.register_customer(payload)
    return CustomerAuthResponse(success=True, data=data)


@router.post(
    "/auth/login",
    response_model=CustomerAuthResponse,
    status_code=status.HTTP_200_OK,
    summary="Login Portal Pelanggan",
)
async def login_customer(
    payload: CustomerLoginRequest,
    db: AsyncSession = Depends(get_db),
):
    service = CustomerPortalService(db)
    data = await service.login_customer(payload)
    return CustomerAuthResponse(success=True, data=data)


@router.get(
    "/me",
    response_model=CustomerUserResponse,
    status_code=status.HTTP_200_OK,
    summary="Profil Pelanggan Aktif",
)
async def get_customer_profile(
    current_user: User = Depends(get_current_customer_user),
):
    return CustomerUserResponse.model_validate(current_user)


@router.get(
    "/orders",
    response_model=List[CustomerOrderSummary],
    status_code=status.HTTP_200_OK,
    summary="Daftar Pesanan Milik Pelanggan",
)
async def list_customer_orders(
    current_user: User = Depends(get_current_customer_user),
    db: AsyncSession = Depends(get_db),
):
    service = CustomerPortalService(db)
    return await service.list_orders(current_user)


@router.get(
    "/orders/{order_id}",
    response_model=CustomerOrderDetailResponse,
    status_code=status.HTTP_200_OK,
    summary="Rincian Pesanan Pelanggan (IDOR Protected)",
)
async def get_customer_order_detail(
    order_id: uuid.UUID,
    current_user: User = Depends(get_current_customer_user),
    db: AsyncSession = Depends(get_db),
):
    service = CustomerPortalService(db)
    return await service.get_order_detail(current_user, order_id)
