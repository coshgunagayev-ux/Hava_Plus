from fastapi import APIRouter, Query
from app.infrastructure.database.sqlite_favorite_repository import SqliteFavoriteRepository

router = APIRouter(prefix="/api/v1/favorites", tags=["Favorites"])
repo = SqliteFavoriteRepository()


@router.get("", response_model=list[str])
def list_favorites():
    return repo.list_all()


@router.post("", response_model=list[str])
def add_favorite(city: str = Query(..., min_length=1)):
    return repo.add(city)


@router.delete("", response_model=list[str])
def remove_favorite(city: str = Query(..., min_length=1)):
    return repo.remove(city)
