class_name DayNightCycle
extends Node
## Smooth continuous Day / Sunset / Night / Dawn cycle for the 3D highway world.
##
## Animates DirectionalLight3D (sun angle, color, energy), ProceduralSkyMaterial
## (top/horizon/ground colors), and Environment Linear Depth Fog color so the
## highway horizon blends seamlessly at every hour of the cycle.

@export var cycle_duration_seconds: float = 80.0
@export var start_time_of_day: float = 0.62 # Start near dusk/nightfall matching game mood
@export var sun_light: DirectionalLight3D
@export var world_env: WorldEnvironment

# Normalized time of day: 0.0 = Midnight, 0.25 = Dawn, 0.5 = Noon, 0.75 = Sunset
var time_of_day: float = 0.62
var current_biome_id: int = 0

# Keyframes: (t, sky_top, sky_horizon, sun_color, sun_energy, ambient_energy)
const KEYFRAMES: Array[Dictionary] = [
	{
		"t": 0.00, # Midnight
		"sky_top": Color(0.04, 0.07, 0.15, 1.0),
		"sky_horizon": Color(0.12, 0.19, 0.31, 1.0),
		"sun_color": Color(0.55, 0.72, 1.0, 1.0),
		"sun_energy": 0.55,
		"ambient_energy": 0.62,
	},
	{
		"t": 0.22, # Dawn
		"sky_top": Color(0.16, 0.24, 0.44, 1.0),
		"sky_horizon": Color(0.74, 0.48, 0.52, 1.0),
		"sun_color": Color(1.0, 0.76, 0.60, 1.0),
		"sun_energy": 0.95,
		"ambient_energy": 0.78,
	},
	{
		"t": 0.42, # Bright Day
		"sky_top": Color(0.18, 0.46, 0.82, 1.0),
		"sky_horizon": Color(0.56, 0.76, 0.94, 1.0),
		"sun_color": Color(1.0, 0.97, 0.90, 1.0),
		"sun_energy": 1.35,
		"ambient_energy": 0.92,
	},
	{
		"t": 0.65, # Late Afternoon
		"sky_top": Color(0.15, 0.36, 0.68, 1.0),
		"sky_horizon": Color(0.58, 0.68, 0.84, 1.0),
		"sun_color": Color(1.0, 0.90, 0.74, 1.0),
		"sun_energy": 1.20,
		"ambient_energy": 0.86,
	},
	{
		"t": 0.78, # Sunset
		"sky_top": Color(0.14, 0.16, 0.36, 1.0),
		"sky_horizon": Color(0.84, 0.42, 0.34, 1.0),
		"sun_color": Color(1.0, 0.58, 0.32, 1.0),
		"sun_energy": 0.90,
		"ambient_energy": 0.72,
	},
	{
		"t": 0.90, # Dusk -> Nightfall
		"sky_top": Color(0.05, 0.09, 0.18, 1.0),
		"sky_horizon": Color(0.16, 0.24, 0.38, 1.0),
		"sun_color": Color(0.60, 0.75, 1.0, 1.0),
		"sun_energy": 0.62,
		"ambient_energy": 0.65,
	},
]


const UPDATE_INTERVAL: float = 0.1
var _accum: float = 0.0


func _ready() -> void:
	time_of_day = fposmod(start_time_of_day, 1.0)
	_apply_cycle(time_of_day)


func set_biome(biome_id: int) -> void:
	current_biome_id = biome_id
	_apply_cycle(time_of_day)


func _process(delta: float) -> void:
	if cycle_duration_seconds <= 0.0:
		return
	time_of_day = fposmod(time_of_day + delta / cycle_duration_seconds, 1.0)
	_accum += delta
	if _accum >= UPDATE_INTERVAL:
		_accum = fmod(_accum, UPDATE_INTERVAL)
		_apply_cycle(time_of_day)


func _apply_tint(base: Color, tint: Color, strength: float = 0.45) -> Color:
	var multiplied := base * tint
	var tinted := multiplied.lerp(tint * base.v, tint.s * strength)
	tinted.a = base.a
	return tinted


func _apply_cycle(t: float) -> void:
	var count := KEYFRAMES.size()
	var idx_a := count - 1
	var idx_b := 0
	for i in range(count):
		if t >= float(KEYFRAMES[i]["t"]):
			idx_a = i
			idx_b = (i + 1) % count

	var kf_a: Dictionary = KEYFRAMES[idx_a]
	var kf_b: Dictionary = KEYFRAMES[idx_b]
	var ta := float(kf_a["t"])
	var tb := float(kf_b["t"])
	if tb <= ta:
		tb += 1.0
	var t_adj := t if t >= ta else (t + 1.0)
	var u := clampf((t_adj - ta) / maxf(0.0001, tb - ta), 0.0, 1.0)
	# Smoothstep for organic transitions
	u = u * u * (3.0 - 2.0 * u)

	var sky_top: Color = (kf_a["sky_top"] as Color).lerp(kf_b["sky_top"] as Color, u)
	var sky_hor: Color = (kf_a["sky_horizon"] as Color).lerp(kf_b["sky_horizon"] as Color, u)
	var sun_col: Color = (kf_a["sun_color"] as Color).lerp(kf_b["sun_color"] as Color, u)
	var sun_eng: float = lerpf(float(kf_a["sun_energy"]), float(kf_b["sun_energy"]), u)
	var amb_eng: float = lerpf(float(kf_a["ambient_energy"]), float(kf_b["ambient_energy"]), u)

	var palette: Dictionary = BiomeConfig.get_biome_palette(current_biome_id)
	var sky_tint: Color = palette.get("sky_tint", Color.WHITE) as Color
	var fog_tint: Color = palette.get("fog_tint", Color.WHITE) as Color
	var light_tint: Color = palette.get("light_tint", Color.WHITE) as Color

	sky_top = _apply_tint(sky_top, sky_tint, 0.45)
	sky_hor = _apply_tint(sky_hor, sky_tint, 0.45)
	var fog_col := _apply_tint(sky_hor, fog_tint, 0.50)
	sun_col = _apply_tint(sun_col, light_tint, 0.35)

	if world_env != null and world_env.environment != null:
		var env := world_env.environment
		env.ambient_light_energy = amb_eng
		env.fog_light_color = fog_col
		if env.sky != null and env.sky.sky_material is ProceduralSkyMaterial:
			var sky_mat := env.sky.sky_material as ProceduralSkyMaterial
			sky_mat.sky_top_color = sky_top
			sky_mat.sky_horizon_color = sky_hor
			sky_mat.ground_bottom_color = sky_top * Color(0.85, 0.85, 0.9, 1.0)
			sky_mat.ground_horizon_color = sky_hor

	if sun_light != null:
		sun_light.light_color = sun_col
		sun_light.light_energy = sun_eng
		# Subtle sun/moon arc across the sky without flipping underground shadows awkwardly
		var pitch_deg := lerpf(-32.0, -58.0, 0.5 + 0.5 * sin((t - 0.25) * TAU))
		var yaw_deg := lerpf(-28.0, 28.0, 0.5 + 0.5 * cos(t * TAU))
		sun_light.rotation_degrees = Vector3(pitch_deg, yaw_deg, 0.0)
