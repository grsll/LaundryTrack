import pytest
from httpx import AsyncClient, ASGITransport
from app.main import app

@pytest.mark.asyncio
async def test_prefix_normalization_middleware():
    transport = ASGITransport(app=app)
    async with AsyncClient(transport=transport, base_url="http://test") as client:
        # Standard root
        res1 = await client.get("/api/v1/health")
        assert res1.status_code in (200, 503)

        # Single /laundry prefix
        res2 = await client.get("/laundry/api/v1/health")
        assert res2.status_code == res1.status_code

        # Double /laundry/laundry prefix
        res3 = await client.get("/laundry/laundry/api/v1/health")
        assert res3.status_code == res1.status_code

        # Exact /laundry without trailing slash should route to root /
        res_root = await client.get("/laundry")
        assert res_root.status_code == 200
        assert res_root.json()["app"] == "LaundryTrack"
