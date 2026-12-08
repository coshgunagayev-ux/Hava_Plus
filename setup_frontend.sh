#!/bin/zsh
set -e

mkdir -p weather_app_frontend
cd weather_app_frontend

mkdir -p lib/core/errors/{failures,exceptions} \
         lib/core/{network,utils,theme,injection}

mkdir -p lib/features/weather/data/{datasources,models,repositories} \
         lib/features/weather/domain/{entities,repositories,usecases} \
         lib/features/weather/presentation/{managers,pages,widgets} \
         lib/features/weather/injection

mkdir -p lib/features/favorites/data/{datasources,models,repositories} \
         lib/features/favorites/domain/{entities,repositories,usecases} \
         lib/features/favorites/presentation/{managers,pages,widgets} \
         lib/features/favorites/injection

mkdir -p assets/{images,icons,fonts}

touch lib/core/errors/failures/{failure,server_failure,cache_failure,network_failure}.dart \
      lib/core/errors/exceptions/{server_exception,cache_exception,network_exception}.dart \
      lib/core/network/network_info.dart \
      lib/core/utils/{constants,usecase}.dart \
      lib/core/theme/{app_colors,app_text_styles,app_theme}.dart \
      lib/core/injection/injection_container.dart

touch lib/features/weather/data/datasources/weather_{remote,local}_data_source.dart \
      lib/features/weather/data/models/{weather,forecast}_model.dart \
      lib/features/weather/data/repositories/weather_repository_impl.dart \
      lib/features/weather/domain/entities/{weather,city,forecast}.dart \
      lib/features/weather/domain/repositories/weather_repository.dart \
      lib/features/weather/domain/usecases/{get_current_weather,get_forecast,search_city}_usecase.dart \
      lib/features/weather/presentation/managers/weather_{bloc,event,state}.dart \
      lib/features/weather/presentation/pages/{home,weather_details,search_city}_page.dart \
      lib/features/weather/presentation/widgets/{weather_card,forecast_item,city_search_bar}.dart \
      lib/features/weather/injection/weather_injection.dart

touch lib/features/favorites/data/datasources/favorites_local_data_source.dart \
      lib/features/favorites/data/models/favorite_city_model.dart \
      lib/features/favorites/data/repositories/favorites_repository_impl.dart \
      lib/features/favorites/domain/entities/favorite_city.dart \
      lib/features/favorites/domain/repositories/favorites_repository.dart \
      lib/features/favorites/domain/usecases/{add_favorite_city,remove_favorite_city,get_favorite_cities}_usecase.dart \
      lib/features/favorites/presentation/managers/favorites_{bloc,event,state}.dart \
      lib/features/favorites/presentation/pages/favorites_page.dart \
      lib/features/favorites/presentation/widgets/favorite_city_item.dart \
      lib/features/favorites/injection/favorites_injection.dart

touch lib/{app,main}.dart

echo "✅ Flutter Weather App Clean Architecture strukturu uğurla yaradıldı!"
