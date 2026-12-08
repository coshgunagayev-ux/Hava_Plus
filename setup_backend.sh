#!/bin/zsh
set -e

mkdir -p weather_app_backend
cd weather_app_backend

mkdir -p app/domain/entities app/domain/repositories
mkdir -p app/application/use_cases app/application/dtos
mkdir -p app/infrastructure/database/models app/infrastructure/database/repositories
mkdir -p app/infrastructure/external_apis app/infrastructure/cache app/infrastructure/services
mkdir -p app/presentation/api/routers app/presentation/api/schemas app/presentation/api/middleware
mkdir -p app/core tests/unit tests/integration

touch app/domain/entities/{weather,city,forecast,user}.py \
      app/domain/exceptions.py \
      app/domain/repositories/{weather,city,user}_repository.py

touch app/application/use_cases/{get_current_weather,get_forecast,search_city,save_favorite_city,get_user_favorites}.py \
      app/application/dtos/{weather,city,forecast}_dto.py

touch app/infrastructure/database/models/{weather,city,user,favorite}_model.py \
      app/infrastructure/database/connection.py \
      app/infrastructure/database/repositories/sqlalchemy_{weather,city,user}_repository.py \
      app/infrastructure/external_apis/{openweathermap,weatherapi}_client.py \
      app/infrastructure/cache/redis_cache.py \
      app/infrastructure/services/email_service.py \
      app/infrastructure/config.py

touch app/presentation/api/routers/{weather,city,user,favorite}_router.py \
      app/presentation/api/schemas/{weather,city,user,forecast}_schema.py \
      app/presentation/api/middleware/{auth_middleware,error_handler}.py \
      app/presentation/main.py

touch app/core/{security,dependencies,constants}.py
touch requirements.txt .env .env.example README.md docker-compose.yml Dockerfile

touch app/__init__.py \
      app/domain/{__init__,entities/__init__,repositories/__init__}.py \
      app/application/{__init__,use_cases/__init__,dtos/__init__}.py \
      app/infrastructure/{__init__,database/__init__,database/models/__init__,database/repositories/__init__,external_apis/__init__,cache/__init__,services/__init__}.py \
      app/presentation/{__init__,api/__init__,api/routers/__init__,api/schemas/__init__,api/middleware/__init__}.py \
      app/core/__init__.py \
      tests/{__init__,unit/__init__,integration/__init__}.py

echo "✅ FastAPI Weather App Backend Clean Architecture strukturu uğurla yaradıldı!"
