import time
from typing import Any


class MemoryCache:
    def __init__(self, ttl_seconds: int = 600):
        self.ttl_seconds = ttl_seconds
        self._store: dict[str, tuple[float, Any]] = {}

    def get(self, key: str) -> Any | None:
        item = self._store.get(key)
        if item is None:
            print(f"[CACHE MISS] {key} -> Open-Meteo-ya sorğu gedir")
            return None
        expires_at, value = item
        if time.time() > expires_at:
            del self._store[key]
            print(f"[CACHE EXPIRED] {key} -> yenilənir")
            return None
        print(f"[CACHE HIT] {key} -> RAM-dan anında qaytarıldı")
        return value

    def set(self, key: str, value: Any) -> None:
        self._store[key] = (time.time() + self.ttl_seconds, value)
