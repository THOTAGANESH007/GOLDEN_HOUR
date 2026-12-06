"""
models/__init__.py — import all models here so Alembic auto-detects them.
"""

from app.models.tenant import Tenant
from app.models.user import User
from app.models.profile import Profile
from app.models.emergency_contact import EmergencyContact
from app.models.contact_group import ContactGroup
from app.models.scan_event import ScanEvent
from app.models.document import Document
from app.models.wearable_device import WearableDevice
from app.models.ai_guidance_log import AiGuidanceLog
from app.models.forum_thread import ForumThread
from app.models.forum_post import ForumPost
from app.models.sos_event import SosEvent
from app.models.medication_reminder import MedicationReminder, MedicationReminderLog
from app.models.family_link import FamilyLink
from app.models.in_app_notification import InAppNotification
from app.models.admin_role import AdminRole
from app.models.admin_audit import AdminAuditLog
from app.models.admin_notification_log import AdminNotificationLog
from app.models.system_setting import SystemSetting

__all__ = [
    "Tenant",
    "User",
    "Profile",
    "EmergencyContact",
    "ContactGroup",
    "ScanEvent",
    "Document",
    "WearableDevice",
    "AiGuidanceLog",
    "ForumThread",
    "ForumPost",
    "SosEvent",
    "MedicationReminder",
    "MedicationReminderLog",
    "FamilyLink",
    "InAppNotification",
    "AdminRole",
    "AdminAuditLog",
    "AdminNotificationLog",
    "SystemSetting",
]
