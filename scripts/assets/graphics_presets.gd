class_name GraphicsPresets
extends RefCounted

## Reusable graphics quality presets for Mountain Climber (Godot 4.8, GL Compatibility / WebGL2 safe).
## Supported tier names: "low", "med", "high", "ultra".

const VALID_TIERS: PackedStringArray = ["low", "med", "high", "ultra"]


static func get_preset(tier_name: String, is_portrait: bool) -> Dictionary:
	var tier: String = tier_name.strip_edges().to_lower()
	if tier == "medium":
		tier = "med"
	elif not (tier in VALID_TIERS):
		tier = "med"

	match tier:
		"low":
			return {
				"visible_far": 48.0 if is_portrait else 58.0,
				"visible_near": 14.0,
				"visible_side": 30.0 if is_portrait else 36.0,
				"shadow_enabled": false,
				"shadow_max_distance": 0.0,
				"shadow_blur": 1.0,
				"fog_density": 0.0115,
				"glow_enabled": false,
				"glow_intensity": 0.0,
				"ambient_energy": 0.78,
				"sun_energy": 0.95,
				"weather_amount": 32 if is_portrait else 38,
				"use_ultra_props": false,
				"tonemap_mode": Environment.TONE_MAPPER_LINEAR,
			}
		"med":
			return {
				"visible_far": 60.0 if is_portrait else 78.0,
				"visible_near": 16.0 if is_portrait else 20.0,
				"visible_side": 36.0 if is_portrait else 44.0,
				"shadow_enabled": true,
				"shadow_max_distance": 42.0 if is_portrait else 55.0,
				"shadow_blur": 1.0,
				"fog_density": 0.009 if is_portrait else 0.008,
				"glow_enabled": false,
				"glow_intensity": 0.0,
				"ambient_energy": 0.68,
				"sun_energy": 1.05,
				"weather_amount": 52 if is_portrait else 72,
				"use_ultra_props": false,
				"tonemap_mode": Environment.TONE_MAPPER_LINEAR,
			}
		"high":
			return {
				"visible_far": 76.0 if is_portrait else 98.0,
				"visible_near": 20.0 if is_portrait else 24.0,
				"visible_side": 44.0 if is_portrait else 54.0,
				"shadow_enabled": true,
				"shadow_max_distance": 62.0 if is_portrait else 82.0,
				"shadow_blur": 1.2,
				"fog_density": 0.0072 if is_portrait else 0.0068,
				"glow_enabled": true,
				"glow_intensity": 0.28,
				"ambient_energy": 0.65,
				"sun_energy": 1.15,
				"weather_amount": 76 if is_portrait else 110,
				"use_ultra_props": not is_portrait,
				"tonemap_mode": Environment.TONE_MAPPER_FILMIC,
			}
		"ultra":
			return {
				"visible_far": 92.0 if is_portrait else 128.0,
				"visible_near": 24.0 if is_portrait else 30.0,
				"visible_side": 52.0 if is_portrait else 68.0,
				"shadow_enabled": true,
				"shadow_max_distance": 85.0 if is_portrait else 115.0,
				"shadow_blur": 1.5,
				"fog_density": 0.006 if is_portrait else 0.0052,
				"glow_enabled": true,
				"glow_intensity": 0.42,
				"ambient_energy": 0.62,
				"sun_energy": 1.25,
				"weather_amount": 110 if is_portrait else 160,
				"use_ultra_props": true,
				"tonemap_mode": Environment.TONE_MAPPER_ACES,
			}

	return get_preset("med", is_portrait)


static func apply_to_scene(preset: Dictionary, sun: DirectionalLight3D, world_env: WorldEnvironment) -> void:
	if preset.is_empty():
		return

	var is_gl_compat: bool = (
		RenderingServer.get_current_rendering_method() == "gl_compatibility"
		or OS.has_feature("web")
	)

	if sun != null and is_instance_valid(sun):
		var shadow_enabled: bool = bool(preset.get("shadow_enabled", false))
		sun.shadow_enabled = shadow_enabled
		if shadow_enabled:
			sun.directional_shadow_max_distance = float(preset.get("shadow_max_distance", 55.0))
			sun.shadow_blur = float(preset.get("shadow_blur", 1.0))
			if is_gl_compat:
				sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
		sun.light_energy = float(preset.get("sun_energy", 1.0))

	if world_env != null and is_instance_valid(world_env) and world_env.environment != null:
		var env: Environment = world_env.environment
		env.ambient_light_energy = float(preset.get("ambient_energy", 0.65))
		env.fog_enabled = true
		env.fog_density = float(preset.get("fog_density", 0.008))
		env.tonemap_mode = int(preset.get("tonemap_mode", Environment.TONE_MAPPER_LINEAR))

		# Always guard Vulkan-only / Forward+-only features on GL Compatibility & WebGL2
		env.ssao_enabled = false
		env.ssil_enabled = false
		env.sdfgi_enabled = false
		env.ssr_enabled = false
		env.volumetric_fog_enabled = false

		var want_glow: bool = bool(preset.get("glow_enabled", false))
		if is_gl_compat:
			# Keep glow lightweight and safe on WebGL2 / GL Compatibility
			env.glow_enabled = want_glow
			env.glow_intensity = minf(float(preset.get("glow_intensity", 0.0)), 0.45) if want_glow else 0.0
			env.glow_bloom = 0.0
		else:
			env.glow_enabled = want_glow
			env.glow_intensity = float(preset.get("glow_intensity", 0.0)) if want_glow else 0.0
