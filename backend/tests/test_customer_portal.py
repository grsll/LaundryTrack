import secrets
import pytest


def test_customer_portal_end_to_end(client):
    # 1. First, register a business tenant as owner
    rand_suffix = secrets.token_hex(4)
    biz_phone = f"0812{secrets.randbelow(100000000):08d}"
    biz_res = client.post("/api/v1/auth/register", json={
        "full_name": f"Owner {rand_suffix}",
        "email": f"owner_{rand_suffix}@laundry.com",
        "phone": biz_phone,
        "password": "Password123!",
        "business_name": f"Laundry Clean {rand_suffix}",
        "outlet_name": "Cabang Utama",
    })
    assert biz_res.status_code == 201
    biz_auth = biz_res.json()["data"]
    staff_headers = {"Authorization": f"Bearer {biz_auth['tokens']['access_token']}"}

    # 2. Kasir registers customer with specific phone in laundry POS
    customer_phone = f"0878{secrets.randbelow(100000000):08d}"
    cust_res = client.post("/api/v1/customers", json={
        "name": "Budi Customer",
        "phone": customer_phone,
        "email": f"budi_{rand_suffix}@gmail.com",
    }, headers=staff_headers)
    assert cust_res.status_code == 201
    cust_id = cust_res.json()["data"]["id"]

    # 3. Kasir creates service & creates order for Budi
    svc_res = client.post("/api/v1/services", json={
        "name": "Cuci Setrika Reguler",
        "unit_type": "kg",
        "price": 8000,
        "estimated_duration_hours": 24,
    }, headers=staff_headers)
    assert svc_res.status_code == 201
    svc_id = svc_res.json()["data"]["id"]

    order_res = client.post("/api/v1/orders", json={
        "customer_id": cust_id,
        "items": [
            {
                "service_id": svc_id,
                "quantity": 4.5,
                "notes": "Parfum lavender",
            }
        ]
    }, headers=staff_headers)
    assert order_res.status_code == 201
    order_data = order_res.json()["data"]
    order_id = order_data["id"]

    # 4. Now Budi registers an account on the Customer Portal
    portal_reg = client.post("/api/v1/portal/auth/register", json={
        "full_name": "Budi Customer",
        "phone": customer_phone,
        "email": f"budi_portal_{rand_suffix}@gmail.com",
        "password": "CustomerSecret123!",
    })
    assert portal_reg.status_code == 201
    portal_token = portal_reg.json()["data"]["access_token"]
    portal_headers = {"Authorization": f"Bearer {portal_token}"}

    # 5. Duplicate portal registration rejected
    dup_reg = client.post("/api/v1/portal/auth/register", json={
        "full_name": "Budi Duplicate",
        "phone": customer_phone,
        "password": "CustomerSecret123!",
    })
    assert dup_reg.status_code == 409

    # 6. Customer logs into portal
    portal_login = client.post("/api/v1/portal/auth/login", json={
        "phone_or_email": customer_phone,
        "password": "CustomerSecret123!",
    })
    assert portal_login.status_code == 200

    # 7. Customer checks /me
    me_res = client.get("/api/v1/portal/me", headers=portal_headers)
    assert me_res.status_code == 200
    assert me_res.json()["full_name"] == "Budi Customer"
    assert me_res.json()["user_type"] == "customer"

    # 8. Customer lists their orders -> finds the order created by the laundry!
    orders_res = client.get("/api/v1/portal/orders", headers=portal_headers)
    assert orders_res.status_code == 200
    orders = orders_res.json()
    assert len(orders) >= 1
    found = next((o for o in orders if o["id"] == order_id), None)
    assert found is not None
    assert found["order_number"] == order_data["order_number"]
    assert found["total_amount"] == 36000.0 or found["total_amount"] == "36000.00"

    # 9. Customer gets order detail
    detail_res = client.get(f"/api/v1/portal/orders/{order_id}", headers=portal_headers)
    assert detail_res.status_code == 200
    detail = detail_res.json()
    assert detail["order_number"] == order_data["order_number"]
    assert len(detail["items"]) == 1
    assert detail["items"][0]["service_name"] == "Cuci Setrika Reguler"

    # 10. IDOR Protection: Staff token rejected on portal endpoint
    staff_on_portal = client.get("/api/v1/portal/orders", headers=staff_headers)
    assert staff_on_portal.status_code == 403

    # 11. IDOR Protection: Requesting an order that does not belong to this customer
    other_order_uuid = "00000000-0000-0000-0000-000000000000"
    idor_res = client.get(f"/api/v1/portal/orders/{other_order_uuid}", headers=portal_headers)
    assert idor_res.status_code == 404
