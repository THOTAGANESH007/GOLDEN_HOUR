"""
Unit & performance tests for Advanced Reporting & Export (Phase 7):
- CSV export columns, data, and PII exclusion
- XLSX export validated via openpyxl
- Date range filtering
- User growth & device statistics endpoints + admin role enforcement
- Scheduled nightly report Celery task email dispatch
- 10,000-record dataset performance test
"""
from datetime import datetime, timedelta, timezone
from io import BytesIO
import time
import unittest
from unittest.mock import AsyncMock, MagicMock, patch
import uuid

from httpx import ASGITransport, AsyncClient
import openpyxl

from app.api.v1.admin.reports import (
    build_sos_dataframe,
    dataframe_to_streaming_response,
)
from app.database import get_db
from app.main import app
from app.middleware.auth_middleware import get_current_user
from app.models.scan_event import ScanEvent
from app.models.user import User
from app.models.wearable_device import WearableDevice
from app.tasks.report_tasks import _run_nightly_report


class TestAdminReports(unittest.IsolatedAsyncioTestCase):
    async def asyncSetUp(self):
        self.admin_user = User(
            id=uuid.uuid4(),
            email="admin@goldenhour.com",
            role="admin",
        )
        self.regular_user = User(
            id=uuid.uuid4(),
            email="member@goldenhour.com",
            role="user",
        )
        self.active_user = {"user": self.admin_user}

        self.mock_db = AsyncMock()
        app.dependency_overrides[get_db] = lambda: self.mock_db
        app.dependency_overrides[get_current_user] = lambda: self.active_user["user"]

        self.event_in_range = ScanEvent(
            id=uuid.uuid4(),
            user_id=uuid.uuid4(),
            qr_uid="QR-DEC-02",
            location_area="Bengaluru Central",
            device_type="mobile",
            sms_sent=True,
            whatsapp_sent=True,
            fcm_sent=False,
            email_sent=False,
            notification_suppressed=False,
            is_false_alarm=False,
            scanned_at=datetime(2026, 12, 2, 14, 30, tzinfo=timezone.utc),
        )
        self.event_out_of_range = ScanEvent(
            id=uuid.uuid4(),
            user_id=uuid.uuid4(),
            qr_uid="QR-NOV-20",
            location_area="Delhi Airport",
            device_type="tablet",
            sms_sent=False,
            whatsapp_sent=False,
            fcm_sent=False,
            email_sent=True,
            notification_suppressed=False,
            is_false_alarm=True,
            scanned_at=datetime(2026, 11, 20, 9, 0, tzinfo=timezone.utc),
        )

    async def asyncTearDown(self):
        app.dependency_overrides.clear()

    async def test_sos_csv_export_columns_date_filter_and_no_pii(self):
        res_events = MagicMock()
        res_events.scalars.return_value.all.return_value = [
            self.event_in_range,
            self.event_out_of_range,
        ]
        self.mock_db.execute.return_value = res_events

        async with AsyncClient(
            transport=ASGITransport(app=app), base_url="http://testserver"
        ) as client:
            resp = await client.get(
                "/api/v1/admin/reports/sos",
                params={"format": "csv", "start": "2026-12-01", "end": "2026-12-03"},
            )

        self.assertEqual(resp.status_code, 200)
        self.assertIn("text/csv", resp.headers["content-type"])
        self.assertIn("golden_hour_sos_report.csv", resp.headers["content-disposition"])

        lines = [line.strip() for line in resp.text.strip().splitlines()]
        self.assertEqual(
            lines[0],
            "event_id,qr_uid,scanned_at,device_type,location_area,"
            "sms_sent,whatsapp_sent,fcm_sent,email_sent,notification_suppressed,is_false_alarm",
        )
        # Only December event included; November event filtered out
        self.assertEqual(len(lines), 2)
        self.assertIn("QR-DEC-02", lines[1])
        self.assertNotIn("QR-NOV-20", resp.text)
        # Ensure PII columns/fields are excluded
        self.assertNotIn("phone", lines[0])
        self.assertNotIn("latitude", lines[0])

    async def test_response_times_xlsx_export_produces_valid_excel_workbook(self):
        res_events = MagicMock()
        res_events.scalars.return_value.all.return_value = [
            self.event_in_range,
            self.event_out_of_range,
        ]
        self.mock_db.execute.return_value = res_events

        async with AsyncClient(
            transport=ASGITransport(app=app), base_url="http://testserver"
        ) as client:
            resp = await client.get(
                "/api/v1/admin/reports/response-times",
                params={"format": "xlsx"},
            )

        self.assertEqual(resp.status_code, 200)
        self.assertIn(
            "application/vnd.openxmlformats-officedocument.spreadsheetml.sheet",
            resp.headers["content-type"],
        )

        wb = openpyxl.load_workbook(BytesIO(resp.content))
        ws = wb["Report"]
        rows = list(ws.iter_rows(values_only=True))
        self.assertEqual(rows[0][0], "event_id")
        self.assertEqual(rows[0][-1], "response_tier")
        self.assertEqual(len(rows), 3)
        self.assertEqual(rows[1][-1], "immediate")
        self.assertEqual(rows[2][-1], "fallback")

    async def test_users_and_devices_reports_and_role_guard(self):
        # Non-admin denied
        self.active_user["user"] = self.regular_user
        async with AsyncClient(
            transport=ASGITransport(app=app), base_url="http://testserver"
        ) as client:
            forbidden = await client.get("/api/v1/admin/reports/users")
        self.assertEqual(forbidden.status_code, 403)

        self.active_user["user"] = self.admin_user
        u1 = User(
            id=uuid.uuid4(),
            consent_given=True,
            created_at=datetime(2026, 12, 1, 8, 0, tzinfo=timezone.utc),
        )
        u2 = User(
            id=uuid.uuid4(),
            consent_given=False,
            created_at=datetime(2026, 12, 2, 10, 0, tzinfo=timezone.utc),
        )
        res_users = MagicMock()
        res_users.scalars.return_value.all.return_value = [u1, u2]
        self.mock_db.execute.return_value = res_users

        async with AsyncClient(
            transport=ASGITransport(app=app), base_url="http://testserver"
        ) as client:
            users_resp = await client.get(
                "/api/v1/admin/reports/users", params={"format": "csv"}
            )
        self.assertEqual(users_resp.status_code, 200)
        self.assertIn("2026-12-01,1,1,1", users_resp.text)
        self.assertIn("2026-12-02,1,0,2", users_resp.text)

        # Devices report
        w1 = WearableDevice(
            id=uuid.uuid4(),
            user_id=u1.id,
            token="tok-1",
            platform="wear_os",
            is_active=True,
            registered_at=datetime(2026, 12, 1, 8, 0, tzinfo=timezone.utc),
        )
        res_w = MagicMock()
        res_w.scalars.return_value.all.return_value = [w1]
        res_ev = MagicMock()
        res_ev.scalars.return_value.all.return_value = [self.event_in_range]
        self.mock_db.execute.side_effect = [res_w, res_ev]

        async with AsyncClient(
            transport=ASGITransport(app=app), base_url="http://testserver"
        ) as client:
            dev_resp = await client.get(
                "/api/v1/admin/reports/devices", params={"format": "csv"}
            )
        self.assertEqual(dev_resp.status_code, 200)
        self.assertIn("wearable,wear_os,1,1", dev_resp.text)
        self.assertIn("scanner,mobile,1,1", dev_resp.text)

    async def test_scheduled_nightly_report_task_sends_email_when_enabled(self):
        fake_session = AsyncMock()
        ev_res = MagicMock()
        ev_res.scalars.return_value.all.return_value = [self.event_in_range]
        user_res = MagicMock()
        user_res.scalars.return_value.all.return_value = [self.admin_user]
        fake_session.execute.side_effect = [ev_res, user_res]

        session_cm = MagicMock()
        session_cm.__aenter__ = AsyncMock(return_value=fake_session)
        session_cm.__aexit__ = AsyncMock(return_value=None)

        fake_settings = MagicMock(
            nightly_report_enabled=True,
            nightly_report_email="ops@goldenhour.com",
            resend_api_key="test-key",
            from_email="alerts@goldenhr.in",
        )

        with (
            patch("app.tasks.report_tasks.get_settings", return_value=fake_settings),
            patch("app.tasks.report_tasks.AsyncSessionLocal", return_value=session_cm),
            patch(
                "app.tasks.report_tasks.dispatch_nightly_report_email",
                new=AsyncMock(return_value=True),
            ) as mock_dispatch,
        ):
            result = await _run_nightly_report()

        self.assertEqual(result["status"], "sent")
        self.assertEqual(result["sos_count"], 1)
        self.assertEqual(result["new_users_count"], 1)
        mock_dispatch.assert_awaited_once()
        kwargs = mock_dispatch.await_args.kwargs
        self.assertEqual(kwargs["recipient"], "ops@goldenhour.com")
        self.assertIn(b"QR-DEC-02", kwargs["csv_bytes"])

    def test_large_dataset_10k_records_csv_performance(self):
        base_time = datetime(2026, 12, 1, 0, 0, tzinfo=timezone.utc)
        uid = uuid.uuid4()
        events = [
            ScanEvent(
                id=uuid.uuid4(),
                user_id=uid,
                qr_uid=f"QR{i:06d}",
                location_area="Metro Zone",
                device_type="mobile",
                sms_sent=True,
                whatsapp_sent=(i % 2 == 0),
                fcm_sent=True,
                email_sent=False,
                notification_suppressed=False,
                is_false_alarm=False,
                scanned_at=base_time + timedelta(seconds=i),
            )
            for i in range(10_000)
        ]

        t0 = time.perf_counter()
        df = build_sos_dataframe(events)
        resp = dataframe_to_streaming_response(df, "csv", "perf_10k")
        elapsed = time.perf_counter() - t0

        self.assertEqual(len(df), 10_000)
        self.assertEqual(resp.status_code, 200)
        self.assertLess(elapsed, 3.0)


if __name__ == "__main__":
    unittest.main()

