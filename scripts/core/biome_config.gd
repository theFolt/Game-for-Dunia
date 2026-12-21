class_name BiomeConfig
extends RefCounted
## Configuration and visual palettes for the 8 highway biomes.
## Biomes cycle every 20 levels (1-20, 21-40, ..., 141-160, 161+ repeats).

enum BiomeId {
	RUINED_CITY = 0,
	DESERT = 1,
	ARCTIC = 2,
	TOXIC = 3,
	VOLCANIC = 4,
	CYBERPUNK = 5,
	JUNGLE = 6,
	CRYSTAL_VOID = 7,
}

const LEVELS_PER_BIOME: int = 20

const BIOME_NAMES: Dictionary = {
	BiomeId.RUINED_CITY: "Zrujnowane Miasto",
	BiomeId.DESERT: "Pustynna Autostrada",
	BiomeId.ARCTIC: "Arktyczna Zamieć",
	BiomeId.TOXIC: "Toksyczne Bagna",
	BiomeId.VOLCANIC: "Wulkaniczna Otchłań",
	BiomeId.CYBERPUNK: "Neonowa Metropolia",
	BiomeId.JUNGLE: "Zarośnięta Dżungla",
	BiomeId.CRYSTAL_VOID: "Kryształowa Pustka",
}

const BIOME_PALETTES: Dictionary = {
	BiomeId.RUINED_CITY: {
		"sky_tint": Color(1.0, 1.0, 1.0, 1.0),
		"fog_tint": Color(0.95, 0.97, 1.0, 1.0),
		"light_tint": Color(1.0, 1.0, 1.0, 1.0),
		"road_tint": Color(0.18, 0.19, 0.22, 1.0),
		"curb_color": Color(0.45, 0.47, 0.52, 1.0),
		"ground_color": Color(0.14, 0.15, 0.17, 1.0),
		"accent_color": Color(0.28, 0.78, 1.0, 1.0),
	},
	BiomeId.DESERT: {
		"sky_tint": Color(1.0, 0.88, 0.68, 1.0),
		"fog_tint": Color(1.0, 0.84, 0.62, 1.0),
		"light_tint": Color(1.0, 0.92, 0.76, 1.0),
		"road_tint": Color(0.46, 0.36, 0.24, 1.0),
		"curb_color": Color(0.76, 0.58, 0.34, 1.0),
		"ground_color": Color(0.68, 0.50, 0.28, 1.0),
		"accent_color": Color(1.0, 0.62, 0.18, 1.0),
	},
	BiomeId.ARCTIC: {
		"sky_tint": Color(0.78, 0.90, 1.0, 1.0),
		"fog_tint": Color(0.84, 0.93, 1.0, 1.0),
		"light_tint": Color(0.86, 0.95, 1.0, 1.0),
		"road_tint": Color(0.54, 0.64, 0.74, 1.0),
		"curb_color": Color(0.82, 0.91, 0.98, 1.0),
		"ground_color": Color(0.76, 0.86, 0.95, 1.0),
		"accent_color": Color(0.45, 0.88, 1.0, 1.0),
	},
	BiomeId.TOXIC: {
		"sky_tint": Color(0.72, 0.92, 0.64, 1.0),
		"fog_tint": Color(0.68, 0.90, 0.56, 1.0),
		"light_tint": Color(0.82, 1.0, 0.74, 1.0),
		"road_tint": Color(0.14, 0.19, 0.14, 1.0),
		"curb_color": Color(0.32, 0.56, 0.24, 1.0),
		"ground_color": Color(0.16, 0.24, 0.14, 1.0),
		"accent_color": Color(0.42, 1.0, 0.22, 1.0),
	},
	BiomeId.VOLCANIC: {
		"sky_tint": Color(0.95, 0.58, 0.44, 1.0),
		"fog_tint": Color(0.92, 0.50, 0.36, 1.0),
		"light_tint": Color(1.0, 0.74, 0.56, 1.0),
		"road_tint": Color(0.12, 0.10, 0.11, 1.0),
		"curb_color": Color(0.42, 0.20, 0.14, 1.0),
		"ground_color": Color(0.16, 0.11, 0.10, 1.0),
		"accent_color": Color(1.0, 0.38, 0.10, 1.0),
	},
	BiomeId.CYBERPUNK: {
		"sky_tint": Color(0.55, 0.72, 1.0, 1.0),
		"fog_tint": Color(0.68, 0.48, 0.95, 1.0),
		"light_tint": Color(0.76, 0.90, 1.0, 1.0),
		"road_tint": Color(0.08, 0.09, 0.14, 1.0),
		"curb_color": Color(0.14, 0.85, 0.95, 1.0),
		"ground_color": Color(0.06, 0.07, 0.12, 1.0),
		"accent_color": Color(0.98, 0.22, 0.78, 1.0),
	},
	BiomeId.JUNGLE: {
		"sky_tint": Color(0.86, 1.0, 0.82, 1.0),
		"fog_tint": Color(0.72, 0.94, 0.68, 1.0),
		"light_tint": Color(1.0, 0.94, 0.74, 1.0),
		"road_tint": Color(0.20, 0.25, 0.17, 1.0),
		"curb_color": Color(0.32, 0.50, 0.26, 1.0),
		"ground_color": Color(0.14, 0.28, 0.12, 1.0),
		"accent_color": Color(0.96, 0.74, 0.22, 1.0),
	},
	BiomeId.CRYSTAL_VOID: {
		"sky_tint": Color(0.58, 0.46, 0.92, 1.0),
		"fog_tint": Color(0.52, 0.38, 0.84, 1.0),
		"light_tint": Color(0.82, 0.86, 1.0, 1.0),
		"road_tint": Color(0.11, 0.10, 0.18, 1.0),
		"curb_color": Color(0.56, 0.32, 0.92, 1.0),
		"ground_color": Color(0.08, 0.06, 0.15, 1.0),
		"accent_color": Color(0.46, 0.92, 1.0, 1.0),
	},
}

const BIOME_SECTORS: Dictionary = {
	BiomeId.RUINED_CITY: [
		"Dystrykt Północny",
		"Wiadukt Mgły",
		"Aleja Złota",
		"Strefa Cokołów",
		"Nocna Autostrada",
		"Sektor Zrzutu",
		"Stara Estakada",
		"Korytarz Neonów",
	],
	BiomeId.DESERT: [
		"Kanion Pyłu",
		"Wydmy Skorpionów",
		"Słoneczna Trasa",
		"Czerwone Mesy",
		"Wyschnięte Koryto",
		"Oaza Wraków",
	],
	BiomeId.ARCTIC: [
		"Lodowy Przesmyk",
		"Zamarznięty Most",
		"Biała Pustynia",
		"Szczelina Mrozu",
		"Szronowa Aleja",
		"Bastion Zamieci",
	],
	BiomeId.TOXIC: [
		"Kwaśne Rozlewisko",
		"Rurociąg Alfa",
		"Strefa Skażenia",
		"Rdzawe Silosy",
		"Zielona Mgła",
		"Kanał Odpadów",
	],
	BiomeId.VOLCANIC: [
		"Obsydianowy Szlak",
		"Rzeka Lawy",
		"Popielny Krater",
		"Wrota Magmy",
		"Bazaltowa Grań",
		"Kuźnia Żaru",
	],
	BiomeId.CYBERPUNK: [
		"Aleja Hologramów",
		"Strefa Neonów",
		"Wiadukt Cyber-9",
		"Sektor Chromu",
		"Dystrykt Danych",
		"Trasa Impulsu",
	],
	BiomeId.JUNGLE: [
		"Szmaragdowy Gąszcz",
		"Ruiny Świątyni",
		"Wąwóz Lian",
		"Słoneczna Polana",
		"Dolina Paproci",
		"Zaginiony Trakt",
	],
	BiomeId.CRYSTAL_VOID: [
		"Kryształowa Grań",
		"Krawędź Pustki",
		"Aleja Monolitów",
		"Gwiezdny Krater",
		"Fioletowa Otchłań",
		"Sektor Astralny",
	],
}


@warning_ignore("integer_division")
static func get_biome_for_level(level_id: int) -> int:
	return ((maxi(1, level_id) - 1) / LEVELS_PER_BIOME) % 8


static func get_biome_name(biome_id: int) -> String:
	var normalized: int = posmod(biome_id, 8)
	return String(BIOME_NAMES.get(normalized, "Zrujnowane Miasto"))


static func get_biome_palette(biome_id: int) -> Dictionary:
	var normalized: int = posmod(biome_id, 8)
	var palette: Dictionary = BIOME_PALETTES.get(normalized, BIOME_PALETTES[BiomeId.RUINED_CITY])
	return palette.duplicate()


static func get_sector_names(biome_id: int) -> PackedStringArray:
	var normalized: int = posmod(biome_id, 8)
	var list: Array = BIOME_SECTORS.get(normalized, BIOME_SECTORS[BiomeId.RUINED_CITY])
	return PackedStringArray(list)
