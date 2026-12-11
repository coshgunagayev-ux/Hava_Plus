from fastapi import FastAPI
from fastapi.middleware.cors import CORSMiddleware
from app.presentation.api.routers.favorite_router import router as favorite_router
from app.presentation.api.routers.weather_router import router as weather_router

app = FastAPI(title="HavaPlus API", version="0.1.0")

app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],
    allow_methods=["*"],
    allow_headers=["*"],
)

app.include_router(weather_router)
app.include_router(favorite_router)


@app.get("/health")
def health_check():
    return {"status": "ok"}
