import csv
from datetime import datetime, timedelta, timezone
from decimal import Decimal
import io
from typing import List, Optional, Tuple
import uuid
import sqlalchemy as sa
from sqlalchemy.ext.asyncio import AsyncSession
from app.modules.orders.models import Order, OrderItem, OrderStatus, PaymentStatus
from app.modules.payments.models import Payment, PaymentMethod, PaymentRecordStatus, Refund
from app.modules.reports.schemas import (
    PaymentMethodSummary,
    ReportSummaryResponse,
    TopServiceSummary,
)


class ReportService:
    def __init__(self, db: AsyncSession):
        self.db = db

    def _get_time_filter(self, period: str) -> Optional[datetime]:
        now = datetime.now(timezone.utc)
        if period == "today":
            return datetime(now.year, now.month, now.day, tzinfo=timezone.utc)
        elif period == "week":
            return now - timedelta(days=7)
        elif period == "month":
            return now - timedelta(days=30)
        return None

    async def get_summary(self, tenant_id: uuid.UUID, period: str = "month") -> ReportSummaryResponse:
        since = self._get_time_filter(period)

        # 1. Total revenue from valid payments minus refunds
        pay_stmt = sa.select(sa.func.coalesce(sa.func.sum(Payment.amount), Decimal("0.00"))).where(
            Payment.tenant_id == tenant_id,
            Payment.status.in_([PaymentRecordStatus.PAID.value, PaymentRecordStatus.PARTIALLY_REFUNDED.value]),
        )
        if since:
            pay_stmt = pay_stmt.where(Payment.paid_at >= since)
        gross_revenue = (await self.db.execute(pay_stmt)).scalar() or Decimal("0.00")

        # Deduct completed refunds
        ref_stmt = sa.select(sa.func.coalesce(sa.func.sum(Refund.amount), Decimal("0.00"))).where(
            Refund.tenant_id == tenant_id,
        )
        if since:
            ref_stmt = ref_stmt.where(Refund.refunded_at >= since)
        total_refunds = (await self.db.execute(ref_stmt)).scalar() or Decimal("0.00")
        total_revenue = max(Decimal("0.00"), gross_revenue - total_refunds)

        # 2. Total receivables from active unpaid/partial orders
        rec_stmt = sa.select(sa.func.coalesce(sa.func.sum(Order.remaining_amount), Decimal("0.00"))).where(
            Order.tenant_id == tenant_id,
            Order.status != OrderStatus.CANCELLED.value,
            Order.payment_status != PaymentStatus.PAID.value,
        )
        if since:
            rec_stmt = rec_stmt.where(Order.created_at >= since)
        total_receivables = (await self.db.execute(rec_stmt)).scalar() or Decimal("0.00")

        # 3. Order counts
        order_stmt = sa.select(Order.status, sa.func.count(Order.id)).where(
            Order.tenant_id == tenant_id
        )
        if since:
            order_stmt = order_stmt.where(Order.created_at >= since)
        order_stmt = order_stmt.group_by(Order.status)
        order_counts = dict((await self.db.execute(order_stmt)).all())

        total_orders = sum(order_counts.values())
        completed_orders = order_counts.get(OrderStatus.COMPLETED.value, 0)
        cancelled_orders = order_counts.get(OrderStatus.CANCELLED.value, 0)
        active_orders = total_orders - completed_orders - cancelled_orders

        # 4. Total weight and pieces
        item_stmt = (
            sa.select(
                OrderItem.unit_snapshot,
                sa.func.coalesce(sa.func.sum(OrderItem.quantity), Decimal("0.00")),
            )
            .join(Order, OrderItem.order_id == Order.id)
            .where(
                Order.tenant_id == tenant_id,
                Order.status != OrderStatus.CANCELLED.value,
            )
        )
        if since:
            item_stmt = item_stmt.where(Order.created_at >= since)
        item_stmt = item_stmt.group_by(OrderItem.unit_snapshot)
        item_rows = (await self.db.execute(item_stmt)).all()

        total_weight_kg = Decimal("0.00")
        total_pieces = 0
        for unit, qty in item_rows:
            if unit.lower() == "kg":
                total_weight_kg += qty
            elif unit.lower() in ("pcs", "item"):
                total_pieces += int(qty)

        return ReportSummaryResponse(
            period=period,
            total_revenue=total_revenue,
            total_receivables=total_receivables,
            total_orders=total_orders,
            active_orders=active_orders,
            completed_orders=completed_orders,
            cancelled_orders=cancelled_orders,
            total_weight_kg=total_weight_kg,
            total_pieces=total_pieces,
        )

    async def get_payment_methods(self, tenant_id: uuid.UUID, period: str = "month") -> List[PaymentMethodSummary]:
        since = self._get_time_filter(period)

        stmt = (
            sa.select(
                Payment.payment_method,
                sa.func.count(Payment.id),
                sa.func.coalesce(sa.func.sum(Payment.amount), Decimal("0.00")),
            )
            .where(
                Payment.tenant_id == tenant_id,
                Payment.status.in_([PaymentRecordStatus.PAID.value, PaymentRecordStatus.PARTIALLY_REFUNDED.value]),
            )
        )
        if since:
            stmt = stmt.where(Payment.paid_at >= since)
        stmt = stmt.group_by(Payment.payment_method)
        rows = (await self.db.execute(stmt)).all()

        label_map = {
            PaymentMethod.CASH.value: "Tunai / Cash",
            PaymentMethod.BANK_TRANSFER.value: "Transfer Bank",
            PaymentMethod.QRIS.value: "QRIS",
            PaymentMethod.DEBIT.value: "Debit Card",
        }

        results = []
        for method, count, amount in rows:
            results.append(
                PaymentMethodSummary(
                    method=method,
                    label=label_map.get(method, method.capitalize()),
                    transaction_count=count,
                    total_amount=amount,
                )
            )
        return results

    async def get_top_services(self, tenant_id: uuid.UUID, limit: int = 5) -> List[TopServiceSummary]:
        stmt = (
            sa.select(
                OrderItem.service_name_snapshot,
                sa.func.count(sa.func.distinct(OrderItem.order_id)),
                sa.func.coalesce(sa.func.sum(OrderItem.quantity), Decimal("0.00")),
                sa.func.coalesce(sa.func.sum(OrderItem.subtotal), Decimal("0.00")),
            )
            .join(Order, OrderItem.order_id == Order.id)
            .where(
                Order.tenant_id == tenant_id,
                Order.status != OrderStatus.CANCELLED.value,
            )
            .group_by(OrderItem.service_name_snapshot)
            .order_by(sa.desc(sa.func.sum(OrderItem.subtotal)))
            .limit(limit)
        )
        rows = (await self.db.execute(stmt)).all()

        return [
            TopServiceSummary(
                service_name=name,
                order_count=count,
                total_quantity=qty,
                total_revenue=rev,
            )
            for name, count, qty, rev in rows
        ]

    async def export_csv(self, tenant_id: uuid.UUID, period: str = "month") -> str:
        since = self._get_time_filter(period)

        stmt = (
            sa.select(Order)
            .where(Order.tenant_id == tenant_id)
            .order_by(Order.created_at.desc())
        )
        if since:
            stmt = stmt.where(Order.created_at >= since)
        orders = (await self.db.execute(stmt)).scalars().all()

        output = io.StringIO()
        writer = csv.writer(output)
        writer.writerow([
            "Nomor Pesanan",
            "Tanggal Masuk",
            "Status Pengerjaan",
            "Status Bayar",
            "Total Tagihan (Rp)",
            "Jumlah Dibayar (Rp)",
            "Sisa Tagihan (Rp)",
            "Token Tracking",
        ])

        for o in orders:
            writer.writerow([
                o.order_number,
                o.created_at.strftime("%Y-%m-%d %H:%M:%S") if o.created_at else "",
                o.status,
                o.payment_status,
                f"{o.total_amount:.2f}",
                f"{o.paid_amount:.2f}",
                f"{o.remaining_amount:.2f}",
                o.tracking_token,
            ])

        return output.getvalue()
