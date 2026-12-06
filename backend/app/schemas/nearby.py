from typing import Literal
from pydantic import BaseModel, Field


NearbyCategory = Literal["emergency_centers", "blood_banks", "pharmacies"]


class NearbyPlace(BaseModel):
    place_id: str
    name: str
    category: NearbyCategory
    address: str
    latitude: float
    longitude: float
    distance_meters: float
    phone: str | None = None
    open_now: bool | None = None
    opening_hours: str | None = None
    rating: float | None = None
    maps_url: str


class NearbyPlacesResponse(BaseModel):
    category: NearbyCategory
    latitude: float
    longitude: float
    radius_meters: int
    cached: bool = False
    source: Literal["google_places", "cache", "fallback"] = "google_places"
    places: list[NearbyPlace] = Field(default_factory=list)
