import base64
import logging
import os
from fastapi import APIRouter, Query
from google import genai
from google.genai import types

from app.presentation.api.routers.forecast_router import get_cached_city_forecast

router = APIRouter(prefix="/api/v1/weather", tags=["Outfit"])
logger = logging.getLogger(__name__)


def _build_outfit(
    temp: float,
    rain: int,
    occasion: str,
    gender: str,
    next_3_days_rain: list[int],
) -> dict:
    occ = occasion.lower().strip()
    is_women = gender.lower().strip() == "women"
    is_cold = temp < 10
    is_cool = 10 <= temp < 18
    is_rainy = rain >= 35

    if is_women:
        if occ == "office":
            top = {"slot": "Üst geyim", "name": "Uzun yun palto" if is_cold else ("Bleyzer pencək" if is_cool else "İpək bluz"), "color": "Bej / Krem", "icon": "coat"}
            mid = {"slot": "Orta qat", "name": "Kaşmir boğazlı sviter", "color": "Ağ", "icon": "sweater"} if temp < 16 else None
            bottom = {"slot": "Alt geyim", "name": "Klassik şalvar və ya midi ətək", "color": "Qara", "icon": "pants"}
            shoes = {"slot": "Ayaqqabı", "name": "Dəri uzunboğaz çəkmə" if (is_cold or is_rainy) else "Klassik lofer", "color": "Qara", "icon": "shoes"}
        elif occ == "sport":
            top = {"slot": "Üst geyim", "name": "Küləkkeçirməz idman gödəkçəsi" if temp < 16 else "Nəfəsalan idman topu", "color": "Mavi / Ağ", "icon": "coat"}
            mid = {"slot": "Orta qat", "name": "Fleece hudi", "color": "Boz", "icon": "sweater"} if is_cold else None
            bottom = {"slot": "Alt geyim", "name": "Termal idman şalvarı / leggins", "color": "Qara", "icon": "pants"}
            shoes = {"slot": "Ayaqqabı", "name": "Qaçış krossovkası", "color": "Ağ", "icon": "shoes"}
        elif occ == "evening":
            top = {"slot": "Üst geyim", "name": "Şık kaşmir palto" if is_cold else "Dəri və ya trenç gödəkçə", "color": "Qara / Bordo", "icon": "coat"}
            mid = {"slot": "Orta qat", "name": "Zərif trikotaj kofta", "color": "Krem", "icon": "sweater"} if temp < 17 else None
            bottom = {"slot": "Alt geyim", "name": "Zərif şalvar və ya don", "color": "Qara", "icon": "pants"}
            shoes = {"slot": "Ayaqqabı", "name": "Dəri botilyon", "color": "Qara", "icon": "shoes"}
        else:
            top = {"slot": "Üst geyim", "name": "İsti puffer gödəkçə" if is_cold else ("Trençkot" if is_cool else "Yüngül köynək"), "color": "Krem / Zeytun", "icon": "coat"}
            mid = {"slot": "Orta qat", "name": "Yumşaq sviter", "color": "Açıq boz", "icon": "sweater"} if temp < 15 else None
            bottom = {"slot": "Alt geyim", "name": "Rahat cins şalvar", "color": "Mavi", "icon": "pants"}
            shoes = {"slot": "Ayaqqabı", "name": "Suya davamlı sneaker / bot", "color": "Ağ / Bej", "icon": "shoes"}
    else:
        if occ == "office":
            top = {"slot": "Üst geyim", "name": "Yun palto" if is_cold else ("Bleyzer pencək" if is_cool else "Klasik köynək"), "color": "Tünd göy", "icon": "coat"}
            mid = {"slot": "Orta qat", "name": "İncə trikotaj sviter", "color": "Krem", "icon": "sweater"} if temp < 16 else None
            bottom = {"slot": "Alt geyim", "name": "Klassik parça şalvar", "color": "Antrasit", "icon": "pants"}
            shoes = {"slot": "Ayaqqabı", "name": "Dəri çəkmə" if (is_cold or is_rainy) else "Klassik ayaqqabı", "color": "Qara", "icon": "shoes"}
        elif occ == "sport":
            top = {"slot": "Üst geyim", "name": "Küləkkeçirməz idman gödəkçəsi" if temp < 16 else "Nəfəsalan idman köynəyi", "color": "Qara / Göy", "icon": "coat"}
            mid = {"slot": "Orta qat", "name": "Fleece hudi", "color": "Boz", "icon": "sweater"} if is_cold else None
            bottom = {"slot": "Alt geyim", "name": "Termal idman şalvarı", "color": "Tünd boz", "icon": "pants"}
            shoes = {"slot": "Ayaqqabı", "name": "Krossovka", "color": "Ağ / Göy", "icon": "shoes"}
        elif occ == "evening":
            top = {"slot": "Üst geyim", "name": "Uzun kaşmir palto" if is_cold else "Dəri gödəkçə", "color": "Qara", "icon": "coat"}
            mid = {"slot": "Orta qat", "name": "Boğazlı sviter", "color": "Bej", "icon": "sweater"} if temp < 17 else None
            bottom = {"slot": "Alt geyim", "name": "Tünd cins və ya chino", "color": "İndiqo", "icon": "pants"}
            shoes = {"slot": "Ayaqqabı", "name": "Chelsea çəkmə", "color": "Qara", "icon": "shoes"}
        else:
            top = {"slot": "Üst geyim", "name": "İsti puffer gödəkçə" if is_cold else ("Cins / bomber gödəkçə" if is_cool else "Pambıq t-shirt"), "color": "Zeytun / Qara", "icon": "coat"}
            mid = {"slot": "Orta qat", "name": "Kapüşonlu sviter (Hoodie)", "color": "Boz", "icon": "sweater"} if temp < 15 else None
            bottom = {"slot": "Alt geyim", "name": "Rahat cins şalvar", "color": "Mavi", "icon": "pants"}
            shoes = {"slot": "Ayaqqabı", "name": "Suya davamlı sneaker", "color": "Qara / Ağ", "icon": "shoes"}

    items = [x for x in [top, mid, bottom, shoes] if x is not None]
    if is_rainy:
        items.append({"slot": "Aksesuar", "name": "Çətir", "color": "Qara", "icon": "umbrella"})
    elif is_cold:
        items.append({"slot": "Aksesuar", "name": "Şərf və əlcək", "color": "Boz", "icon": "scarf"})

    dry_3_days = all(r < 30 for r in next_3_days_rain)
    car_wash = "Əla vaxtdır (3 gün yağış yoxdur)" if dry_3_days else "Gözlə, yaxın günlərdə yağış var"
    umbrella_idx = "Mütləq götür" if is_rainy else "Lazım deyil"
    comfort_idx = "Qalın geyin (soyuqdur)" if is_cold else ("Sərindir, üst geyim götür" if is_cool else "Mülayim və rahat")

    return {
        "headline": f"{round(temp, 1)}°C üçün kombin",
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
    gender: str = Query("men"),
):
    resolved_name, _, days = await get_cached_city_forecast(city)
    today = days[0]
    avg_temp = (float(today["temp_max"]) + float(today["temp_min"])) / 2.0
    rain = int(today.get("rain_probability", 0))
    next_3_rain = [int(d.get("rain_probability", 0)) for d in days[:3]]

    result = _build_outfit(avg_temp, rain, occasion, gender, next_3_rain)
    return {
        "city": resolved_name,
        "occasion": occasion,
        "gender": gender,
        "temp_c": round(avg_temp, 1),
        "rain_probability": rain,
        **result,
    }


@router.get("/ai-stylist")
async def ask_ai_stylist(
    city: str = Query(..., min_length=1),
    question: str = Query("Bu gün nə geyinim?"),
    gender: str = Query("men"),
    history: str = Query(""),
):
    api_key = os.getenv("GEMINI_API_KEY")
    if not api_key:
        return {"city": city, "answer": "GEMINI_API_KEY təyin olunmayıb."}

    resolved_name, _, days = await get_cached_city_forecast(city)
    today = days[0]
    who = "qadın" if gender.lower().strip() == "women" else "kişi"
    upcoming = "; ".join(f"{d['date']}: {d['condition']} ({d['temp_min']}..{d['temp_max']}°C, yağış {d['rain_probability']}%)" for d in days[:5])
    prompt = (
        f"Sən səmimi və ağıllı AI köməkçisisən. İstifadəçi ilə tam təbii danış: "
        f"sadəcə 'salam' yazsa, 'Salam! Günün necə keçir, nədə kömək edə bilərəm?' kimi təbii salamlaş (soruşulmadan 'mən yaxşıyam' demə); "
        f"'necəsən' soruşsa, onda hal-əhval tut. "
        f"Əgər 'Əvvəlki söhbət' varsa (söhbət davam edirsə), bir daha 'Salam!' yazma və təkrar 'Günün necə keçir?' soruşma — birbaşa cavaba keç. "
        f"İstifadəçi nə sual verirsə (istər hava və geyim, istərsə də tam başqa mövzu), birbaşa həmin suala dəqiq, Azərbaycan dilində cavab ver. "
        f"Yalnız sual hava, proqnoz və ya geyimlə bağlıdırsa bu canlı məlumatdan istifadə et (başqa mövzularda bu məlumatı heç qeyd etmə): "
        f"İstifadəçi={who}, Şəhər={resolved_name}, Bu gün={today['condition']} ({today['temp_min']}..{today['temp_max']}°C, yağış {today['rain_probability']}%), "
        f"Növbəti günlər={upcoming}.\n"
        + (f"Əvvəlki söhbət:\n{history}\n" if history.strip() else "") + f"İstifadəçinin mesajı: {question}"
    )

    try:
        client = genai.Client(api_key=api_key)
        response = await client.aio.models.generate_content(
            model="gemini-3.5-flash-lite",
            contents=prompt,
        )
        answer = (response.text or "").strip()
    except Exception:
        logger.exception("AI stylist sorğusu uğursuz oldu")
        answer = "AI hazırda cavab verə bilmir, bir az sonra yenidən yoxlayın."

    return {"city": resolved_name, "answer": answer}


@router.get("/ai-outfit-image")
async def generate_outfit_image(
    city: str = Query(..., min_length=1),
    occasion: str = Query("casual"),
    gender: str = Query("men"),
):
    api_key = os.getenv("GEMINI_API_KEY")
    if not api_key:
        return {"error": "GEMINI_API_KEY təyin olunmayıb."}

    resolved_name, _, days = await get_cached_city_forecast(city)
    today = days[0]
    who = "women's" if gender.lower().strip() == "women" else "men's"
    prompt = (
        f"Flat-lay fashion outfit photography on a clean dark slate background, "
        f"stylish {who} {occasion} outfit for {today['condition']} weather at "
        f"{today['temp_min']} to {today['temp_max']} degrees Celsius in {resolved_name}. "
        f"Neatly arranged jacket, sweater, pants or skirt, shoes, and accessories, studio lighting, no text."
    )

    try:
        client = genai.Client(api_key=api_key)
        response = await client.aio.models.generate_content(
            model="gemini-3.1-flash-lite-image",
            contents=prompt,
            config=types.GenerateContentConfig(response_modalities=["IMAGE"]),
        )
        candidates = response.candidates or []
        content = candidates[0].content if candidates else None
        parts = (content.parts or []) if content else []
        for part in parts:
            if part.inline_data and part.inline_data.data:
                b64 = base64.b64encode(part.inline_data.data).decode("utf-8")
                return {"city": resolved_name, "image_base64": b64}
        return {"error": "Şəkil yaradılmadı."}
    except Exception:
        logger.exception("AI şəkil sorğusu uğursuz oldu")
        return {"error": "Şəkil hazırda yaradıla bilmir."}