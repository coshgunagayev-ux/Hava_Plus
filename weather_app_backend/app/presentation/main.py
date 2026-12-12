from contextlib import asynccontextmanager
from datetime import datetime, timedelta

from apscheduler.schedulers.asyncio import AsyncIOScheduler
from fastapi import FastAPI
from fastapi.middleware.cors import CORSMiddleware
from fastapi.responses import HTMLResponse
from app.presentation.api.routers.favorite_router import router as favorite_router
from app.presentation.api.routers.weather_router import router as weather_router
from app.presentation.api.routers.forecast_router import router as forecast_router
from app.presentation.api.routers.outfit_router import router as outfit_router
from app.infrastructure.services.forecast_monitor import check_all_favorites


@asynccontextmanager
async def lifespan(app: FastAPI):
    scheduler = AsyncIOScheduler()
    scheduler.add_job(
        check_all_favorites,
        "interval",
        hours=6,
        next_run_time=datetime.now() + timedelta(seconds=10),
    )
    scheduler.start()
    yield
    scheduler.shutdown()


app = FastAPI(title="HavaPlus API", version="0.1.0", lifespan=lifespan)

app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],
    allow_methods=["*"],
    allow_headers=["*"],
)

app.include_router(weather_router)
app.include_router(favorite_router)
app.include_router(forecast_router)
app.include_router(outfit_router)

@app.get("/", response_class=HTMLResponse)
def home_page():
    return """<!DOCTYPE html>
<html lang="az">
<head>
  <meta charset="UTF-8" />
  <meta name="viewport" content="width=device-width, initial-scale=1.0" />
  <title>HavaPlus — Azərbaycanın Ağıllı Hava Proqnozu</title>
  <meta name="description" content="HavaPlus: Azərbaycanın bütün bölgələri üçün canlı hava proqnozu, günorta və axşam temperaturu, və ağıllı geyim tövsiyələri." />
  <style>
    body { font-family: -apple-system, BlinkMacSystemFont, sans-serif; background: linear-gradient(135deg, #0f172a, #1e3a8a); color: #f8fafc; margin: 0; min-height: 100vh; display: flex; align-items: center; justify-content: center; padding: 20px; }
    .card { background: rgba(255,255,255,0.1); backdrop-filter: blur(12px); border-radius: 20px; padding: 28px; max-width: 460px; width: 100%; box-shadow: 0 20px 40px rgba(0,0,0,0.3); }
    h1 { margin: 0 0 6px; font-size: 26px; }
    .sub { color: #cbd5e1; font-size: 14px; margin-bottom: 18px; }
    .row { display: flex; gap: 8px; margin-bottom: 16px; }
    input { flex: 1; padding: 10px 14px; border-radius: 10px; border: none; font-size: 15px; }
    button { padding: 10px 16px; border-radius: 10px; border: none; background: #38bdf8; color: #0f172a; font-weight: 700; cursor: pointer; }
    .temp { font-size: 48px; font-weight: 800; margin: 10px 0 4px; }
    .grid { display: grid; grid-template-columns: 1fr 1fr; gap: 10px; margin: 14px 0; }
    .mini { background: rgba(255,255,255,0.08); padding: 12px; border-radius: 12px; text-align: center; }
    .advice { background: rgba(56,189,248,0.16); padding: 14px; border-radius: 12px; font-size: 14px; line-height: 1.5; }
  </style>
</head>
<body>
  <div class="card">
    <h1>HavaPlus</h1>
    <div class="sub">Azərbaycanın bütün bölgələri üzrə ağıllı hava və geyim bələdçisi</div>
    <div class="row">
      <input id="city" value="Bakı" placeholder="Şəhər və ya rayon (məs: Şəki, Qax)" />
      <button onclick="loadWeather()">Axtar</button>
    </div>
    <div id="result">Yüklənir...</div>
  </div>
  <script>
    async function loadWeather() {
      const city = document.getElementById('city').value || 'Bakı';
      const box = document.getElementById('result');
      box.innerHTML = 'Yüklənir...';
      try {
        const res = await fetch('/api/v1/weather?city=' + encodeURIComponent(city));
        if (!res.ok) { box.innerHTML = 'Bölgə tapılmadı.'; return; }
        const d = await res.json();
        box.innerHTML = `
          <div><strong>${d.city}, ${d.country}</strong> • ${d.condition}</div>
          <div class="temp">${d.temperature_c}°C</div>
          <div>Hiss olunan: ${d.feels_like_c}°C • Külək: ${d.wind_speed_kmh} km/s • Yağış: ${d.rain_probability}%</div>
          <div class="grid">
            <div class="mini"><div>Günorta (14:00)</div><strong>${d.noon_temp_c ?? '-'}°C</strong></div>
            <div class="mini"><div>Axşam (20:00)</div><strong>${d.evening_temp_c ?? '-'}°C</strong></div>
          </div>
          <div class="advice"><strong>Bugün nə geyinməli?</strong><br>${d.advice.map(a => '• ' + a).join('<br>')}</div>
        `;
      } catch (e) {
        box.innerHTML = 'Serverə qoşulmaq olmadı.';
      }
    }
    loadWeather();
  </script>
</body>
</html>"""


@app.get("/health")
def health_check():
    return {"status": "ok"}
