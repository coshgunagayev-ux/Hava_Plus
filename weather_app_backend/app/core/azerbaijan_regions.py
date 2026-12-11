from dataclasses import dataclass


@dataclass(frozen=True)
class RegionCoord:
    name: str
    lat: float
    lon: float


AZERBAIJAN_REGIONS: dict[str, RegionCoord] = {
    "baki": RegionCoord("Bakı", 40.4093, 49.8671),
    "gence": RegionCoord("Gəncə", 40.6828, 46.3606),
    "sumqayit": RegionCoord("Sumqayıt", 40.5855, 49.6317),
    "mingecevir": RegionCoord("Mingəçevir", 40.7703, 47.0496),
    "sirvan": RegionCoord("Şirvan", 39.9378, 48.9290),
    "lenkeran": RegionCoord("Lənkəran", 38.7543, 48.8506),
    "naxcivan": RegionCoord("Naxçıvan", 39.2089, 45.4122),
    "seki": RegionCoord("Şəki", 41.1919, 47.1706),
    "yevlax": RegionCoord("Yevlax", 40.6183, 47.1501),
    "xankendi": RegionCoord("Xankəndi", 39.8153, 46.7519),
    "susa": RegionCoord("Şuşa", 39.7592, 46.7495),
    "quba": RegionCoord("Quba", 41.3611, 48.5134),
    "qusar": RegionCoord("Qusar", 41.4267, 48.4302),
    "xacmaz": RegionCoord("Xaçmaz", 41.4642, 48.8056),
    "sabran": RegionCoord("Şabran", 41.2012, 48.9857),
    "siyezen": RegionCoord("Siyəzən", 41.0761, 49.1119),
    "xizi": RegionCoord("Xızı", 40.9085, 49.0748),
    "qebele": RegionCoord("Qəbələ", 40.9814, 47.8458),
    "oguz": RegionCoord("Oğuz", 41.0713, 47.4653),
    "qax": RegionCoord("Qax", 41.4183, 46.9204),
    "zaqatala": RegionCoord("Zaqatala", 41.6316, 46.6448),
    "balaken": RegionCoord("Balakən", 41.7263, 46.4048),
    "ismayilli": RegionCoord("İsmayıllı", 40.7849, 48.1514),
    "samaxi": RegionCoord("Şamaxı", 40.6314, 48.6414),
    "agsu": RegionCoord("Ağsu", 40.5703, 48.4009),
    "qobustan": RegionCoord("Qobustan", 40.5336, 48.9282),
    "goycay": RegionCoord("Göyçay", 40.6506, 47.7422),
    "agdas": RegionCoord("Ağdaş", 40.6470, 47.4738),
    "ucar": RegionCoord("Ucar", 40.5190, 47.6542),
    "zerdab": RegionCoord("Zərdab", 40.2184, 47.7121),
    "kurdemir": RegionCoord("Kürdəmir", 40.3453, 48.1509),
    "haciqabul": RegionCoord("Hacıqabul", 40.0433, 48.9428),
    "sabirabad": RegionCoord("Sabirabad", 40.0087, 48.4770),
    "saatli": RegionCoord("Saatlı", 39.9321, 48.3689),
    "imisli": RegionCoord("İmişli", 39.8709, 48.0600),
    "beyleqan": RegionCoord("Beyləqan", 39.7756, 47.6186),
    "bilesuvar": RegionCoord("Biləsuvar", 39.4583, 48.5450),
    "celilabad": RegionCoord("Cəlilabad", 39.2096, 48.4919),
    "masalli": RegionCoord("Masallı", 39.0353, 48.6654),
    "yardimli": RegionCoord("Yardımlı", 38.9077, 48.2405),
    "lerik": RegionCoord("Lerik", 38.7739, 48.4150),
    "astara": RegionCoord("Astara", 38.4560, 48.8750),
    "neftcala": RegionCoord("Neftçala", 39.3768, 49.2470),
    "salyan": RegionCoord("Salyan", 39.5962, 48.9848),
    "berde": RegionCoord("Bərdə", 40.3758, 47.1262),
    "terter": RegionCoord("Tərtər", 40.3420, 46.9324),
    "agdam": RegionCoord("Ağdam", 39.9910, 46.9274),
    "agcabedi": RegionCoord("Ağcabədi", 40.0502, 47.4594),
    "fuzuli": RegionCoord("Füzuli", 39.6009, 47.1431),
    "cebrayil": RegionCoord("Cəbrayıl", 39.3992, 47.0260),
    "zengilan": RegionCoord("Zəngilan", 39.0837, 46.6599),
    "qubadli": RegionCoord("Qubadlı", 39.3444, 46.5818),
    "lacin": RegionCoord("Laçın", 39.6383, 46.5461),
    "kelbecer": RegionCoord("Kəlbəcər", 40.1067, 46.0383),
    "xocali": RegionCoord("Xocalı", 39.9130, 46.7903),
    "xocavend": RegionCoord("Xocavənd", 39.7915, 47.1101),
    "goranboy": RegionCoord("Goranboy", 40.6103, 46.7897),
    "goygol": RegionCoord("Göygöl", 40.5906, 46.3189),
    "samux": RegionCoord("Samux", 40.7648, 46.4087),
    "semkir": RegionCoord("Şəmkir", 40.8297, 46.0178),
    "gedebey": RegionCoord("Gədəbəy", 40.5692, 45.8123),
    "tovuz": RegionCoord("Tovuz", 40.9925, 45.6283),
    "agstafa": RegionCoord("Ağstafa", 41.1189, 45.4539),
    "qazax": RegionCoord("Qazax", 41.0925, 45.3656),
    "daskesen": RegionCoord("Daşkəsən", 40.5202, 46.0779),
    "serur": RegionCoord("Şərur", 39.5536, 44.9799),
    "babek": RegionCoord("Babək", 39.1508, 45.4434),
    "ordubad": RegionCoord("Ordubad", 38.9096, 46.0227),
    "culfa": RegionCoord("Culfa", 38.9558, 45.6308),
    "sahbuz": RegionCoord("Şahbuz", 39.4072, 45.5739),
    "kengerli": RegionCoord("Kəngərli", 39.3872, 45.1640),
    "sederek": RegionCoord("Sədərək", 39.7142, 44.8842),
}

ALIASES: dict[str, str] = {
    "baku": "baki",
    "ganja": "gence",
    "sumgayit": "sumqayit",
    "mingachevir": "mingecevir",
    "shirvan": "sirvan",
    "lankaran": "lenkeran",
    "nakhchivan": "naxcivan",
    "shaki": "seki",
    "shusha": "susa",
    "khankendi": "xankendi",
    "gabala": "qebele",
    "shamakhi": "samaxi",
}


def normalize_name(text: str) -> str:
    table = str.maketrans("əşçğüöıƏŞÇĞÜÖİ", "escguoiESCGUOI")
    cleaned = text.strip().translate(table).lower()
    return ALIASES.get(cleaned, cleaned)


def find_azerbaijan_region(query: str) -> RegionCoord | None:
    return AZERBAIJAN_REGIONS.get(normalize_name(query))


def list_azerbaijan_regions() -> list[str]:
    return [r.name for r in AZERBAIJAN_REGIONS.values()]
