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
var _weather_particles: CPUParticles3D
var _cached_sky_tint: Color = Color.WHITE
var _cached_fog_tint: Color = Color.WHITE
var _cached_light_tint: Color = Color.WHITE


func _ready() -> void:
	time_of_day = fposmod(start_time_of_day, 1.0)
	_refresh_biome_palette_cache(current_biome_id)
	_init_weather_particles()
	_update_weather_particles(current_biome_id)
	_apply_cycle(time_of_day)


func set_biome(biome_id: int) -> void:
	current_biome_id = biome_id
	_refresh_biome_palette_cache(biome_id)
	_update_weather_particles(biome_id)
	_apply_cycle(time_of_day)


func _refresh_biome_palette_cache(biome_id: int) -> void:
	var palette: Dictionary = BiomeConfig.get_biome_palette(biome_id)
	_cached_sky_tint = palette.get("sky_tint", Color.WHITE) as Color
	_cached_fog_tint = palette.get("fog_tint", Color.WHITE) as Color
	_cached_light_tint = palette.get("light_tint", Color.WHITE) as Color


func _init_weather_particles() -> void:
	if _weather_particles != null:
		return
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.vertex_color_use_as_albedo = true
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED

	var quad := QuadMesh.new()
	quad.size = Vector2(0.16, 0.16)
	quad.material = mat

	_weather_particles = CPUParticles3D.new()
	_weather_particles.name = "BiomeWeatherParticles"
	_weather_particles.amount = 28
	_weather_particles.fixed_fps = 30
	_weather_particles.lifetime = 3.5
	_weather_particles.preprocess = 1.5
	_weather_particles.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_weather_particles.position = Vector3(0.0, 5.5, -14.0)
	_weather_particles.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_weather_particles.emission_box_extents = Vector3(11.0, 4.0, 10.0)
	_weather_particles.mesh = quad
	_weather_particles.emitting = true
	add_child(_weather_particles)


func _update_weather_particles(biome_id: int) -> void:
	if _weather_particles == null:
		return
	match biome_id:
		1: # Desert: warm blowing sandstorm
			_weather_particles.amount = 40
			_weather_particles.lifetime = 2.6
			_weather_particles.color = Color(0.95, 0.78, 0.50, 0.52)
			_weather_particles.direction = Vector3(1.0, -0.1, 0.6)
			_weather_particles.spread = 24.0
			_weather_particles.gravity = Vector3(1.6, -0.35, 1.3)
			_weather_particles.initial_velocity_min = 4.8
			_weather_particles.initial_velocity_max = 8.0
			_weather_particles.scale_amount_min = 0.55
			_weather_particles.scale_amount_max = 1.05
		2: # Arctic: falling white/cyan snowflakes
			_weather_particles.amount = 42
			_weather_particles.lifetime = 3.8
			_weather_particles.color = Color(0.88, 0.97, 1.0, 0.78)
			_weather_particles.direction = Vector3(0.15, -1.0, 0.35)
			_weather_particles.spread = 32.0
			_weather_particles.gravity = Vector3(0.22, -1.25, 0.45)
			_weather_particles.initial_velocity_min = 1.3
			_weather_particles.initial_velocity_max = 2.6
			_weather_particles.scale_amount_min = 0.7
			_weather_particles.scale_amount_max = 1.35
		3: # Toxic: rising/floating glowing toxic-green spores
			_weather_particles.amount = 34
			_weather_particles.lifetime = 3.6
			_weather_particles.color = Color(0.45, 1.0, 0.35, 0.74)
			_weather_particles.direction = Vector3(0.0, 1.0, 0.2)
			_weather_particles.spread = 52.0
			_weather_particles.gravity = Vector3(0.0, 0.48, 0.0)
			_weather_particles.initial_velocity_min = 0.55
			_weather_particles.initial_velocity_max = 1.4
			_weather_particles.scale_amount_min = 0.65
			_weather_particles.scale_amount_max = 1.25
		4: # Volcanic: rising glowing orange-red fire embers
			_weather_particles.amount = 40
			_weather_particles.lifetime = 2.8
			_weather_particles.color = Color(1.0, 0.44, 0.14, 0.88)
			_weather_particles.direction = Vector3(0.0, 1.0, 0.25)
			_weather_particles.spread = 40.0
			_weather_particles.gravity = Vector3(0.12, 1.15, 0.32)
			_weather_particles.initial_velocity_min = 1.5
			_weather_particles.initial_velocity_max = 3.0
			_weather_particles.scale_amount_min = 0.55
			_weather_particles.scale_amount_max = 1.15
		5: # Cyberpunk: rising/drifting neon cyber-sparks
			_weather_particles.amount = 38
			_weather_particles.lifetime = 2.4
			_weather_particles.color = Color(0.24, 0.94, 1.0, 0.86)
			_weather_particles.direction = Vector3(-0.2, 1.0, 0.4)
			_weather_particles.spread = 42.0
			_weather_particles.gravity = Vector3(0.15, 0.85, 0.35)
			_weather_particles.initial_velocity_min = 1.6
			_weather_particles.initial_velocity_max = 3.2
			_weather_particles.scale_amount_min = 0.5
			_weather_particles.scale_amount_max = 1.05
		6: # Jungle: floating golden/green fireflies and spores
			_weather_particles.amount = 36
			_weather_particles.lifetime = 3.8
			_weather_particles.color = Color(0.86, 1.0, 0.38, 0.78)
			_weather_particles.direction = Vector3(0.0, 0.6, 0.25)
			_weather_particles.spread = 60.0
			_weather_particles.gravity = Vector3(0.05, 0.22, 0.1)
			_weather_particles.initial_velocity_min = 0.4
			_weather_particles.initial_velocity_max = 1.1
			_weather_particles.scale_amount_min = 0.6
			_weather_particles.scale_amount_max = 1.18
		7: # Crystal Void: floating purple/cyan crystal stardust
			_weather_particles.amount = 42
			_weather_particles.lifetime = 4.0
			_weather_particles.color = Color(0.72, 0.62, 1.0, 0.82)
			_weather_particles.direction = Vector3(0.0, 0.35, 0.3)
			_weather_particles.spread = 65.0
			_weather_particles.gravity = Vector3(0.0, 0.16, 0.15)
			_weather_particles.initial_velocity_min = 0.45
			_weather_particles.initial_velocity_max = 1.25
			_weather_particles.scale_amount_min = 0.55
			_weather_particles.scale_amount_max = 1.2
		_: # Biome 0 (Ruined City) & fallback: subtle grey ash/dust motes
			_weather_particles.amount = 24
			_weather_particles.lifetime = 4.0
			_weather_particles.color = Color(0.74, 0.74, 0.78, 0.44)
			_weather_particles.direction = Vector3(-0.3, -0.5, 0.8)
			_weather_particles.spread = 45.0
			_weather_particles.gravity = Vector3(0.0, -0.25, 0.3)
			_weather_particles.initial_velocity_min = 0.65
			_weather_particles.initial_velocity_max = 1.5
			_weather_particles.scale_amount_min = 0.55
			_weather_particles.scale_amount_max = 1.05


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

	sky_top = _apply_tint(sky_top, _cached_sky_tint, 0.45)
	sky_hor = _apply_tint(sky_hor, _cached_sky_tint, 0.45)
	var fog_col := _apply_tint(sky_hor, _cached_fog_tint, 0.50)
	sun_col = _apply_tint(sun_col, _cached_light_tint, 0.35)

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
