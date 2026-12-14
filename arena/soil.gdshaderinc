// Reuse the same three wear samples for the exposed soil and the sand
// creeping up the bevel. Keep gradients valid inside the per-pixel branch.
void sample_soil(vec2 p, vec3 noise, float stain, vec2 dx, vec2 dy,
		out vec3 color, out vec2 arm, out vec2 slope) {
	vec2 sand = p*.62;
	vec2 turf = p*.5;
	float cover = dot(noise,vec3(.46,.24,.11))+.19*stain;
	float grass = smoothstep(.395,.565,cover);
	vec3 dirt = textureGrad(sand_diff,sand,dx*.62,dy*.62).rgb*vec3(1.05,.78,.49);
	vec3 leaves = textureGrad(turf_diff,turf,dx*.5,dy*.5).rgb*vec3(.62,.85,.58);
	color = mix(dirt,leaves,grass)*(.48+.54*noise.y+.36*noise.x);
	arm = mix(textureGrad(sand_arm,sand,dx*.62,dy*.62).rg,textureGrad(turf_arm,turf,dx*.5,dy*.5).rg,grass);
	slope = mix(textureGrad(sand_nor,sand,dx*.62,dy*.62).rg,textureGrad(turf_nor,turf,dx*.5,dy*.5).rg,grass)*2.-1.;
}
