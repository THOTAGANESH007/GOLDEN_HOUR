"""
Feature flag & dynamic system setting lookup helpers.
"""
from typing import Any

from sqlalchemy import select
from sqlalchemy.ext.asyncio import AsyncSession

from app.models.system_setting import SystemSetting

DEFAULT_FLAG_VALUES: dict[str, tuple[str, str]] = {
    "MAINTENANCE_MODE": ("false", "bool"),
    "MAX_CONTACTS": ("5", "int"),
    "ENABLE_AI_ASSIST": ("true", "bool"),
    "ENABLE_LOCATION_SHARING": ("true", "bool"),
}

_TRUTHY = {"1", "true", "yes", "on"}
_FALSY = {"0", "false", "no", "off"}


def parse_typed_value(raw_value: str, value_type: str) -> Any:
    """Convert stored string value into its declared Python type."""
    normalized_type = (value_type or "string").strip().lower()
    text = str(raw_value).strip()
    if normalized_type == "bool":
        lowered = text.lower()
        if lowered in _TRUTHY:
            return True
        if lowered in _FALSY:
            return False
        raise ValueError(f"Invalid boolean setting value: '{raw_value}'")
    if normalized_type == "int":
        return int(text)
    return str(raw_value)


async def get_setting_value(
    db: AsyncSession | None,
    key: str,
    default: Any = None,
) -> Any:
    """Fetch a setting from DB and parse it cleanly; fall back to default if unset."""
    normalized_key = key.strip().upper()
    if db is not None:
        try:
            res = await db.execute(
                select(SystemSetting).where(SystemSetting.key == normalized_key)
            )
            row = res.scalar_one_or_none()
            if row is not None:
                return parse_typed_value(row.value, row.value_type)
        except Exception:
            pass

    if normalized_key in DEFAULT_FLAG_VALUES and default is None:
        raw, val_type = DEFAULT_FLAG_VALUES[normalized_key]
        return parse_typed_value(raw, val_type)
    return default


async def is_feature_enabled(
    db: AsyncSession | None,
    key: str,
    default: bool = False,
) -> bool:
    """Check whether a boolean feature flag is active."""
    normalized_key = key.strip().upper()
    if normalized_key in DEFAULT_FLAG_VALUES:
        raw, val_type = DEFAULT_FLAG_VALUES[normalized_key]
        fallback = parse_typed_value(raw, val_type) if val_type == "bool" else default
    else:
        fallback = default

    val = await get_setting_value(db, normalized_key, default=fallback)
    if isinstance(val, bool):
        return val
    if isinstance(val, str):
        return val.strip().lower() in _TRUTHY
    return bool(val)


async def get_int_setting(
    db: AsyncSession | None,
    key: str,
    default: int = 0,
) -> int:
    """Fetch an integer setting cleanly."""
    val = await get_setting_value(db, key, default=default)
    try:
        return int(val)
    except (TypeError, ValueError):
        return default
