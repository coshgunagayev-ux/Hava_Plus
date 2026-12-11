from app.application.clothing_advisor import ClothingAdvisor
from app.domain.entities.weather import WeatherData
from app.infrastructure.services.open_meteo_client import OpenMeteoClient


class WeatherService:
    def __init__(self, client: OpenMeteoClient | None = None):
        self.client = client or OpenMeteoClient()

    async def get_weather(self, city: str) -> tuple[WeatherData, str, list[str]]:
        data = await self.client.fetch_current_weather(city.strip())
        condition = self._map_weather_code(data.weather_code)
        advice = ClothingAdvisor.build_advice(data)
        return data, condition, advice

    @staticmethod
    def _map_weather_code(code: int) -> str:
        if code == 0:
            return "Açıq səma"
        if code in (1, 2, 3):
            return "Buludlu"
        if code in (45, 48):
            return "Dumanlı"
        if 51 <= code <= 67 or 80 <= code <= 82:
            return "Yağışlı"
        if 71 <= code <= 77 or 85 <= code <= 86:
            return "Qarlı"
        if code >= 95:
            return "Şimşəkli"
        return "Dəyişkən"
