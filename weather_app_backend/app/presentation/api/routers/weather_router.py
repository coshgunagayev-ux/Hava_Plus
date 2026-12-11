from fastapi import APIRouter, HTTPException, Query
from app.application.clothing_advisor import ClothingAdvisor
from app.application.weather_service import WeatherService
from app.core.azerbaijan_regions import list_azerbaijan_regions
from app.domain.exceptions import CityNotFoundError, WeatherServiceError
from app.presentation.api.schemas.weather_schema import WeatherResponse

router = APIRouter(prefix="/api/v1/weather", tags=["Weather"])
service = WeatherService()


@router.get("/regions", response_model=list[str])
def get_regions():
    return list_azerbaijan_regions()


@router.get("/morning-brief")
async def get_morning_brief(city: str = Query(default="Baku", min_length=1)):
    try:
        data, condition, _ = await service.get_weather(city)
        return ClothingAdvisor.build_morning_brief(data, condition)
    except CityNotFoundError as exc:
        raise HTTPException(status_code=404, detail=str(exc)) from exc
    except WeatherServiceError as exc:
        raise HTTPException(status_code=502, detail=str(exc)) from exc


@router.get("", response_model=WeatherResponse)
async def get_current_weather(city: str = Query(default="Baku", min_length=1)):
    try:
        data, condition, advice = await service.get_weather(city)
        return WeatherResponse(
            city=data.city,
            country=data.country,
            temperature_c=data.temperature_c,
            feels_like_c=data.feels_like_c,
            wind_speed_kmh=data.wind_speed_kmh,
            condition=condition,
            noon_temp_c=data.noon_temp_c,
            evening_temp_c=data.evening_temp_c,
            rain_probability=data.rain_probability,
            advice=advice,
        )
    except CityNotFoundError as exc:
        raise HTTPException(status_code=404, detail=str(exc)) from exc
    except WeatherServiceError as exc:
        raise HTTPException(status_code=502, detail=str(exc)) from exc
