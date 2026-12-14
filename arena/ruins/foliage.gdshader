shader_type spatial;
render_mode cull_disabled;

uniform sampler2D diffuse : source_color, filter_linear_mipmap;
uniform sampler2D normal_gl : hint_normal, filter_linear_mipmap;
uniform sampler2D arm : filter_linear_mipmap;
uniform sampler2D mask : filter_linear_mipmap;

void fragment() {
	vec3 leaf = texture(diffuse, UV).rgb * COLOR.rgb;
	vec2 surface = texture(arm, UV).rg;
	ALPHA = texture(mask, UV).r;
	ALPHA_SCISSOR_THRESHOLD = .36;
	// Fine blades have a dark matte in the atlas. Recover their pigment
	// at the edges where filtering blends them with the background.
	vec3 pigment = leaf / max(.36,ALPHA*ALPHA);
	ALBEDO = pigment + COLOR.rgb * vec3(.092,.15,.035);
	EMISSION = ALBEDO * vec3(.14,.18,.09);
	NORMAL_MAP = texture(normal_gl, UV).rgb;
	NORMAL_MAP_DEPTH = .73;
	AO = max(.68,surface.r);
	ROUGHNESS = max(.65, surface.g);
	SPECULAR = .18;
	BACKLIGHT = leaf * .42;
}
