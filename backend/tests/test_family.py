"""
Unit tests for Family Dashboard (Shared Access) API (Phase 12):
- POST   /api/v1/family/invite creates pending family link
- POST   /api/v1/family/accept/{invite_id} grants active read access
- GET    /api/v1/family/member/{user_id}/profile respects privacy toggles & role (read-only)
- DELETE /api/v1/family/link/{id} revokes access
- QR scan notifies active guardian-role family members
"""
from datetime import date, datetime, timezone
import unittest
from unittest.mock import AsyncMock, MagicMock, patch
import uuid

from httpx import ASGITransport, AsyncClient

from app.database import get_db
from app.main import app
from app.middleware.auth_middleware import get_current_user
from app.models.family_link import FamilyLink
from app.models.profile import Profile
from app.models.scan_event import ScanEvent
from app.models.user import User


class _FakeResult:
    def __init__(self, scalar_val=None, list_vals=None, rows=None):
        self._scalar = scalar_val
        self._list = list_vals or []
        self._rows = rows or []

    def scalar_one_or_none(self):
        return self._scalar

    def all(self):
        return self._rows

    def scalars(self):
        class _Scalars:
            def __init__(self, vals):
                self._vals = vals

            def all(self):
                return self._vals

        return _Scalars(self._list)


class TestFamilyDashboardEndpoints(unittest.IsolatedAsyncioTestCase):
    async def asyncSetUp(self):
        self.owner_id = uuid.uuid4()
        self.member_id = uuid.uuid4()
        self.owner = User(
            id=self.owner_id,
            phone="+919876543210",
            email="owner@example.com",
            role="user",
        )
        self.member = User(
            id=self.member_id,
            phone="+919911223344",
            email="guardian@example.com",
            fcm_token="guardian-fcm-token",
            role="user",
        )
        self.owner_profile = Profile(
            id=uuid.uuid4(),
            user_id=self.owner_id,
            qr_uid="FAM12345",
            full_name="Ananya Rao",
            date_of_birth=date(1992, 4, 15),
            photo_url="https://example.com/photo.jpg",
            blood_group="O+",
            allergies=["Penicillin"],
            chronic_conditions=["Asthma"],
            medications=[{"name": "Salbutamol", "dosage": "100mcg", "frequency": "PRN"}],
            show_name=True,
            show_dob=False,   # privacy toggle hides DOB
            show_photo=False, # privacy toggle hides Photo
        )
        self.added_objects = []
        self.deleted_objects = []

        self.mock_db = AsyncMock()
        self.mock_db.commit = AsyncMock()
        self.mock_db.flush = AsyncMock()
        self.mock_db.add = MagicMock(side_effect=lambda obj: self.added_objects.append(obj))
        self.mock_db.delete = AsyncMock(side_effect=lambda obj: self.deleted_objects.append(obj))

        app.dependency_overrides[get_db] = lambda: self.mock_db
        app.dependency_overrides[get_current_user] = lambda: self.owner

    async def asyncTearDown(self):
        app.dependency_overrides.clear()

    async def test_invite_creates_pending_family_link(self):
        self.mock_db.execute = AsyncMock(return_value=_FakeResult(scalar_val=self.member))

        async with AsyncClient(
            transport=ASGITransport(app=app), base_url="http://testserver"
        ) as client:
            resp = await client.post(
                "/api/v1/family/invite",
                json={
                    "contact": "+919911223344",
                    "name": "Ravi Rao",
                    "role": "guardian",
                },
            )

        self.assertEqual(resp.status_code, 201)
        data = resp.json()
        self.assertEqual(data["status"], "pending")
        self.assertEqual(data["role"], "guardian")
        self.assertEqual(data["invited_contact"], "+919911223344")
        self.assertEqual(data["member_id"], str(self.member_id))
        self.assertIn("/family/accept/", data["invite_url"])

        # Self-invite must return 400
        async with AsyncClient(
            transport=ASGITransport(app=app), base_url="http://testserver"
        ) as client:
            self_resp = await client.post(
                "/api/v1/family/invite",
                json={"contact": "+919876543210", "role": "viewer"},
            )
        self.assertEqual(self_resp.status_code, 400)

    async def test_accept_grants_read_only_access_respecting_privacy_and_revoke(self):
        invite = FamilyLink(
            id=uuid.uuid4(),
            user_id=self.owner_id,
            member_id=None,
            invited_contact="+919911223344",
            invited_name="Ravi Rao",
            role="guardian",
            status="pending",
            invited_at=datetime.now(timezone.utc),
        )
        scan = ScanEvent(
            id=uuid.uuid4(),
            user_id=self.owner_id,
            qr_uid="FAM12345",
            scanned_at=datetime.now(timezone.utc),
            location_area="Indiranagar, Bengaluru",
            responder_name="Dr. Kapoor",
        )

        # Switch caller to family member
        app.dependency_overrides[get_current_user] = lambda: self.member
        self.mock_db.execute.side_effect = [
            _FakeResult(scalar_val=invite),
            _FakeResult(scalar_val=self.owner_profile),
        ]

        async with AsyncClient(
            transport=ASGITransport(app=app), base_url="http://testserver"
        ) as client:
            accept_resp = await client.post(f"/api/v1/family/accept/{invite.id}")

        self.assertEqual(accept_resp.status_code, 200)
        accepted = accept_resp.json()
        self.assertEqual(accepted["status"], "active")
        self.assertEqual(accepted["member_id"], str(self.member_id))
        self.assertIsNotNone(accepted["accepted_at"])

        # Read profile as active guardian (privacy toggles respected + scans returned)
        self.mock_db.execute.side_effect = [
            _FakeResult(scalar_val=invite),
            _FakeResult(scalar_val=self.owner_profile),
            _FakeResult(list_vals=[scan]),
        ]
        with patch(
            "app.services.location_service.get_location",
            new=AsyncMock(return_value=None),
        ):
            async with AsyncClient(
                transport=ASGITransport(app=app), base_url="http://testserver"
            ) as client:
                prof_resp = await client.get(
                    f"/api/v1/family/member/{self.owner_id}/profile"
                )

        self.assertEqual(prof_resp.status_code, 200)
        prof = prof_resp.json()
        self.assertEqual(prof["full_name"], "Ananya Rao")
        self.assertIsNone(prof["date_of_birth"])  # show_dob=False respected
        self.assertIsNone(prof["photo_url"])      # show_photo=False respected
        self.assertEqual(prof["blood_group"], "O+")
        self.assertEqual(len(prof["recent_scans"]), 1)

        # Shared member profile route is strictly read-only (PUT rejected with 405)
        async with AsyncClient(
            transport=ASGITransport(app=app), base_url="http://testserver"
        ) as client:
            write_resp = await client.put(
                f"/api/v1/family/member/{self.owner_id}/profile",
                json={"blood_group": "AB-"},
            )
        self.assertEqual(write_resp.status_code, 405)

        # Revoke link removes access
        app.dependency_overrides[get_current_user] = lambda: self.owner
        self.mock_db.execute.side_effect = [_FakeResult(scalar_val=invite)]
        async with AsyncClient(
            transport=ASGITransport(app=app), base_url="http://testserver"
        ) as client:
            del_resp = await client.delete(f"/api/v1/family/link/{invite.id}")
        self.assertEqual(del_resp.status_code, 204)
        self.assertIn(invite, self.deleted_objects)

        # Subsequent read after revocation returns 403
        app.dependency_overrides[get_current_user] = lambda: self.member
        self.mock_db.execute.side_effect = [_FakeResult(scalar_val=None)]
        async with AsyncClient(
            transport=ASGITransport(app=app), base_url="http://testserver"
        ) as client:
            denied_resp = await client.get(
                f"/api/v1/family/member/{self.owner_id}/profile"
            )
        self.assertEqual(denied_resp.status_code, 403)

    async def test_guardian_receives_notification_on_qr_scan(self):
        guardian_link = FamilyLink(
            id=uuid.uuid4(),
            user_id=self.owner_id,
            member_id=self.member_id,
            invited_contact="+919911223344",
            invited_name="Ravi Guardian",
            role="guardian",
            status="active",
            invited_at=datetime.now(timezone.utc),
        )
        scan_event = ScanEvent(
            id=uuid.uuid4(),
            user_id=self.owner_id,
            qr_uid="FAM12345",
            scanned_at=datetime.now(timezone.utc),
            location_area="Bengaluru",
            google_maps_url="https://maps.google.com/?q=12.97,77.59",
        )

        # Queries inside public_scan:
        # 1) EmergencyContact list -> empty
        # 2) User(owner) -> self.owner
        # 3) FamilyLink join User (guardians) -> [(guardian_link, self.member)]
        self.mock_db.execute.side_effect = [
            _FakeResult(list_vals=[]),
            _FakeResult(scalar_val=self.owner),
            _FakeResult(rows=[(guardian_link, self.member)]),
        ]

        mock_celery = MagicMock()
        mock_celery.delay = MagicMock()

        with (
            patch(
                "app.services.qr_service.get_profile_by_uid",
                new=AsyncMock(return_value=self.owner_profile),
            ),
            patch(
                "app.services.qr_service.is_duplicate_scan",
                new=AsyncMock(return_value=False),
            ),
            patch(
                "app.services.qr_service.log_scan_event",
                new=AsyncMock(return_value=scan_event),
            ),
            patch(
                "app.services.qr_service.get_safe_public_data",
                new=AsyncMock(return_value={"qr_uid": "FAM12345", "blood_group": "O+"}),
            ),
            patch(
                "app.tasks.notification_tasks.notify_emergency_contacts",
                new=mock_celery,
            ),
        ):
            async with AsyncClient(
                transport=ASGITransport(app=app), base_url="http://testserver"
            ) as client:
                resp = await client.get("/api/v1/qr/public/FAM12345")

        self.assertEqual(resp.status_code, 200)
        mock_celery.delay.assert_called_once()
        kwargs = mock_celery.delay.call_args.kwargs
        phones = [c["phone"] for c in kwargs["contacts"]]
        self.assertIn("+919911223344", phones)
        self.assertEqual(
            kwargs["contact_fcm_tokens"].get("+919911223344"),
            "guardian-fcm-token",
        )
