from fastapi import APIRouter, Query

from app.presentation.api.routers.forecast_router import (
    _fetch_metno_fallback,
    _fetch_open_meteo_16_days,
    _find_coordinates,
)

router = APIRouter(prefix="/api/v1/weather", tags=["Outfit"])


def _build_outfit(
    temp: float,
    rain: int,
    occasion: str,
    next_3_days_rain: list[int],
) -> dict:
    occ = occasion.lower().strip()
    is_cold = temp < 10
    is_cool = 10 <= temp < 18
    is_rainy = rain >= 35

    if occ == "office":
        top = (
            {"slot": "Üst geyim", "name": "Yun palto", "color": "Tünd göy", "icon": "coat", "reason": "Rəsmi və isti"}
            if is_cold
            else {"slot": "Üst geyim", "name": "Bleyzer pencək", "color": "Boz / Qara", "icon": "coat", "reason": "Ofis stili"}
            if is_cool
            else {"slot": "Üst geyim", "name": "Klasik köynək", "color": "Ağ / Açıq mavi", "icon": "shirt", "reason": "Yüngül və səliqəli"}
        )
        mid = {"slot": "Orta qat", "name": "İncə trikotaj sviter", "color": "Krem", "icon": "sweater", "reason": "Temperatur dəyişimi üçün"} if temp < 16 else None
        bottom = {"slot": "Alt geyim", "name": "Klassik parça şalvar", "color": "Antrasit", "icon": "pants", "reason": "İş görüşünə uyğun"}
        shoes = {"slot": "Ayaqqabı", "name": "Dəri çəkmə", "color": "Qara", "icon": "shoes", "reason": "Su keçirməz və rəsmi"} if (is_cold or is_rainy) else {"slot": "Ayaqqabı", "name": "Klassik ayaqqabı", "color": "Qəhvəyi", "icon": "shoes", "reason": "Rahat ofis stili"}
    elif occ == "sport":
        top = (
            {"slot": "Üst geyim", "name": "Küləkkeçirməz idman gödəkçəsi", "color": "Qara / Neon", "icon": "coat", "reason": "Açıq havada qoruyur"}
            if temp < 16
            else {"slot": "Üst geyim", "name": "Nəfəsalan idman köynəyi", "color": "Göy", "icon": "shirt", "reason": "Tərlətmir"}
        )
        mid = {"slot": "Orta qat", "name": "Fleece hudi", "color": "Boz", "icon": "sweater", "reason": "İstiliyi saxlayır"} if is_cold else None
        bottom = {"slot": "Alt geyim", "name": "Termal / İdman şalvarı", "color": "Tünd boz", "icon": "pants", "reason": "Hərəkət azadlığı"}
        shoes = {"slot": "Ayaqqabı", "name": "Krossovka", "color": "Ağ / Göy", "icon": "shoes", "reason": "Yüngül və rahat"}
    elif occ == "evening":
        top = (
            {"slot": "Üst geyim", "name": "Uzun kaşmir palto", "color": "Qara", "icon": "coat", "reason": "Axşam şaxtasına qarşı"}
            if is_cold
            else {"slot": "Üst geyim", "name": "Dəri gödəkçə", "color": "Tünd qəhvəyi", "icon": "coat", "reason": "Şık axşam görünüşü"}
        )
        mid = {"slot": "Orta qat", "name": "Boğazlı sviter", "color": "Bej", "icon": "sweater", "reason": "Həm isti, həm zərif"} if temp < 17 else None
        bottom = {"slot": "Alt geyim", "name": "Tünd cins və ya chino", "color": "İndiqo", "icon": "pants", "reason": "Axşam görüşü üçün ideal"}
        shoes = {"slot": "Ayaqqabı", "name": "Chelsea çəkmə", "color": "Qara", "icon": "shoes", "reason": "Zərif və isti"}
    else:
        top = (
            {"slot": "Üst geyim", "name": "İsti puffer gödəkçə", "color": "Zeytun / Qara", "icon": "coat", "reason": "Soyuqdan tam qoruyur"}
            if is_cold
            else {"slot": "Üst geyim", "name": "Cins və ya bomber gödəkçə", "color": "Mavi", "icon": "coat", "reason": "Gündəlik rahat stil"}
            if is_cool
            else {"slot": "Üst geyim", "name": "Pambıq t-shirt", "color": "Ağ", "icon": "shirt", "reason": "İsti və sərbəst"}
        )
        mid = {"slot": "Orta qat", "name": "Kapüşonlu sviter (Hoodie)", "color": "Boz", "icon": "sweater", "reason": "Səhər/axşam sərini üçün"} if temp < 15 else None
        bottom = {"slot": "Alt geyim", "name": "Rahat cins şalvar", "color": "Mavi", "icon": "pants", "reason": "Hər günə uyğun"}
        shoes = {"slot": "Ayaqqabı", "name": "Suya davamlı sneaker", "color": "Qara / Ağ", "icon": "shoes", "reason": "Gəzinti üçün rahat"}

    items = [x for x in [top, mid, bottom, shoes] if x is not None]
    if is_rainy:
        items.append({"slot": "Aksesuar", "name": "Çətir", "color": "Qara", "icon": "umbrella", "reason": f"Yağış ehtimalı {rain}%"})
    elif is_cold:
        items.append({"slot": "Aksesuar", "name": "Şərf və əlcək", "color": "Boz", "icon": "scarf", "reason": "Temperatur 10°C-dən aşağıdır"})

    dry_3_days = all(r < 30 for r in next_3_days_rain)
    car_wash = "Əla vaxtdır (3 gün yağış yoxdur)" if dry_3_days else "Gözlə, yaxın günlərdə yağış var"
    umbrella_idx = "Mütləq götür" if is_rainy else "Lazım deyil"
    comfort_idx = "Qalın geyin (soyuqdur)" if is_cold else ("Sərindir, üst geyim götür" if is_cool else "Mülayim və rahat")

    return {
        "headline": f"{round(temp, 1)}°C üçün {occ.upper()} kombini",
        "items": items,
        "indexes": {
            "car_wash": car_wash,
            "umbrella": umbrella_idx,
            "comfort": comfort_idx,
        },
    }


@router.get("/outfit")
async def get_outfit_recommendation(
    city: str = Query(..., min_length=1),
    occasion: str = Query("casual"),
):
    resolved_name, lat, lon = await _find_coordinates(city.strip())
    try:
        days = await _fetch_open_meteo_16_days(lat, lon)
    except Exception:
        days = await _fetch_metno_fallback(lat, lon)

    today = days[0]
    avg_temp = (float(today["temp_max"]) + float(today["temp_min"])) / 2.0
    rain = int(today.get("rain_probability", 0))
    next_3_rain = [int(d.get("rain_probability", 0)) for d in days[:3]]

    result = _build_outfit(avg_temp, rain, occasion, next_3_rain)
    return {
        "city": resolved_name,
        "occasion": occasion,
        "temp_c": round(avg_temp, 1),
        "rain_probability": rain,
        **result,
    }


@router.get("/ai-stylist")
async def ask_ai_stylist(
    city: str = Query(..., min_length=1),
    question: str = Query("Bu gün nə geyinim?"),
):
    import os
    from google import genai

    api_key = os.getenv("GEMINI_API_KEY")
    if not api_key:
        return {
            "city": city,
            "answer": "GEMINI_API_KEY hələ serverdə təyin olunmayıb.",
        }

    resolved_name, lat, lon = await _find_coordinates(city.strip())
    try:
        days = await _fetch_open_meteo_16_days(lat, lon)
    except Exception:
        days = await _fetch_metno_fallback(lat, lon)

    today = days[0]
    prompt = (
        f"Sən HavaPlus tətbiqinin səmimi Azərbaycanlı geyim stilistisən. "
        f"Şəhər: {resolved_name}. "
        f"Bu gün hava: {today['condition']}, minimum {today['temp_min']}°C, "
        f"maksimum {today['temp_max']}°C, yağış ehtimalı {today['rain_probability']}%. "
        f"İstifadəçinin sualı: '{question}'. "
        f"Azərbaycan dilində qısa, konkret, praktiki 3-4 cümləlik geyim məsləhəti ver."
    )

    try:
        client = genai.Client(api_key=api_key)
        response = client.models.generate_content(
            model="gemini-2.5-flash",
            contents=prompt,
        )
        answer = (response.text or "").strip()
    except Exception as exc:
        answer = f"AI cavab verə bilmədi: {exc}"

    return {"city": resolved_name, "answer": answer}
