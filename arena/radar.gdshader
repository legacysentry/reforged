shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled;
uniform int mode = 0;
uniform float gain = 1.0;
uniform float phase = 0.0;

float line(vec2 p, vec2 a, vec2 b){
 vec2 v=b-a;
 float d=distance(p,a+v*clamp(dot(p-a,v)/dot(v,v),0.,1.));
 return 1.-smoothstep(.013,.029+fwidth(d),d);
}
void fragment(){
 vec2 p=(UV-.5)*vec2(2.,-2.);
 float r=length(p);
 float a=atan(p.y,p.x);
 float beam=fract((a-phase)/6.283185);
 float scan=pow(beam,6.)*.32+smoothstep(.974,.994,beam)*.89;
 float outer=1.-smoothstep(.008,.025+fwidth(r),abs(r-.86));
 float inner=1.-smoothstep(.006,.021+fwidth(r),abs(r-.48));
 float ticks=smoothstep(.70,.98,cos(40.*a))*step(.80,r)*step(r,.9);
 float k=outer*.59+inner*.27+ticks*.7+scan*step(r,.85);
 vec3 tint=vec3(.07,.84,1.);
 if(mode!=0){
  tint=vec3(1.,.07,.012);
  k=(outer*.58+ticks*.5+scan*.2)*(.72+.28*sin(phase*3.));
  vec2 q=vec2(abs(p.x),p.y);
  if(mode==2){
   k+=line(q,vec2(0.,.61),vec2(.55,-.39))+line(q,vec2(0.,-.39),vec2(.55,-.39));
   k+=line(q,vec2(0.,.27),vec2(0.,-.083))+1.-smoothstep(.033,.06,length(q-vec2(0.,-.22)));
  }else{
   k+=1.-smoothstep(.08,.11,length(q-vec2(0.,.445)));
   k+=line(q,vec2(.13,.25),vec2(.209,-.054))+line(q,vec2(.055,.257),vec2(.055,-.13));
   k+=line(q,vec2(.036,-.104),vec2(.117,-.524));
  }
 }
 ALBEDO=tint*2.15;
 ALPHA=clamp(k*gain,0.,1.);
}
