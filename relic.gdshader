shader_type spatial;
render_mode cull_disabled;
uniform sampler2D wear : repeat_enable,filter_linear_mipmap_anisotropic;
uniform int surface_type;
#include "res://arena/shelter.gdshaderinc"
instance uniform bool first_person = false;
varying vec3 local;
varying vec3 weights;
void vertex(){
 local=VERTEX;
 weights=abs(NORMAL);
 if(surface_type==3){
  VERTEX.x+=.045*sin(TIME*1.65+VERTEX.x+VERTEX.z*.4)*min(VERTEX.y,4.);
 }
}
vec3 sample_wear(vec3 p){
 vec3 w=pow(weights,vec3(4.));
 w/=max(.001,w.x+w.y+w.z);
 return texture(wear,p.yz).rgb*w.x+texture(wear,p.xz).rgb*w.y+texture(wear,p.xy).rgb*w.z;
}
void fragment(){
 vec3 N=normalize(NORMAL);
 if(!FRONT_FACING)N=-N;
 vec3 grain=sample_wear(local*.59);
 float stain=sample_wear(local*.14).b;
 float rim=pow(1.-clamp(dot(N,VIEW),0.,1.),3.);
 vec3 base=COLOR.rgb;
 vec3 perturb=vec3(grain.xy-.5,grain.b-.5);
 if(surface_type==2){
  float fire=texture(wear,local.xy*.29+vec2(TIME*.04,-TIME*.28)).b;
  float facet=.38+.61*pow(abs(N.z),5.)+1.24*rim;
  ALBEDO=base*.37;
  EMISSION=base*facet*(1.12+fire*1.48+sin(local.y*8.-TIME*3.)*.21)+vec3(.68,.77,1.)*rim;
  ROUGHNESS=.14;
 }else if(surface_type==3){
  ALBEDO=base*(.74+grain.b*.81);
  NORMAL=normalize(N+perturb*.67);
  ROUGHNESS=.88;
  BACKLIGHT=base*.52;
  EMISSION=ALBEDO*vec3(.17,.24,.31)*(.68+.32*abs(N.y));
 }else{
  bool metal=surface_type==1;
  float ox=smoothstep(.35,.76,stain*.68+grain.b*.32);
  NORMAL=normalize(N+perturb*(metal?.34:.84));
  ALBEDO=base*(.31+.8*grain.b+.48*ox);
  ROUGHNESS=metal?.24+.34*(1.-ox):.78;
  METALLIC=metal?.68:.08;
  if(metal){
   vec3 refl=reflect(-VIEW,NORMAL);
   float glint=pow(max(0.,dot(refl,normalize(vec3(-.6,.65,.38)))),12.);
   EMISSION=base*(.023+.085*glint+.074*rim)+vec3(.038,.061,.092)*rim;
  }
 }
 // The held model shares materials with world props. Sample at the eye
 // so all its parts cross a doorway together, independent of animation.
 if(first_person){
  float cover=roof_cover(CAMERA_POSITION_WORLD);
  float sky=sky_light(cover);
  AO=sky*sky;
  METALLIC*=sky;
  SPECULAR=.5*sky;
  EMISSION*=1.-cover*(surface_type==2 ? .84 : .95);
 }
}
