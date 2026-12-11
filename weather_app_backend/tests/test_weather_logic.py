import time
from app.application.clothing_advisor import ClothingAdvisor
from app.core.azerbaijan_regions import find_azerbaijan_region
from app.domain.entities.weather import WeatherData
from app.infrastructure.cache.memory_cache import MemoryCache


def test_azerbaijan_region_lookup():
    baki_az = find_azerbaijan_region("Bakı")
    baki_en = find_azerbaijan_region("Baku")
    seki_ascii = find_azerbaijan_region("seki")

    assert baki_az is not None
    assert baki_az == baki_en
    assert seki_ascii is not None
    assert seki_ascii.name == "Şəki"


def test_clothing_advisor_cold_windy_rainy():
    sample = WeatherData(
        city="Bakı",
        country="Azərbaycan",
        temperature_c=4.0,
        feels_like_c=1.0,
        wind_speed_kmh=32.0,
        weather_code=61,
        noon_temp_c=6.0,
        evening_temp_c=0.0,
        rain_probability=80,
    )
    advice_text = " ".join(ClothingAdvisor.build_advice(sample))

    assert "papaq" in advice_text
    assert "küləkkeçirməz" in advice_text
    assert "çətir" in advice_text


def test_memory_cache_hit_and_expiry():
    cache = MemoryCache(ttl_seconds=1)
    cache.set("baki", {"temp": 10})
    assert cache.get("baki") == {"temp": 10}

    time.sleep(1.1)
    assert cache.get("baki") is None
