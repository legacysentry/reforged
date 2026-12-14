shader_type canvas_item;
render_mode unshaded;
uniform sampler2D frame_tex : hint_screen_texture, repeat_disable, filter_linear;

uniform bool cinematic = true;
uniform bool linear_canvas = true;

vec3 grade_film(vec3 rgb, vec2 uv) {
	float y = dot(rgb, vec3(.2126, .7152, .0722));
	// Keep the torch cores neutral and tint only the lower midtones.
	float shadows = 1. - smoothstep(.025, .42, y);
	rgb = mix(vec3(y), rgb, .87);
	rgb *= mix(vec3(.98, 1., 1.02), vec3(.87, 1.035, 1.09), shadows);
	vec2 offset = uv - .5;
	float falloff = smoothstep(.085, .54, dot(offset, offset));
	rgb = mix(rgb, (rgb - .16) * 1.1 + .16, smoothstep(vec3(0.), vec3(.065), rgb));
	rgb *= 1. - .27 * falloff;
	return rgb;
}

// Both looks were art-directed against raw linear captures viewed as sRGB.
// Treat the graded values as display codes and let Godot encode them once.
void fragment() {
	vec3 rgb = textureLod(frame_tex, SCREEN_UV, 0.).rgb;
	if (cinematic) rgb = grade_film(rgb, SCREEN_UV);
	rgb = clamp(rgb, 0., 1.);
	if (linear_canvas) {
		vec3 high = pow((rgb + .055) / 1.055, vec3(2.4));
		rgb = mix(rgb / 12.92, high, step(vec3(.04045), rgb));
	}
	COLOR = vec4(rgb, 1.);
}
