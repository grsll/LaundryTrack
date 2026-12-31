import secrets
import pytest


def test_subscriptions_and_reports_end_to_end(client):
    # 1. Register business tenant as owner
    rand_suffix = secrets.token_hex(4)
    biz_phone = f"0812{secrets.randbelow(100000000):08d}"
    biz_res = client.post("/api/v1/auth/register", json={
        "full_name": f"Owner {rand_suffix}",
        "email": f"owner_{rand_suffix}@laundry.com",
        "phone": biz_phone,
        "password": "Password123!",
        "business_name": f"Analytics Laundry {rand_suffix}",
        "outlet_name": "Cabang Sentral",
    })
    assert biz_res.status_code == 201
    auth_data = biz_res.json()["data"]
    headers = {"Authorization": f"Bearer {auth_data['tokens']['access_token']}"}

    # 2. Check initial subscription quota
    sub_res = client.get("/api/v1/subscriptions/current", headers=headers)
    assert sub_res.status_code == 200
    sub_data = sub_res.json()
    assert sub_data["plan"] == "free"
    assert sub_data["max_orders_per_month"] == 50
    assert sub_data["orders_used_this_month"] == 0
    assert sub_data["is_limit_reached"] is False

    # 3. Change subscription plan to starter
    upgrade_res = client.post(
        "/api/v1/subscriptions/change-plan",
        json={"plan": "starter"},
        headers=headers,
    )
    assert upgrade_res.status_code == 200
    upgraded_sub = upgrade_res.json()
    assert upgraded_sub["plan"] == "starter"
    assert upgraded_sub["max_orders_per_month"] == 300

    # 4. Attempt invalid plan change
    invalid_plan_res = client.post(
        "/api/v1/subscriptions/change-plan",
        json={"plan": "unreal_tier_99"},
        headers=headers,
    )
    assert invalid_plan_res.status_code == 422

    # 5. Create customer and service
    cust_phone = f"0856{secrets.randbelow(100000000):08d}"
    cust_res = client.post("/api/v1/customers", json={
        "name": "Siti Pelanggan",
        "phone": cust_phone,
    }, headers=headers)
    assert cust_res.status_code == 201
    cust_id = cust_res.json()["data"]["id"]

    svc_res = client.post("/api/v1/services", json={
        "name": "Cuci Kilat Premium",
        "unit_type": "kg",
        "price": 10000,
        "estimated_duration_hours": 12,
    }, headers=headers)
    assert svc_res.status_code == 201
    svc_id = svc_res.json()["data"]["id"]

    # 6. Create order with 3.5 kg
    order_res = client.post("/api/v1/orders", json={
        "customer_id": cust_id,
        "items": [
            {
                "service_id": svc_id,
                "quantity": 3.5,
                "notes": "Pewangi ekstra",
            }
        ]
    }, headers=headers)
    assert order_res.status_code == 201
    order_data = order_res.json()["data"]
    order_id = order_data["id"]
    total_amount = float(order_data["total_amount"])
    assert total_amount == 35000.0

    # 7. Check reports summary before payment
    rep_before = client.get("/api/v1/reports/summary?period=month", headers=headers)
    assert rep_before.status_code == 200
    rep_data = rep_before.json()
    assert rep_data["total_orders"] >= 1
    assert float(rep_data["total_receivables"]) >= 35000.0
    assert float(rep_data["total_weight_kg"]) >= 3.5

    # 8. Record full payment via Cash
    pay_res = client.post(f"/api/v1/orders/{order_id}/payments", json={
        "amount": 35000.0,
        "payment_method": "cash",
        "notes": "Uang pas",
    }, headers=headers)
    assert pay_res.status_code == 201

    # 9. Check reports summary after payment
    rep_after = client.get("/api/v1/reports/summary?period=month", headers=headers)
    assert rep_after.status_code == 200
    rep_data_after = rep_after.json()
    assert float(rep_data_after["total_revenue"]) >= 35000.0

    # 10. Check payment methods breakdown
    pm_res = client.get("/api/v1/reports/payment-methods?period=month", headers=headers)
    assert pm_res.status_code == 200
    pm_list = pm_res.json()
    cash_method = next((m for m in pm_list if m["method"] == "cash"), None)
    assert cash_method is not None
    assert float(cash_method["total_amount"]) >= 35000.0

    # 11. Check top services report
    top_res = client.get("/api/v1/reports/top-services?limit=5", headers=headers)
    assert top_res.status_code == 200
    top_list = top_res.json()
    assert len(top_list) >= 1
    assert top_list[0]["service_name"] == "Cuci Kilat Premium"

    # 12. Check CSV export
    csv_res = client.get("/api/v1/reports/export?period=month", headers=headers)
    assert csv_res.status_code == 200
    assert "text/csv" in csv_res.headers["content-type"]
    assert "attachment" in csv_res.headers["content-disposition"]
    csv_text = csv_res.text
    assert "Nomor Pesanan" in csv_text
    assert "Tanggal Masuk" in csv_text
    assert "35000.00" in csv_text
