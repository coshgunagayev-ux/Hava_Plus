import sqlite3
from datetime import datetime
from typing import Any

from app.presentation.api.routers.forecast_router import (
    _fetch_open_meteo_16_days,
    _find_coordinates,
)

DB_PATH = "hava_plus.db"

def _init_db() -> None:
    with sqlite3.connect(DB_PATH) as conn:
        conn.execute(
            """
            CREATE TABLE IF NOT EXISTS forecast_snapshots (
                city TEXT NOT NULL,
                forecast_date TEXT NOT NULL,
                condition TEXT NOT NULL,
                temp_max REAL NOT NULL,
                temp_min REAL NOT NULL,
                updated_at TEXT NOT NULL,
                PRIMARY KEY (city, forecast_date)
            )
            """
        )
        conn.execute(
            """
            CREATE TABLE IF NOT EXISTS forecast_changes (
                id INTEGER PRIMARY KEY AUTOINCREMENT,
                city TEXT NOT NULL,
                forecast_date TEXT NOT NULL,
                old_condition TEXT NOT NULL,
                new_condition TEXT NOT NULL,
                old_temp_max REAL NOT NULL,
                new_temp_max REAL NOT NULL,
                detected_at TEXT NOT NULL
            )
            """
        )


def _get_watched_cities() -> list[str]:
    try:
        with sqlite3.connect(DB_PATH) as conn:
            rows = conn.execute("SELECT city FROM favorites").fetchall()
            cities = [r[0] for r in rows if r and r[0]]
            return cities if cities else ["Bakı"]
    except sqlite3.OperationalError:
        return ["Bakı"]


async def check_all_favorites() -> int:
    _init_db()
    cities = _get_watched_cities()
    changes_found = 0
    now = datetime.now().isoformat()

    for city in cities:
        try:
            resolved_name, lat, lon = await _find_coordinates(city)
            days = await _fetch_open_meteo_16_days(lat, lon)
        except Exception as exc:
            print(f"[MONITOR] {city} yoxlanarkən xəta: {exc}")
            continue

        with sqlite3.connect(DB_PATH) as conn:
            for day in days:
                f_date = day["date"]
                new_cond = day["condition"]
                new_max = float(day["temp_max"])
                new_min = float(day["temp_min"])

                row = conn.execute(
                    "SELECT condition, temp_max FROM forecast_snapshots WHERE city = ? AND forecast_date = ?",
                    (resolved_name, f_date),
                ).fetchone()

                if row is not None:
                    old_cond, old_max = row[0], float(row[1])
                    cond_changed = old_cond != new_cond
                    temp_jumped = abs(new_max - old_max) >= 2.0

                    if cond_changed or temp_jumped:
                        conn.execute(
                            """
                            INSERT INTO forecast_changes
                            (city, forecast_date, old_condition, new_condition, old_temp_max, new_temp_max, detected_at)
                            VALUES (?, ?, ?, ?, ?, ?, ?)
                            """,
                            (resolved_name, f_date, old_cond, new_cond, old_max, new_max, now),
                        )
                        changes_found += 1
                        print(
                            f"[MONITOR] Dəyişiklik! {resolved_name} ({f_date}): "
                            f"{old_cond} {old_max}°C -> {new_cond} {new_max}°C"
                        )

                conn.execute(
                    """
                    INSERT INTO forecast_snapshots
                    (city, forecast_date, condition, temp_max, temp_min, updated_at)
                    VALUES (?, ?, ?, ?, ?, ?)
                    ON CONFLICT(city, forecast_date) DO UPDATE SET
                        condition = excluded.condition,
                        temp_max = excluded.temp_max,
                        temp_min = excluded.temp_min,
                        updated_at = excluded.updated_at
                    """,
                    (resolved_name, f_date, new_cond, new_max, new_min, now),
                )

    print(f"[MONITOR] Yoxlama bitdi ({len(cities)} şəhər, {changes_found} dəyişiklik).")
    return changes_found


def get_recent_changes(limit: int = 20) -> list[dict[str, Any]]:
    _init_db()
    with sqlite3.connect(DB_PATH) as conn:
        conn.row_factory = sqlite3.Row
        rows = conn.execute(
            """
            SELECT city, forecast_date, old_condition, new_condition,
                   old_temp_max, new_temp_max, detected_at
            FROM forecast_changes
            ORDER BY id DESC
            LIMIT ?
            """,
            (limit,),
        ).fetchall()
    return [dict(r) for r in rows]
