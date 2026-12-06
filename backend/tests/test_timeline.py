"""
Unit tests for Incident & Safety History Timeline API (Phase 14):
- Aggregates events across Profile, Document, ScanEvent, SosEvent, and MedicationReminder
- Sorts events strictly descending by date
- Pagination returns exact page size & has_more flags
"""
from datetime import datetime, timedelta, timezone
import unittest
from unittest.mock import AsyncMock
import uuid

from httpx import ASGITransport, AsyncClient

from app.database import get_db
from app.main import app
from app.middleware.auth_middleware import get_current_user
from app.models.document import Document
from app.models.medication_reminder import MedicationReminder
from app.models.profile import Profile
from app.models.scan_event import ScanEvent
from app.models.sos_event import SosEvent
from app.models.user import User


class _FakeResult:
    def __init__(self, vals):
        self._vals = vals

    def scalars(self):
        class _Scalars:
            def __init__(self, v):
                self._v = v

            def all(self):
                return self._v

        return _Scalars(self._vals)


class TestTimelineEndpoints(unittest.IsolatedAsyncioTestCase):
    async def asyncSetUp(self):
        self.user_id = uuid.uuid4()
        self.user = User(id=self.user_id, phone="+919876543210", role="user")
        base = datetime(2026, 12, 6, 12, 0, tzinfo=timezone.utc)

        self.profile = Profile(
            id=uuid.uuid4(),
            user_id=self.user_id,
            qr_uid="TL12345",
            blood_group="O+",
            wizard_completed=True,
            created_at=base - timedelta(days=5),
            updated_at=base - timedelta(hours=4),  # 08:00
        )
        self.doc = Document(
            id=uuid.uuid4(),
            user_id=self.user_id,
            file_name="blood_panel.pdf",
            file_type="lab_report",
            mime_type="application/pdf",
            file_size_bytes=204800,
            storage_path="/uploads/blood_panel.pdf",
            uploaded_at=base - timedelta(hours=3),  # 09:00
        )
        self.scan = ScanEvent(
            id=uuid.uuid4(),
            user_id=self.user_id,
            qr_uid="TL12345",
            scanned_at=base - timedelta(hours=2),  # 10:00
            location_area="Koramangala",
            responder_name="Paramedic Arjun",
        )
        self.sos = SosEvent(
            id=uuid.uuid4(),
            user_id=self.user_id,
            lat=12.9352,
            lon=77.6245,
            status="active",
            triggered_at=base - timedelta(hours=1),  # 11:00
        )
        self.reminder = MedicationReminder(
            id=uuid.uuid4(),
            user_id=self.user_id,
            medication_name="Metformin",
            dosage="500mg",
            times=["08:00"],
            days=[1, 2, 3, 4, 5, 6, 7],
            created_at=base - timedelta(days=1),
            updated_at=base,  # 12:00 (newest!)
        )

        self.mock_db = AsyncMock()
        app.dependency_overrides[get_db] = lambda: self.mock_db
        app.dependency_overrides[get_current_user] = lambda: self.user

    async def asyncTearDown(self):
        app.dependency_overrides.clear()

    def _setup_db_side_effects(self):
        # timeline_service queries: Profile, Document, ScanEvent, SosEvent, MedicationReminder
        self.mock_db.execute.side_effect = [
            _FakeResult([self.profile]),
            _FakeResult([self.doc]),
            _FakeResult([self.scan]),
            _FakeResult([self.sos]),
            _FakeResult([self.reminder]),
        ]

    async def test_timeline_aggregates_all_sources_and_sorts_descending(self):
        self._setup_db_side_effects()
        async with AsyncClient(
            transport=ASGITransport(app=app), base_url="http://testserver"
        ) as client:
            resp = await client.get("/api/v1/timeline?page=1&per_page=20")

        self.assertEqual(resp.status_code, 200)
        data = resp.json()
        self.assertEqual(data["total"], 5)
        self.assertFalse(data["has_more"])

        types = [item["event_type"] for item in data["items"]]
        self.assertEqual(
            types,
            [
                "MEDICATION_CHANGE",
                "SOS_TRIGGER",
                "QR_SCAN",
                "DOCUMENT_UPLOAD",
                "PROFILE_UPDATE",
            ],
        )

        timestamps = [
            datetime.fromisoformat(item["timestamp"]) for item in data["items"]
        ]
        self.assertEqual(timestamps, sorted(timestamps, reverse=True))

    async def test_timeline_pagination_and_type_filter(self):
        # Page 1, per_page=2 -> 2 items, has_more=True
        self._setup_db_side_effects()
        async with AsyncClient(
            transport=ASGITransport(app=app), base_url="http://testserver"
        ) as client:
            p1 = await client.get("/api/v1/timeline?page=1&per_page=2")
        self.assertEqual(p1.status_code, 200)
        d1 = p1.json()
        self.assertEqual(len(d1["items"]), 2)
        self.assertEqual(d1["total"], 5)
        self.assertTrue(d1["has_more"])
        self.assertEqual(
            [i["event_type"] for i in d1["items"]],
            ["MEDICATION_CHANGE", "SOS_TRIGGER"],
        )

        # Page 3, per_page=2 -> remaining 1 item, has_more=False
        self._setup_db_side_effects()
        async with AsyncClient(
            transport=ASGITransport(app=app), base_url="http://testserver"
        ) as client:
            p3 = await client.get("/api/v1/timeline?page=3&per_page=2")
        self.assertEqual(p3.status_code, 200)
        d3 = p3.json()
        self.assertEqual(len(d3["items"]), 1)
        self.assertFalse(d3["has_more"])
        self.assertEqual(d3["items"][0]["event_type"], "PROFILE_UPDATE")

        # Event type filter
        self._setup_db_side_effects()
        async with AsyncClient(
            transport=ASGITransport(app=app), base_url="http://testserver"
        ) as client:
            filtered = await client.get("/api/v1/timeline?event_type=QR_SCAN")
        self.assertEqual(filtered.status_code, 200)
        fd = filtered.json()
        self.assertEqual(fd["total"], 1)
        self.assertEqual(fd["items"][0]["event_type"], "QR_SCAN")
