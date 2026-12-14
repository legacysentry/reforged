shader_type spatial;
render_mode unshaded, cull_disabled;
uniform sampler2D wear : filter_linear_mipmap, repeat_enable;
varying vec3 world;
varying vec3 face;

void vertex() {
	world = VERTEX;
	face = NORMAL;
}

void fragment() {
	float grain = texture(wear, UV * .088).b;
	float key = max(dot(face, normalize(vec3(.48,.83,-1.))),0.);
	vec3 col = vec3(.12,.115,.118);
	if (UV2.x < .5) {
		col = vec3(.085,.091,.115);
	} else if (UV2.x < 1.5) {
		vec2 cell = UV / vec2(1.55,4.);
		col *= .64+.36*smoothstep(.03,.07,abs(fract(UV.y*.5)-.5));
		vec2 arch = abs(fract(cell)-.5);
		float opening = 1.-smoothstep(.085,.17, max(arch.x,arch.y*.43));
		float lit = step(.67,fract(sin(dot(floor(cell),vec2(12.,57.)))*235.));
		col = mix(col,vec3(.01)+lit*vec3(1.,.39,.075),opening);
	} else if (UV2.x < 2.5) {
		col = vec3(.031,.057,.086);
	} else {
		col = vec3(1.6,.59,.12);
	}
	col *= (.55+1.6*key)*(.54+grain*.93);
	float mist = smoothstep(25.,183.,distance(world,CAMERA_POSITION_WORLD));
	ALBEDO = mix(col,vec3(.49,.62,.79),mist*.58);
}
