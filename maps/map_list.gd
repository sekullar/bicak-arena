class_name MapList
## Every playable map, in menu order. `preview` is shown on the map cards.

const MAPS: Array[Dictionary] = [
	{
		"name": "Antrenman Alanı",
		"description": "Renkli bloklar, açık orta",
		"color": Color(0.42, 0.74, 0.5),
		"scene": "res://maps/training/training_map.tscn",
		"preview": "res://maps/training/preview.png",
	},
	{
		"name": "Rüzgâr Tapınağı",
		"description": "Gökyüzü tapınağı, açık kenarlar",
		"color": Color(0.18, 0.80, 0.84),
		"scene": "res://maps/wind_temple/wind_temple_map.tscn",
		"preview": "res://maps/wind_temple/preview.png",
	},
	{
		"name": "Boğa Arenası",
		"description": "Gün batımı kolezyumu, kapalı",
		"color": Color(0.95, 0.52, 0.22),
		"scene": "res://maps/bull_arena/bull_arena_map.tscn",
		"preview": "res://maps/bull_arena/preview.png",
	},
	{
		"name": "Neon Çatılar",
		"description": "Gece çatıları, ölümcül boşluklar",
		"color": Color(0.88, 0.24, 0.86),
		"scene": "res://maps/neon_rooftops/neon_rooftops_map.tscn",
		"preview": "res://maps/neon_rooftops/preview.png",
	},
]
