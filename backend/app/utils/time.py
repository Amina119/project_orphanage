"""Time helpers.

Rule: the database stores UTC. "Today" (for daily totals) is computed in the
business timezone, Africa/Douala (UTC+1, no daylight saving time).
"""

from datetime import date, datetime, timezone
from zoneinfo import ZoneInfo

from flask import current_app


def utcnow() -> datetime:
    """Current time as a timezone-aware UTC datetime."""
    return datetime.now(timezone.utc)


def business_tz() -> ZoneInfo:
    return ZoneInfo(current_app.config["BUSINESS_TIMEZONE"])


def as_utc(value: datetime) -> datetime:
    """SQLite returns naive datetimes; we know they are stored as UTC."""
    if value.tzinfo is None:
        return value.replace(tzinfo=timezone.utc)
    return value.astimezone(timezone.utc)


def business_date(moment: datetime | None = None) -> date:
    """The calendar date in Cameroon for a moment (default: now)."""
    moment = as_utc(moment) if moment else utcnow()
    return moment.astimezone(business_tz()).date()


def to_iso(value: datetime | None) -> str | None:
    """Serialise a datetime as ISO 8601 UTC, e.g. 2026-12-18T14:03:00Z."""
    if value is None:
        return None
    return as_utc(value).isoformat().replace("+00:00", "Z")
