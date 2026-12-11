import httpx
from app.core.azerbaijan_regions import find_azerbaijan_region
from app.domain.entities.weather import WeatherData
from app.domain.exceptions import CityNotFoundError, WeatherServiceError


class OpenMeteoClient:
    GEO_URL = "https://geocoding-api.open-meteo.com/v1/search"
    WEATHER_URL = "https://api.open-meteo.com/v1/forecast"
    MET_NO_URL = "https://api.met.no/weatherapi/locationforecast/2.0/compact"

    async def fetch_current_weather(self, city: str) -> WeatherData:
        headers = {"User-Agent": "HavaPlus/1.0 (github.com/coshgunagayev-ux/Hava_Plus)"}
        async with httpx.AsyncClient(timeout=10.0, headers=headers) as client:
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
            if weather_res.status_code == 200:
                payload = weather_res.json()
                current = payload["current"]
                hourly_temps = payload.get("hourly", {}).get("temperature_2m", [])
                hourly_rain = payload.get("hourly", {}).get("precipitation_probability", [])
                return WeatherData(
                    city=city_name,
                    country=country,
                    temperature_c=current["temperature_2m"],
                    feels_like_c=current["apparent_temperature"],
                    wind_speed_kmh=current["wind_speed_10m"],
                    weather_code=current["weather_code"],
                    noon_temp_c=hourly_temps[14] if len(hourly_temps) > 14 else None,
                    evening_temp_c=hourly_temps[20] if len(hourly_temps) > 20 else None,
                    rain_probability=int(max(hourly_rain) if hourly_rain else 0),
                )

            return await self._fetch_from_met_no(client, city_name, country, lat, lon)

    async def _fetch_from_met_no(
        self, client: httpx.AsyncClient, city_name: str, country: str, lat: float, lon: float
    ) -> WeatherData:
        res = await client.get(self.MET_NO_URL, params={"lat": round(lat, 4), "lon": round(lon, 4)})
        if res.status_code != 200:
            raise WeatherServiceError("All weather providers unavailable")

        timeseries = res.json()["properties"]["timeseries"]
        now_details = timeseries[0]["data"]["instant"]["details"]
        temp = float(now_details["air_temperature"])
        wind_kmh = round(float(now_details["wind_speed"]) * 3.6, 1)
        feels_like = round(temp - (wind_kmh * 0.1), 1)

        noon_temp = float(timeseries[min(6, len(timeseries) - 1)]["data"]["instant"]["details"]["air_temperature"])
        evening_temp = float(timeseries[min(12, len(timeseries) - 1)]["data"]["instant"]["details"]["air_temperature"])

        symbol = timeseries[0]["data"].get("next_1_hours", {}).get("summary", {}).get("symbol_code", "")
        code = 61 if "rain" in symbol else (71 if "snow" in symbol else (2 if "cloud" in symbol else 0))
        rain_prob = 75 if "rain" in symbol else 10

        return WeatherData(
            city=city_name,
            country=country,
            temperature_c=temp,
            feels_like_c=feels_like,
            wind_speed_kmh=wind_kmh,
            weather_code=code,
            noon_temp_c=noon_temp,
            evening_temp_c=evening_temp,
            rain_probability=rain_prob,
        )
