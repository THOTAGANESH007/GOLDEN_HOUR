from pydantic import BaseModel, Field


class TopScannedQrItem(BaseModel):
    qr_uid: str
    scan_count: int


class AnalyticsOverviewResponse(BaseModel):
    total_users: int
    active_users: int
    new_registrations_7d: int
    sos_today: int
    active_qrs: int
    total_scans_30d: int
    top_scanned_qrs: list[TopScannedQrItem] = Field(default_factory=list)
    cached: bool = False


class DailyCountPoint(BaseModel):
    date: str
    count: int


class SosStatsResponse(BaseModel):
    days: int
    total_sos: int
    series: list[DailyCountPoint] = Field(default_factory=list)
    cached: bool = False


class UserAnalyticsResponse(BaseModel):
    days: int
    total_users: int
    active_users: int
    new_in_period: int
    series: list[DailyCountPoint] = Field(default_factory=list)
    cached: bool = False


class HeatmapPoint(BaseModel):
    latitude: float
    longitude: float
    weight: int
    location_area: str | None = None


class ScanHeatmapResponse(BaseModel):
    days: int
    total_points: int
    points: list[HeatmapPoint] = Field(default_factory=list)
    cached: bool = False
