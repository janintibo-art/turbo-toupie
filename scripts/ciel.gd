class_name Ciel
extends Node3D
## Ciel de jouet, soleil et réglages d'image. appliquer() prend les couleurs d'un circuit.

var _env: Environment
var _sun: DirectionalLight3D
var _mat: ShaderMaterial
var quality := 1


func _ready() -> void:
	_mat = ShaderMaterial.new()
	_mat.shader = preload("res://shaders/kart_ciel.gdshader")
	var sky := Sky.new()
	sky.sky_material = _mat
	sky.radiance_size = Sky.RADIANCE_SIZE_128
	sky.process_mode = Sky.PROCESS_MODE_QUALITY
	# Le Quest 3 dessine directement dans l'image du casque : ni halo ni retouche de couleurs.
	var casque := OS.has_feature("quest")
	_env = Environment.new()
	_env.background_mode = Environment.BG_SKY
	_env.sky = sky
	_env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	_env.ambient_light_energy = 0.6
	_env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	_env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	_env.glow_enabled = not casque
	_env.glow_intensity = 0.3
	_env.glow_strength = 0.8
	_env.glow_bloom = 0.0
	_env.glow_hdr_threshold = 1.6
	_env.glow_blend_mode = Environment.GLOW_BLEND_MODE_ADDITIVE
	var niveaux := [0.0, 0.3, 0.45, 0.3, 0.15, 0.05]
	for i in niveaux.size():
		_env.set_glow_level(i, niveaux[i])
	_env.adjustment_enabled = not casque
	_env.adjustment_saturation = 1.08
	var we := WorldEnvironment.new()
	we.environment = _env
	add_child(we)
	_sun = DirectionalLight3D.new()
	_sun.shadow_enabled = not OS.has_feature("mobile")
	add_child(_sun)


func appliquer(d: Dictionary) -> void:
	for c in d["ciel"]:
		_mat.set_shader_parameter(c, d["ciel"][c])
	var dir := Vector3(-0.45, 0.62, -0.6)
	_mat.set_shader_parameter("dir_astre", dir)
	_env.fog_enabled = d.has("brume")
	if d.has("brume"):
		_env.fog_mode = Environment.FOG_MODE_EXPONENTIAL
		_env.fog_light_color = d["brume"][0]
		_env.fog_light_energy = 1.0
		_env.fog_density = d["brume"][1]
		_env.fog_sky_affect = 0.0
		_env.fog_aerial_perspective = 0.0
		_env.fog_sun_scatter = 0.0
	_env.ambient_light_color = d["amb"]
	_sun.light_color = d["soleil"]
	_sun.light_energy = d["force"]
	_sun.look_at_from_position(Vector3.ZERO, -dir, Vector3.UP)


func apply_quality(q: int, vr: bool) -> void:
	quality = q
	var ultra := q >= 3 and not vr
	_env.ssao_enabled = q >= 2
	_env.ssao_radius = 1.6
	_env.ssao_intensity = 1.6
	_env.ssil_enabled = ultra
	_env.ssil_intensity = 0.8
	RenderingServer.environment_set_ssao_quality(
		RenderingServer.ENV_SSAO_QUALITY_ULTRA if ultra else RenderingServer.ENV_SSAO_QUALITY_MEDIUM, not ultra, 0.5, 2, 50.0, 300.0)
	RenderingServer.environment_glow_set_use_bicubic_upscale(q >= 2)
	_sun.shadow_enabled = q >= 1 and not OS.has_feature("mobile")
	_sun.directional_shadow_max_distance = 110.0 if q < 3 else 140.0
	RenderingServer.directional_shadow_atlas_set_size([2048, 4096, 4096, 8192][q], true)
	RenderingServer.directional_soft_shadow_filter_set_quality([
		RenderingServer.SHADOW_QUALITY_HARD, RenderingServer.SHADOW_QUALITY_SOFT_LOW,
		RenderingServer.SHADOW_QUALITY_SOFT_MEDIUM, RenderingServer.SHADOW_QUALITY_SOFT_ULTRA][q])
