shader_type sky;
uniform sampler2D noise_tex : repeat_enable,filter_linear_mipmap;
uniform bool overcast = false;
void sky(){
	vec3 dir=normalize(vec3(.27,.54,-1.));
	float d=length(EYEDIR-dir);
	float y=max(.001,EYEDIR.y);
	vec2 uv=EYEDIR.xz/(y+.09);
	float n=texture(noise_tex,uv*.14).b*.7+texture(noise_tex,uv*.57).b*.3;
	vec3 c=mix(vec3(1.22,.64,.41),vec3(.04,.115,.26),smoothstep(.0,.6,y));
	c=mix(c,vec3(.26,.26,.38),smoothstep(.48,.76,n)*.84);
	COLOR=c+vec3(1.,.51,.19)*(.052/(d*d+.034)+8.*(1.-smoothstep(.031,.035,d)));
	if (overcast) {
		float cloud_noise = textureLod(noise_tex,uv*.08,4.).b*.74 + textureLod(noise_tex,uv*.27,3.).b*.26;
		float clouds = smoothstep(.27,.72,cloud_noise);
		vec3 daylight = mix(vec3(1.82,2.46,3.2),vec3(.27,.54,.87),smoothstep(.05,.94,y));
		float distance_to_sun = length(EYEDIR-normalize(vec3(.48,.83,-1.)));
		COLOR = daylight * (.65 + clouds*.73) + vec3(1.,.945,.84)*.052/(.04+distance_to_sun*distance_to_sun);
	}
}
