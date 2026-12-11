from dataclasses import dataclass


@dataclass
class WeatherData:
    city: str
    country: str
    temperature_c: float
    feels_like_c: float
    wind_speed_kmh: float
    weather_code: int
    noon_temp_c: float | None = None
    evening_temp_c: float | None = None
    rain_probability: int = 0
