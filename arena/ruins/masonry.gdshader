shader_type spatial;
render_mode cull_disabled;
uniform sampler2D wear : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D wall_diff : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D wall_nor : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D wall_arm : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D road_diff : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D road_nor : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D road_arm : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D sand_diff : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D sand_nor : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D sand_arm : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D turf_diff : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D turf_nor : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D turf_arm : repeat_enable, filter_linear_mipmap_anisotropic;
uniform bool rain = false;
#include "res://arena/shelter.gdshaderinc"
#include "res://arena/soil.gdshaderinc"
uniform bool embedded = false;
varying float height_above_soil;
varying vec3 floor_normal;
varying vec3 p;

void vertex(){
	p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	height_above_soil = VERTEX.y * MODEL_MATRIX[1].y;
	floor_normal = normalize(cross(MODEL_MATRIX[2].xyz,MODEL_MATRIX[0].xyz));
}

void fragment(){
	int kind=int(UV.x+.5);
	float cover = embedded ? roof_cover(p) : 0.;
	vec2 q=p.xz+p.y*vec2(.73,.81);
	float broad=texture(wear,q*.069).b;
	float stain=texture(wear,q*.31).b;
	float chip=texture(wear,q*1.6).b;
	float grit=texture(wear,q*6.).b;
	vec3 c=COLOR.rgb;
	float h=.012*stain+.0024*chip+.00033*grit;
	float rough=.84;
	// Project in metres on the dominant plane. The mesh contains bevels,
	// rotated arches and both side walls in a single world-space batch.
	vec3 N = normalize((INV_VIEW_MATRIX * vec4(NORMAL,0.)).xyz);
	vec3 axis = abs(N);
	vec3 u = vec3(1.,0.,0.);
	vec3 v = vec3(0.,-1.,0.);
	if (axis.y > max(axis.x,axis.z)) {
		v = vec3(0.,0.,sign(N.y));
	} else if (axis.x > axis.z) {
		u = vec3(0.,0.,-sign(N.x));
	} else {
		u *= sign(N.z);
	}
	vec2 plane = vec2(dot(p,u),dot(p,v));
	vec2 slope = vec2(0.);
	vec2 surface = vec2(1.,rough);
	if (kind==0) {
		vec2 uv = plane*.59;
		vec3 rock = texture(wall_diff,uv).rgb;
		float moss = smoothstep(.56,.75,.49*broad+.34*stain+.17*chip+.16*exp(-abs(p.y)*2.));
		c *= mix(vec3(1.),rock*vec3(1.95,2.65,3.55),.86);
		c = mix(c,c*vec3(.29,.64,.18),moss*.84);
		surface = texture(wall_arm,uv).rg;
		slope = (texture(wall_nor,uv).rg*2.-1.)*.72;
		h *= .26;
	} else if (kind==1 || kind==2) {
		vec2 uv = plane*.62;
		vec3 dirt = texture(sand_diff,uv).rgb*vec3(1.08,.87,.64);
		surface = texture(sand_arm,uv).rg;
		slope = texture(sand_nor,uv).rg*2.-1.;
		if (kind==1) {
			float sand = smoothstep(.52,.73,broad*.53+stain*.37+chip*.1+.14*sin(p.x*1.6+p.z*.55));
			vec2 paving = plane*.84;
			c = mix(c*texture(road_diff,paving).rgb*vec3(5.,6.4,8.),dirt,sand);
			surface = mix(texture(road_arm,paving).rg,surface,sand);
			slope = mix(texture(road_nor,paving).rg*2.-1.,slope,sand);
			if (rain) {
				float wet = smoothstep(.28,.65,.66*broad+.34*stain)*(1.-sand*.74)*(1.-cover);
				c *= 1.-wet*.45;
				surface.g = mix(surface.g,.19,wet);
				slope *= 1.-wet*.82;
			}
		} else {
			float grass = smoothstep(2.65,4.35,abs(p.x)+1.4*(stain+broad-.85));
			vec2 turf = plane*.5;
			c = mix(dirt,texture(turf_diff,turf).rgb*vec3(.69,.86,.63),grass);
			surface = mix(surface,texture(turf_arm,turf).rg,grass);
			slope = mix(slope,texture(turf_nor,turf).rg*2.-1.,grass);
		}
		h *= .14;
	}else if(kind==3){
		float wood=texture(wear,p.xy*vec2(2.4,.14)).b;
		c*=.32+wood*1.4;
		h=wood*.005;
	}else if(kind==4){
		METALLIC=.72;
		rough=.42;
		h*=.24;
	}else if(kind==5){
		BACKLIGHT=c*.5;
		h*=.05;
	}
	if (kind<=2) {
		AO = surface.r;
		rough = surface.g;
		vec3 detail = u*slope.x - v*slope.y;
		NORMAL = mat3(VIEW_MATRIX)*normalize(N + detail - N*dot(N,detail));
	}
	vec3 dx=dFdx(VERTEX),dy=dFdy(VERTEX);
	vec3 rx=cross(dy,NORMAL),ry=cross(NORMAL,dx);
	float det=dot(dx,rx);
	vec3 grad=(rx*dFdx(h)+ry*dFdy(h))*sign(det)/max(abs(det),.00000001);
	NORMAL=normalize(NORMAL-clamp(grad,vec3(-.69),vec3(.69)));
	ALBEDO=c*(.38+.66*stain+.35*chip+.23*grit);
	if (embedded) {
		vec2 dxz = dFdx(p.xz), dyz = dFdy(p.xz);
		vec3 noise = vec3(texture(wear,p.xz*.097).b,texture(wear,p.xz*.43).b,texture(wear,p.xz*1.5).b);
		float drift = dot(noise,vec3(.27,.48,.25));
		float buried = 1.-smoothstep(.0,.012,height_above_soil-.032*(drift-.39));
		if (buried > 0.) {
			vec3 soil;
			vec2 arm, soil_slope;
			float stain_soil = textureGrad(wear,p.xz*.029,dxz*.029,dyz*.029).b;
			sample_soil(p.xz,noise,stain_soil,dxz,dyz,soil,arm,soil_slope);
			ALBEDO = mix(ALBEDO,soil,buried);
			AO = mix(surface.r,arm.r,buried);
			rough = mix(rough,arm.g,buried);
			vec3 soil_normal = normalize(floor_normal + vec3(soil_slope.x,0.,-soil_slope.y));
			NORMAL = normalize(mix(NORMAL,mat3(VIEW_MATRIX)*soil_normal,buried));
		}
	}
	if (embedded) {
		AO *= masonry_light(cover);
		AO_LIGHT_AFFECT = .38*cover;
		// Sheltered cobbles stay dry even at grazing angles.
		rough = mix(rough, max(rough, .78), cover);
		SPECULAR = mix(.5, .25, cover);
	}
	ROUGHNESS=rough;
}
