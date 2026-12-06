"""
Nearby Emergency Services, Blood Banks & Pharmacies API endpoints (Phase 13):
- GET /api/v1/nearby/emergency-centers?lat=&lon=&radius=
- GET /api/v1/nearby/blood-banks?lat=&lon=&radius=
- GET /api/v1/nearby/pharmacies?lat=&lon=&radius=
"""
from fastapi import APIRouter, Depends, Query

from app.middleware.auth_middleware import get_current_user
from app.models.user import User
from app.schemas.nearby import NearbyPlacesResponse
from app.services import nearby_service

router = APIRouter(prefix="/nearby", tags=["Nearby Emergency Finder"])


@router.get("/emergency-centers", response_model=NearbyPlacesResponse)
async def get_nearby_emergency_centers(
    lat: float = Query(..., ge=-90.0, le=90.0),
    lon: float = Query(..., ge=-180.0, le=180.0),
    radius: int = Query(default=5000, ge=500, le=50000),
    current_user: User = Depends(get_current_user),
):
    return await nearby_service.find_nearby_places(
        category="emergency_centers",
        lat=lat,
        lon=lon,
        radius_meters=radius,
    )


@router.get("/blood-banks", response_model=NearbyPlacesResponse)
async def get_nearby_blood_banks(
    lat: float = Query(..., ge=-90.0, le=90.0),
    lon: float = Query(..., ge=-180.0, le=180.0),
    radius: int = Query(default=5000, ge=500, le=50000),
    current_user: User = Depends(get_current_user),
):
    return await nearby_service.find_nearby_places(
        category="blood_banks",
        lat=lat,
        lon=lon,
        radius_meters=radius,
    )


@router.get("/pharmacies", response_model=NearbyPlacesResponse)
async def get_nearby_pharmacies(
    lat: float = Query(..., ge=-90.0, le=90.0),
    lon: float = Query(..., ge=-180.0, le=180.0),
    radius: int = Query(default=5000, ge=500, le=50000),
    current_user: User = Depends(get_current_user),
):
    return await nearby_service.find_nearby_places(
        category="pharmacies",
        lat=lat,
        lon=lon,
        radius_meters=radius,
    )
