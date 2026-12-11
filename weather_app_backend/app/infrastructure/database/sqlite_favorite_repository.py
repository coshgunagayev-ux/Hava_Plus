import sqlite3
from pathlib import Path


class SqliteFavoriteRepository:
    def __init__(self, db_path: str = "hava_plus.db"):
        self.db_path = Path(db_path)
        self._init_table()

    def _connect(self) -> sqlite3.Connection:
        return sqlite3.connect(self.db_path)

    def _init_table(self) -> None:
        with self._connect() as conn:
            conn.execute(
                """
                CREATE TABLE IF NOT EXISTS favorites (
                    id INTEGER PRIMARY KEY AUTOINCREMENT,
                    city TEXT UNIQUE NOT NULL
                )
                """
            )

    def list_all(self) -> list[str]:
        with self._connect() as conn:
            rows = conn.execute("SELECT city FROM favorites ORDER BY id DESC").fetchall()
        return [row[0] for row in rows]

    def add(self, city: str) -> list[str]:
        clean_city = city.strip()
        if clean_city:
            with self._connect() as conn:
                conn.execute("INSERT OR IGNORE INTO favorites (city) VALUES (?)", (clean_city,))
        return self.list_all()

    def remove(self, city: str) -> list[str]:
        with self._connect() as conn:
            conn.execute("DELETE FROM favorites WHERE LOWER(city) = LOWER(?)", (city.strip(),))
        return self.list_all()
