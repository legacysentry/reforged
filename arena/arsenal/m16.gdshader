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
 // Preserve the mids of the charcoal fabric under the arena's film grade.
 vec3 base=pow(COLOR.rgb,vec3(.62));
 float sky=first_person ? sky_light(roof_cover(CAMERA_POSITION_WORLD)) : 1.;
 AO=sky;
 vec3 fine=sample_wear(local*2.7);
 if(surface_type==1){
  // Directional brushed grain follows the animated part, including on bevels.
  vec3 brushed=sample_wear(local*vec3(3.2,3.2,.39));
  float scratches=smoothstep(.15,.37,length(fine.rg-.5))*smoothstep(.25,.55,grain.b);
  float sheen=clamp(.65*brushed.b+.35*grain.b,0.,1.);
  vec3 finish=mix(base,vec3(.21,.22,.23),scratches*.28);
  ALBEDO=finish*(.69+.66*sheen+.09*fine.b);
  METALLIC=.51*sky;
  SPECULAR=.34*sky;
  ROUGHNESS=clamp(.63-.27*sheen+.13*scratches,.29,.69);
  NORMAL=normalize(N+(grain-.5)*.11+(fine-.5)*.09+(brushed-.5)*vec3(.21,.21,.045));
 }else{
  ALBEDO=base*(.71+.62*fine.b+.1*grain.b);
  NORMAL=normalize(N+(fine-.5)*.32);
  ROUGHNESS=.84;
  SPECULAR=.23;
 }
}
