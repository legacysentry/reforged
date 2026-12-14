uniform sampler3D shelter_map : filter_linear, repeat_disable;
uniform vec3 shelter_origin;
uniform vec3 shelter_size = vec3(1.);

float roof_cover(vec3 p) {
	vec3 uv = (p - shelter_origin) / shelter_size;
	return smoothstep(.08, .93, texture(shelter_map, uv.xzy).r);
}

float sky_light(float cover) {
	return 1. - .61 * cover;
}
