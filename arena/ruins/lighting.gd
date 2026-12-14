extends RefCounted
## Shared by the look-development courtyard and the playable level.

static func daylight(noise: Texture2D) -> Environment:
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = Sky.new()
	var clouds := ShaderMaterial.new()
	clouds.shader = preload("sky.gdshader")
	clouds.set_shader_parameter("noise_tex", noise)
	clouds.set_shader_parameter("overcast", true)
	env.sky.sky_material = clouds
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_exposure = .79
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("bed4eb")
	env.ambient_light_energy = .84
	env.volumetric_fog_enabled = true
	env.volumetric_fog_length = 60.
	env.volumetric_fog_density = .012
	env.volumetric_fog_albedo = Color("899cb6")
	env.volumetric_fog_anisotropy = .56
	env.ssao_enabled = true
	env.ssao_radius = .72
	env.ssao_intensity = 3.
	env.ssr_enabled = true
	env.ssr_max_steps = 96
	env.ssil_enabled = true
	env.ssil_radius = 2.
	env.glow_enabled = true
	env.glow_intensity = .4
	return env

static func daylight_sun(sun: DirectionalLight3D):
	sun.look_at(Vector3(-.48,-.83,1))
	sun.light_color = Color("f1f6ff")
	sun.light_energy = 2.5
	sun.light_angular_distance = 2.5
	sun.shadow_enabled = true

static func grade(parent: Node) -> ShaderMaterial:
	# Composite before the default canvas and the HUD, including menu controls.
	var layer := CanvasLayer.new()
	layer.name = "WorldGrade"
	layer.layer = -1
	parent.add_child(layer)
	var overlay := ColorRect.new()
	layer.add_child(overlay)
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var film := ShaderMaterial.new()
	film.shader = preload("film.gdshader")
	film.set_shader_parameter("linear_canvas", parent.get_viewport().use_hdr_2d)
	overlay.material = film
	return film

static var _noise: Texture2D

static func noise_texture() -> Texture2D:
	if _noise: return _noise
	var img := preload("res://wear.png").get_image()
	img.generate_mipmaps()
	_noise = ImageTexture.create_from_image(img)
	return _noise
