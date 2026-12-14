extends RefCounted

# Explicit dependencies keep the texture sets available in exported builds.
const MAPS := {
	"wall_diff": preload("res://arena/ruins/pbr/rock_pitted_mossy_diff_1k.jpg"),
	"wall_nor": preload("res://arena/ruins/pbr/rock_pitted_mossy_nor_gl_1k.jpg"),
	"wall_arm": preload("res://arena/ruins/pbr/rock_pitted_mossy_arm_1k.jpg"),
	"road_diff": preload("res://arena/ruins/pbr/rock_surface_diff_1k.jpg"),
	"road_nor": preload("res://arena/ruins/pbr/rock_surface_nor_gl_1k.jpg"),
	"road_arm": preload("res://arena/ruins/pbr/rock_surface_arm_1k.jpg"),
	"sand_diff": preload("res://arena/ruins/pbr/sandy_gravel_diff_1k.jpg"),
	"sand_nor": preload("res://arena/ruins/pbr/sandy_gravel_nor_gl_1k.jpg"),
	"sand_arm": preload("res://arena/ruins/pbr/sandy_gravel_arm_1k.jpg"),
	"turf_diff": preload("res://arena/ruins/pbr/leafy_grass_diff_1k.jpg"),
	"turf_nor": preload("res://arena/ruins/pbr/leafy_grass_nor_gl_1k.jpg"),
	"turf_arm": preload("res://arena/ruins/pbr/leafy_grass_arm_1k.jpg"),
}

static func configure(mat: ShaderMaterial) -> void:
	mat.set_shader_parameter("wear", preload("res://arena/ruins/lighting.gd").noise_texture())
	var paving := mat.shader == preload("res://arena/ruins/masonry.gdshader")
	for key in MAPS:
		if paving or not key.begins_with("road_"):
			mat.set_shader_parameter(key, MAPS[key])
	if paving: mat.set_shader_parameter("rain", true)
