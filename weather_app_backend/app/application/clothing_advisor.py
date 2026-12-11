from app.domain.entities.weather import WeatherData


class ClothingAdvisor:
    @staticmethod
    def build_advice(data: WeatherData) -> list[str]:
        advice: list[str] = []

        if data.feels_like_c <= 5:
            advice.append("Hava soyuqdur — qalın gödəkçə, şərf və papaq tax.")
        elif data.feels_like_c <= 13:
            advice.append("Hava sərindir — gödəkçə və ya isti sviter geyin.")
        elif data.feels_like_c <= 20:
            advice.append("Hava mülayimdir — yüngül üst geyimi kifayətdir.")
        else:
            advice.append("Hava istidir — yüngül, nəfəsalan geyim seç.")

        if data.evening_temp_c is not None:
            drop = round(data.temperature_c - data.evening_temp_c, 1)
            if drop >= 4:
                advice.append(f"Axşama doğru hava {drop}°C soyuyacaq — əlavə üst geyimi götür.")

        if data.wind_speed_kmh >= 25:
            advice.append(f"Külək güclüdür ({data.wind_speed_kmh} km/s) — küləkkeçirməz geyim seç.")

        if data.rain_probability >= 45:
            advice.append(f"Yağış ehtimalı yüksəkdir ({data.rain_probability}%) — çətir götür.")

        return advice

    @staticmethod
    def build_morning_brief(data: WeatherData, condition: str) -> dict[str, str]:
        advice = ClothingAdvisor.build_advice(data)
        title = f"Sabahın xeyir! {data.city}: {data.temperature_c}°C ({condition})"
        body = " ".join(advice[:2])
        return {"title": title, "body": body}
