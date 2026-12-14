shader_type spatial;

uniform sampler2D wear : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D wall_diff : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D wall_nor : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D wall_arm : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D sand_diff : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D sand_nor : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D sand_arm : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D turf_diff : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D turf_nor : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D turf_arm : repeat_enable, filter_linear_mipmap_anisotropic;
#include "res://arena/shelter.gdshaderinc"
#include "res://arena/soil.gdshaderinc"
varying vec3 world;
varying vec3 face;

void vertex() {
	world=VERTEX;
	face=NORMAL;
	if (abs(UV2.x-8.)<.1) {
		float h=UV.y;
		float t=TIME*7.+VERTEX.x*3.+VERTEX.z*2.;
		VERTEX.xz+=h*h*vec2(.31*sin(t-h*5.),.18*cos(t*1.6-h*7.));
		VERTEX.y+=.14*h*sin(t*1.4);
	}
}

float hash(vec2 p) {
	vec3 v=fract(p.xyx*vec3(.1031,.1030,.0973));
	v+=dot(v,v.yzx+33.33);
	return fract((v.x+v.y)*v.z);
}

float band(float x, float r) {
	return 1.-smoothstep(r,r+.007,abs(x));
}

void fragment() {
	int kind=int(UV2.x+.5);
	bool horizontal=abs(face.y)>.65;
	// BSP vertices are baked in map metres. Use the same projection across
	// neighbouring faces, including those split to fit a lightmap.
	vec3 u=horizontal ? vec3(1.,0.,0.) : normalize(vec3(-face.z,0.,face.x));
	vec3 v=horizontal ? vec3(0.,0.,1.) : vec3(0.,1.,0.);
	vec2 p=vec2(dot(world,u),dot(world,v));
	vec3 chip=texture(wear,p*.43).rgb;
	vec3 grain=texture(wear,p*.097).rgb;
	float stain=texture(wear,p*.029).b;
	float moss=smoothstep(.57,.77,stain*.5+grain.b*.4+chip.b*.1);
	vec2 size=vec2(1.12,.53);
	vec2 st=(p+.037*(grain.xy-.5)+.046*(grain.b-.5)+.015*(chip.b-.5))/size;
	st.x+=floor(st.y)*.497;
	vec2 cell=abs(fract(st)-.5);
	vec2 d=(.5-cell)*size;
	float bevel=min(min(d.x,d.y),.72*(d.x+d.y)-.016);
	float fill=smoothstep(.003,.043,bevel);
	float rand=hash(floor(st));
	float rough=.8;
	float metal=0.;
	float specular=.5;
	float h=fill*.025+.006*rand;
	vec3 col=mix(vec3(.21,.194,.18),vec3(.415,.335,.265),rand*.83+stain*.17);
	vec2 slope=vec2(0.);
	float occlusion=1.;
	if(kind==0 || kind==3 || kind==5) {
		// Cracked rock lies underneath the window and cornice embellishments.
		vec2 uv=p*.59;
		vec3 rock=texture(wall_diff,uv).rgb;
		col*=mix(vec3(1.),rock*vec3(1.95,2.65,3.55),.86);
		col=mix(col,col*vec3(.29,.64,.18),moss*.84);
		// Quoins have physical joints and a warmer, freshly cut face.
		col*=mix(vec3(.29+.57*fill),vec3(1.,.92,.8),UV2.y);
		h*=1.-UV2.y;
		vec2 arm=texture(wall_arm,uv).rg;
		occlusion=arm.r;
		rough=arm.g;
		slope=(texture(wall_nor,uv).rg*2.-1.)*.72*fill;
	} else if(kind==1 || kind==9) {
		// Continuous sandy bed. Raised cobbles use their own demo material.
		vec2 soil_arm;
		vec3 noise=vec3(grain.b,chip.b,texture(wear,p*1.5).b);
		sample_soil(p,noise,stain,dFdx(p),dFdy(p),col,soil_arm,slope);
		occlusion=soil_arm.r;
		rough=soil_arm.g;
		h=0.;
	}
	vec3 emit=vec3(0.);
	vec3 bronze=vec3(.62,.324,.09);
	vec3 iron=vec3(.16,.155,.14)*(.62+.52*chip.b);
	vec2 f=fract(UV)-.5;
	vec2 a=abs(f);
	bool joinery=kind==2 || kind==4 || kind==11 || kind==12;
	if(joinery) {
		vec2 w=UV*vec2(7.,.42);
		float vein=texture(wear,w*.4).b;
		float board=hash(vec2(floor(w.x),floor(UV.y)));
		float joint=abs(fract(w.x)-.5);
		float seam=1.-smoothstep(.006,.026,joint);
		float bevel_wood=smoothstep(.01,.085,joint);
		col=mix(vec3(.105,.041,.018),vec3(.49,.234,.079),vein);
		col*=(.79+.38*board)*(1.-seam*.82);
		// Signed distances to the perimeter, cross braces and bands.
		float frame=.413-max(a.x,a.y);
		float brace=kind!=4 ? abs(a.x-a.y)*.707-.029 : a.x-.019;
		float strap=min(abs(a.y-.295)-.026,brace);
		float edge=min(frame,strap);
		float steel=kind==4 ? 1.-smoothstep(-.002,.002,edge) : float(kind!=2);
		float lip=1.-smoothstep(-.009,.001,edge);
		float groove=1.-smoothstep(.001,.004,abs(edge+.012));
		float radius=length(vec2((fract(f.x*6.)-.5)/6.,a.y-.295));
		if(kind==12) radius=1.;
		float stud=1.-smoothstep(.011,.015,radius);
		float socket=1.-smoothstep(.016,.022,radius);
		float dome=1.-smoothstep(0.,.015,radius);
		float recess=1.-smoothstep(.0,.022,edge);
		occlusion=mix((1.-.52*recess)*(.68+.32*bevel_wood),1.,steel);
		vec3 fitting=iron*(.58+.52*lip-.32*groove);
		fitting=mix(fitting,iron*(.36+.98*stud+.52*dome),socket);
		col=mix(col,fitting,steel);
		metal=.28*steel;
		specular=mix(.13,.36,steel);
		rough=mix(.93,.68,steel);
		// Separate relief keeps the plank seams out of the iron.
		float plank=.0035*bevel_wood+.00065*vein+.001*board;
		float plate=.005+.009*lip-.002*groove;
		h=mix(plank,mix(plate,.012+.008*dome,socket),steel);
		if(kind==12) {
			col=iron*.42;
			h=0.;
		}
	} else if(kind==3) {
		// Forged clamps across the stone coping, spaced in metres.
		vec2 local=vec2((fract(p.x/1.35)-.5)*1.35,f.y);
		float clamp_band=1.-smoothstep(.082,.096,abs(local.x));
		float bolt=1.-smoothstep(.023,.031,length(vec2(local.x,abs(local.y)-.24)));
		col=mix(col*.72,iron*(1.+bolt*.7),clamp_band);
		h=mix(h,.037+bolt*.014,clamp_band);
		metal=.31*clamp_band;
		rough=mix(rough,.72,clamp_band);
	} else if(kind==5) {
		f.y=(5.53-world.y)/4.3;
		float arch=max(max(a.x-.18,f.y-.215),length(vec2(a.x+.135,min(f.y+.025,0.)*1.6))-.315);
		float rim=band(arch-.04,.038);
		float window=1.-smoothstep(-.006,0.,arch);
		float lead=max(band(f.x,.012),band(f.y-.056,.013));
		float lattice=band(fract((f.x+f.y)*8.)-.5,.028)+band(fract((f.x-f.y)*8.)-.5,.028);
		lead=max(lead,clamp(lattice*.61,0.,1.));
		float inset=max(window,rim);
		col=mix(col,iron,inset);
		slope*=1.-inset;
		emit=vec3(2.,.68,.125)*window*(1.-lead)*(.54+chip.b);
		h+=rim*.055-window*.09;
	} else if(kind==6) {
		float symbol=max(band(a.x+a.y*.67-.23,.009),band(length(f)-.119,.009));
		float trim=band(max(a.x,a.y)-.46,.01);
		col=mix(vec3(.25,.017,.041),bronze,max(symbol,trim));
		emit=symbol*vec3(1.,.32,.031);
		h=.01*symbol;
	} else if(kind==7) {
		col=bronze*.52;
		metal=.65;
	} else if(kind==10) {
		col=mix(vec3(.019,.051,.016),vec3(.135,.23,.041),grain.b*.6+chip.b*.4);
		BACKLIGHT=col*.35;
		h=0.;
	} else if(kind==8) {
		col=vec3(1.,.3,.01);
		emit=vec3(8.,3.2,.36)*clamp(1.2-UV.y,0.,1.)*vec3(1.,1.-UV.y,.86);
	}
	// Screen differentials turn the mortar and relief into metric normal detail.
	vec3 dx=dFdx(VERTEX),dy=dFdy(VERTEX);
	vec3 rx=cross(dy,NORMAL),ry=cross(NORMAL,dx);
	float det=dot(dx,rx);
	if(kind!=10 && !joinery) h+=(chip.b*.007+grain.b*.025)*((kind==0 || kind==1 || kind==9) ? .18 : 1.);
	vec3 grad=(rx*dFdx(h)+ry*dFdy(h))*sign(det)/max(abs(det),.00000001);
	// OpenGL normal maps point up along negative texture V.
	vec3 detail=mat3(VIEW_MATRIX)*(u*slope.x-v*slope.y);
	detail-=NORMAL*dot(NORMAL,detail);
	if (joinery) grad /= 1. + 1.8*length(grad);
	NORMAL=normalize(NORMAL+detail-clamp(grad,vec3(-.84),vec3(.84)));
	float cover=roof_cover(world+face*.28);
	AO=occlusion*masonry_light(cover);
	AO_LIGHT_AFFECT=.38*cover;
	metal*=1.-.35*cover;
	SPECULAR=specular*(1.-.3*cover);
	ALBEDO=(kind==1 || kind==9) ? col : col*(.52+.58*chip.b+.38*grain.b);
	ROUGHNESS=rough;
	METALLIC=metal;
	EMISSION=emit;
}
