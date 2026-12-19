"""
Unit tests for Profile Completion Nudges & Periodic Staleness Checks (Phase 18):
- Identifies incomplete profiles (score < 80%) and sends push + in-app notification
- Enforces 7-day cooldown period via profile.last_nudge_at
- Detects 90-day stale profiles & 30-day inactive users
- Verifies Celery Beat daily-profile-nudges schedule registration
"""
from datetime import date, datetime, timedelta, timezone
import unittest
from unittest.mock import AsyncMock, MagicMock, patch
import uuid

from app.models.in_app_notification import InAppNotification
from app.models.profile import Profile
from app.models.user import User
from app.tasks.celery_app import celery_app
from app.tasks.nudge_tasks import evaluate_and_send_nudges


class _FakeResult:
    def __init__(self, rows):
        self._rows = rows

    def all(self):
        return self._rows


class TestProfileNudgeTasks(unittest.IsolatedAsyncioTestCase):
    def setUp(self):
        self.now = datetime(2026, 12, 6, 9, 0, tzinfo=timezone.utc)
        self.mock_db = AsyncMock()
        self.mock_db.commit = AsyncMock()
        self.added = []
        self.mock_db.add = MagicMock(side_effect=lambda obj: self.added.append(obj))

    def _complete_profile(self, user_id: uuid.UUID, **overrides) -> Profile:
        defaults = dict(
            id=uuid.uuid4(),
            user_id=user_id,
            qr_uid="NDG12345",
            blood_group="O+",
            full_name="Asha Rao",
            date_of_birth=date(1990, 6, 1),
            gender="Female",
            allergies=["None"],
            chronic_conditions=["None"],
            medications=[{"name": "VitD", "dosage": "1000IU", "frequency": "Daily"}],
            created_at=self.now - timedelta(days=120),
            updated_at=self.now - timedelta(days=10),
            last_nudge_at=None,
        )
        defaults.update(overrides)
        return Profile(**defaults)

    async def test_nudge_task_identifies_incomplete_profiles(self):
        uid = uuid.uuid4()
        user = User(
            id=uid,
            phone="+919876543210",
            fcm_token="fcm-tok-1",
            created_at=self.now - timedelta(days=2),
            updated_at=self.now - timedelta(days=1),
        )
        # Only 2 of 8 fields filled -> 25% (< 80%)
        incomplete_profile = Profile(
            id=uuid.uuid4(),
            user_id=uid,
            blood_group="B+",
            full_name="Rohan",
            created_at=self.now - timedelta(days=2),
            updated_at=self.now - timedelta(days=1),
            last_nudge_at=None,
        )

        self.mock_db.execute.side_effect = [
            _FakeResult([(incomplete_profile, user)]),
            _FakeResult([]),  # 0 emergency contacts
        ]

        with patch(
            "app.tasks.nudge_tasks.send_enhanced_push",
            new=AsyncMock(return_value=(1, 0)),
        ) as mock_push:
            summary = await evaluate_and_send_nudges(self.mock_db, now=self.now)

        self.assertEqual(summary["nudges_sent"], 1)
        self.assertEqual(summary["incomplete_profile"], 1)
        self.assertEqual(incomplete_profile.last_nudge_at, self.now)
        mock_push.assert_awaited_once()
        self.assertEqual(
            mock_push.await_args.kwargs["custom_data"]["route"],
            "/profile/edit",
        )
        inbox_items = [o for o in self.added if isinstance(o, InAppNotification)]
        self.assertEqual(len(inbox_items), 1)
        self.assertEqual(inbox_items[0].type, "profile_nudge")

    async def test_nudge_respects_seven_day_cooldown(self):
        uid = uuid.uuid4()
        user = User(
            id=uid,
            phone="+919876543210",
            fcm_token="fcm-tok-2",
            created_at=self.now - timedelta(days=20),
            updated_at=self.now - timedelta(days=1),
        )
        # Incomplete profile nudged 3 days ago -> must be skipped
        recent_nudge_profile = Profile(
            id=uuid.uuid4(),
            user_id=uid,
            blood_group="A+",
            last_nudge_at=self.now - timedelta(days=3),
            created_at=self.now - timedelta(days=20),
            updated_at=self.now - timedelta(days=5),
        )

        self.mock_db.execute.side_effect = [
            _FakeResult([(recent_nudge_profile, user)]),
            _FakeResult([]),
        ]

        with patch(
            "app.tasks.nudge_tasks.send_enhanced_push",
            new=AsyncMock(return_value=(1, 0)),
        ) as mock_push:
            summary = await evaluate_and_send_nudges(self.mock_db, now=self.now)

        self.assertEqual(summary["nudges_sent"], 0)
        mock_push.assert_not_called()

    async def test_staleness_and_inactivity_checks_and_beat_schedule(self):
        # Complete profile not updated in 95 days -> triggers "Is your info up to date?"
        uid_stale = uuid.uuid4()
        user_stale = User(
            id=uid_stale,
            phone="+919900001111",
            fcm_token="fcm-stale",
            created_at=self.now - timedelta(days=120),
            updated_at=self.now - timedelta(days=5),
        )
        stale_profile = self._complete_profile(
            uid_stale,
            updated_at=self.now - timedelta(days=95),
        )

        # Fresh profile but user hasn't opened app in 35 days -> triggers re-engagement
        uid_inactive = uuid.uuid4()
        user_inactive = User(
            id=uid_inactive,
            phone="+919900002222",
            fcm_token="fcm-inactive",
            created_at=self.now - timedelta(days=60),
            updated_at=self.now - timedelta(days=35),
        )
        fresh_profile = self._complete_profile(
            uid_inactive,
            updated_at=self.now - timedelta(days=10),
        )

        self.mock_db.execute.side_effect = [
            _FakeResult([(stale_profile, user_stale), (fresh_profile, user_inactive)]),
            _FakeResult([(uid_stale, 1), (uid_inactive, 1)]),
        ]

        with patch(
            "app.tasks.nudge_tasks.send_enhanced_push",
            new=AsyncMock(return_value=(1, 0)),
        ) as mock_push:
            summary = await evaluate_and_send_nudges(self.mock_db, now=self.now)

        self.assertEqual(summary["nudges_sent"], 2)
        self.assertEqual(summary["stale_profile"], 1)
        self.assertEqual(summary["inactive_reengagement"], 1)
        titles = [c.kwargs["title"] for c in mock_push.await_args_list]
        self.assertIn("Is your info up to date?", titles)
        self.assertIn("Keep your Emergency ID ready", titles)

        # Verify Celery Beat schedule contains daily-profile-nudges
        beat = celery_app.conf.beat_schedule
        self.assertIn("daily-profile-nudges", beat)
        self.assertEqual(
            beat["daily-profile-nudges"]["task"],
            "app.tasks.nudge_tasks.send_daily_profile_nudges",
        )


def test_beat_schedule_runs_in_india_time():
    """Nudges fire at 9:00 AM IST and the admin report at 10:00 PM IST."""
    from datetime import datetime
    from zoneinfo import ZoneInfo

    conf = celery_app.conf
    assert conf.timezone == "Asia/Kolkata"
    nudges = conf.beat_schedule["daily-profile-nudges"]["schedule"]
    report = conf.beat_schedule["nightly-admin-report"]["schedule"]
    assert (nudges.hour, nudges.minute) == ({9}, {0})
    assert (report.hour, report.minute) == ({22}, {0})

    # 08:59 IST -> nudges due in one minute (i.e. 03:30 UTC, not 09:00 UTC).
    ist = ZoneInfo("Asia/Kolkata")
    nudges = nudges.__class__(hour=9, minute=0, app=celery_app)
    just_before = datetime(2026, 12, 20, 8, 59, tzinfo=ist)
    last_run = datetime(2026, 12, 19, 9, 0, tzinfo=ist)
    nudges.nowfun = lambda: just_before
    is_due, next_in = nudges.is_due(last_run)
    assert not is_due
    assert 0 < next_in <= 60
