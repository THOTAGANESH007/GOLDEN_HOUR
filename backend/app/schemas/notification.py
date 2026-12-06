from datetime import datetime
from typing import Any, Optional
import uuid
from pydantic import BaseModel, Field

# Notification categories
CATEGORY_EMERGENCY_SOS = "emergency_sos"
CATEGORY_SAFETY_TIP = "safety_tip"
CATEGORY_APP_UPDATE = "app_update"
CATEGORY_RADAR_ALERT = "radar_alert"

VALID_CATEGORIES = {
    CATEGORY_EMERGENCY_SOS,
    CATEGORY_SAFETY_TIP,
    CATEGORY_APP_UPDATE,
    CATEGORY_RADAR_ALERT,
}


class PushNotificationRequest(BaseModel):
    title: str = Field(..., min_length=1, max_length=150, description="Push notification title")
    body: str = Field(..., min_length=1, max_length=500, description="Push notification body text")
    category: str = Field(CATEGORY_EMERGENCY_SOS, description="Category of notification")
    target_user_ids: Optional[list[str]] = Field(None, description="Optional list of target user IDs")
    fcm_tokens: Optional[list[str]] = Field(None, description="Optional direct list of FCM device tokens")
    data: Optional[dict[str, str]] = Field(default_factory=dict, description="Arbitrary custom key-value payload")
    is_data_only: bool = Field(False, description="Silent/data-only push without top notification banner")


class PushNotificationResponse(BaseModel):
    status: str
    message: str
    success_count: int
    failure_count: int
    category: str
    is_data_only: bool
    analytics_event: str = "notification_sent"
    dispatched_at: str


INBOX_TYPE_SOS_ALERT = "sos_alert"
INBOX_TYPE_SCAN_EVENT = "scan_event"
INBOX_TYPE_MEDICATION_REMINDER = "medication_reminder"
INBOX_TYPE_SYSTEM_UPDATE = "system_update"
INBOX_TYPE_PROFILE_NUDGE = "profile_nudge"


class InAppNotificationResponse(BaseModel):
    id: uuid.UUID
    user_id: uuid.UUID
    type: str
    title: str
    body: str
    data: dict[str, Any] = Field(default_factory=dict)
    read: bool
    created_at: datetime

    model_config = {"from_attributes": True}


class InAppNotificationInboxResponse(BaseModel):
    items: list[InAppNotificationResponse] = Field(default_factory=list)
    total: int
    unread_count: int
    page: int
    page_size: int
    has_more: bool

