import time
from datetime import datetime
from typing import Any

import httpx
from fastapi import APIRouter, HTTPException, Query

router = APIRouter(prefix="/api/v1/weather", tags=["Forecast"])

USER_AGENT = "HavaPlus/1.0 (https://hava-plus.onrender.com)"
_CACHE_TTL = 600
_FORECAST_CACHE: dict[str, tuple[float, dict[str, Any]]] = {}


def _wmo_to_text(code: int) -> str:
    if code == 0:
        return "Açıq səma"
    if code in (1, 2, 3):
        return "Buludlu"
    if code in (45, 48):
        return "Dumanlı"
    if code in (51, 53, 55, 61, 63, 65, 80, 81, 82):
        return "Yağışlı"
    if code in (71, 73, 75, 77, 85, 86):
        return "Qarlı"
    if code in (95, 96, 99):
        return "Şimşəkli"
    return "Dəyişkən"


async def _find_coordinates(city: str) -> tuple[str, float, float]:
    url = "https://geocoding-api.open-meteo.com/v1/search"
    params = {"name": city, "count": 5, "language": "en", "format": "json"}
    async with httpx.AsyncClient(timeout=4.0) as client:
        res = await client.get(url, params=params)
        res.raise_for_status()
        results = res.json().get("results") or []

    az_match = next((r for r in results if r.get("country_code") == "AZ"), None)
    best = az_match or (results[0] if results else None)
    if not best:
        raise HTTPException(status_code=404, detail=f"'{city}' bölgəsi tapılmadı.")
    return best["name"], float(best["latitude"]), float(best["longitude"])


async def _fetch_open_meteo_16_days(lat: float, lon: float) -> list[dict[str, Any]]:
    url = "https://api.open-meteo.com/v1/forecast"
    params = {
        "latitude": lat,
        "longitude": lon,
        "daily": "weather_code,temperature_2m_max,temperature_2m_min,precipitation_probability_max",
        "timezone": "Asia/Baku",
        "forecast_days": 16,
    }
    async with httpx.AsyncClient(timeout=4.0) as client:
        res = await client.get(url, params=params)
        res.raise_for_status()
        daily = res.json()["daily"]

    days = []
    dates = daily["time"]
    max_temps = daily["temperature_2m_max"]
    min_temps = daily["temperature_2m_min"]
    rain_probs = daily.get("precipitation_probability_max", [0] * len(dates))
    codes = daily.get("weather_code", [0] * len(dates))

    for i in range(len(dates)):
        code = int(codes[i] or 0)
        days.append(
            {
                "date": dates[i],
                "temp_max": round(float(max_temps[i]), 1),
                "temp_min": round(float(min_temps[i]), 1),
                "rain_probability": int(rain_probs[i] or 0),
                "weather_code": code,
                "condition": _wmo_to_text(code),
            }
        )
    return days


async def _fetch_metno_fallback(lat: float, lon: float) -> list[dict[str, Any]]:
    url = f"https://api.met.no/weatherapi/locationforecast/2.0/compact?lat={lat:.4f}&lon={lon:.4f}"
    headers = {"User-Agent": USER_AGENT}
    async with httpx.AsyncClient(timeout=5.0, headers=headers) as client:
        res = await client.get(url)
        res.raise_for_status()
        series = res.json()["properties"]["timeseries"]

    grouped: dict[str, list[float]] = {}
    for item in series:
        date_str = item["time"][:10]
        temp = item["data"]["instant"]["details"]["air_temperature"]
        grouped.setdefault(date_str, []).append(float(temp))

    days = []
    for date_str in sorted(grouped.keys())[:10]:
        temps = grouped[date_str]
        days.append(
            {
                "date": date_str,
                "temp_max": round(max(temps), 1),
                "temp_min": round(min(temps), 1),
                "rain_probability": 0,
                "weather_code": 2,
                "condition": "Dəyişkən",
            }
        )
    return days


async def get_cached_city_forecast(city: str) -> tuple[str, str, list[dict[str, Any]]]:
    key = city.strip().lower()
    now = time.monotonic()
    cached = _FORECAST_CACHE.get(key)
    if cached and (now - cached[0]) < _CACHE_TTL:
        payload = cached[1]
        return payload["city"], payload["source"], payload["days"]

    resolved_name, lat, lon = await _find_coordinates(city.strip())
    source = "open-meteo"
    try:
        days = await _fetch_open_meteo_16_days(lat, lon)
    except Exception:
        try:
            source = "met.no"
            days = await _fetch_metno_fallback(lat, lon)
        except Exception as exc:
            raise HTTPException(
                status_code=502,
                detail="Hava proqnozu mənbələrinə qoşulmaq mümkün olmadı.",
            ) from exc

    _FORECAST_CACHE[key] = (now, {"city": resolved_name, "source": source, "days": days})
    return resolved_name, source, days


@router.get("/forecast")
async def get_multi_day_forecast(city: str = Query(..., min_length=1)):
    resolved_name, source, days = await get_cached_city_forecast(city)
    return {
        "city": resolved_name,
        "days_count": len(days),
        "source": source,
        "updated_at": datetime.now().isoformat(),
        "forecast": days,
    }


@router.get("/changes")
async def list_forecast_changes():
    from app.infrastructure.services.forecast_monitor import get_recent_changes

    return {"changes": get_recent_changes()}


@router.post("/changes/check")
async def run_forecast_check_now():
    from app.infrastructure.services.forecast_monitor import check_all_favorites

    found = await check_all_favorites()
    return {"checked": True, "changes_found": found}
