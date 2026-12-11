import httpx
from app.core.azerbaijan_regions import find_azerbaijan_region
from app.domain.entities.weather import WeatherData
from app.domain.exceptions import CityNotFoundError, WeatherServiceError


class OpenMeteoClient:
    GEO_URL = "https://geocoding-api.open-meteo.com/v1/search"
    WEATHER_URL = "https://api.open-meteo.com/v1/forecast"

    async def fetch_current_weather(self, city: str) -> WeatherData:
        async with httpx.AsyncClient(timeout=10.0) as client:
            local_region = find_azerbaijan_region(city)
            if local_region:
                lat, lon = local_region.lat, local_region.lon
                city_name, country = local_region.name, "Azərbaycan"
            else:
                geo_res = await client.get(
                    self.GEO_URL,
                    params={"name": city, "count": 1, "language": "en", "format": "json"},
                )
                if geo_res.status_code != 200:
                    raise WeatherServiceError("Geocoding service unavailable")
                results = geo_res.json().get("results")
                if not results:
                    raise CityNotFoundError(f"City not found: {city}")
                loc = results[0]
                lat, lon = loc["latitude"], loc["longitude"]
                city_name, country = loc["name"], loc.get("country", "")

            weather_res = await client.get(
                self.WEATHER_URL,
                params={
                    "latitude": lat,
                    "longitude": lon,
                    "current": "temperature_2m,apparent_temperature,wind_speed_10m,weather_code",
                    "hourly": "temperature_2m,precipitation_probability",
                    "timezone": "auto",
                    "forecast_days": 1,
                },
            )
            if weather_res.status_code != 200:
                raise WeatherServiceError("Weather service unavailable")

            payload = weather_res.json()
            current = payload["current"]
            hourly_temps = payload.get("hourly", {}).get("temperature_2m", [])
            hourly_rain = payload.get("hourly", {}).get("precipitation_probability", [])

            noon_temp = hourly_temps[14] if len(hourly_temps) > 14 else None
            evening_temp = hourly_temps[20] if len(hourly_temps) > 20 else None
            max_rain = max(hourly_rain) if hourly_rain else 0

            return WeatherData(
                city=city_name,
                country=country,
                temperature_c=current["temperature_2m"],
                feels_like_c=current["apparent_temperature"],
                wind_speed_kmh=current["wind_speed_10m"],
                weather_code=current["weather_code"],
                noon_temp_c=noon_temp,
                evening_temp_c=evening_temp,
                rain_probability=int(max_rain),
            )
