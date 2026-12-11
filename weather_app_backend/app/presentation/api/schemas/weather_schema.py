from pydantic import BaseModel


class WeatherResponse(BaseModel):
    city: str
    country: str
    temperature_c: float
    feels_like_c: float
    wind_speed_kmh: float
    condition: str
    noon_temp_c: float | None = None
    evening_temp_c: float | None = None
    rain_probability: int = 0
    advice: list[str]
