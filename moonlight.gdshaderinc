// A continuous stereographic chart of the upper hemisphere. Unlike xz / y,
// its scale stays finite all the way down to the treeline.
float sky_hash(vec2 p){
 vec3 h=fract(p.xyx*vec3(.1031,.1030,.0973));
 h+=dot(h,h.yzx+33.33);
 return fract((h.x+h.y)*h.z);
}
float sky_noise(vec2 p){
 vec2 cell=floor(p);
 vec2 f=fract(p);
 f=f*f*(3.-2.*f);
 return mix(mix(sky_hash(cell),sky_hash(cell+vec2(1,0)),f.x),
            mix(sky_hash(cell+vec2(0,1)),sky_hash(cell+1.),f.x),f.y);
}
float vapor(vec2 p){
 float n=0.;
 float gain=.54;
 for(int i=0;i<5;i++){
  n+=gain*sky_noise(p);
  p=mat2(vec2(1.63,1.22),vec2(-1.22,1.63))*p+17.1;
  gain*=.49;
 }
 return n;
}
float stars_at(vec2 uv){
 vec2 id=floor(uv);
 float seed=sky_hash(id);
 vec2 local=fract(uv)-.16-.68*vec2(sky_hash(id+2.),sky_hash(id-3.));
 float size=.035+.076*pow(seed,12.);
 return (1.-smoothstep(.0,size,length(local)))*smoothstep(.74,.97,seed);
}
vec3 moonlight(vec3 dir,float seconds){
 float y=max(dir.y,0.);
 vec2 q=dir.xz/(1.+y);
 vec3 moon=normalize(vec3(2.15,19.,-9.34));
 float d=distance(dir,moon);
 float haze=exp(-y*9.);
 vec3 sky=mix(vec3(.009,.021,.072),vec3(.056,.106,.217),exp(-y*4.));
 sky+=vec3(.18,.091,.058)*haze;
 sky+=vec3(.33,.56,.98)*(.57*exp(-d*5.)+.96*exp(-d*42.));
 float stars=stars_at(q*49.)+.48*stars_at(q*81.+8.);
 sky+=vec3(.74,.89,1.)*stars*1.35*smoothstep(.04,.23,y);
 float disc=1.-smoothstep(.0118,.0135,d);
 float maria=smoothstep(.29,.64,vapor((dir.xz-moon.xz)*121.+27.));
 sky=mix(sky,vec3(3.55,3.98,4.2)*(.54+.46*maria),disc);
 // Two layers move at different speeds. Compress cloud height near the horizon.
 vec2 flow=vec2(.045,-.012)*seconds;
 vec2 plane=q*(1.+1.9*exp(-y*3.1));
 vec2 p=plane*4.3+flow;
 float warp=vapor(p*.81+flow*.37);
 float field=vapor(p+warp*.83);
 float veil=vapor(plane*9.+flow*1.64);
 float density=smoothstep(.39,.66,field+.1*(veil-.5));
 float rim=smoothstep(.36,.5,field)*(1.-smoothstep(.5,.64,field));
 vec3 cloud=mix(vec3(.036,.054,.107),vec3(.107,.123,.179),veil);
 cloud+=rim*(vec3(.067,.098,.16)+vec3(.21,.32,.49)*exp(-d*4.));
 cloud+=vec3(.18,.1,.074)*haze;
 sky=mix(sky,cloud,density*(.93-.74*exp(-d*23.)));
 // Distant ridges merge into the violet haze behind the playable forest.
 if(dir.y<.24){
  vec2 az=normalize(dir.xz+vec2(.0001));
  float ridge=.025+.132*vapor(az*6.8)+.038*sky_noise(az*54.);
  float near_ridge=.004+.105*vapor(az*10.4+3.7)+.016*sky_noise(az*152.);
  sky=mix(sky,vec3(.067,.084,.144)+haze*.048,1.-smoothstep(ridge-.002,ridge+.002,dir.y));
  sky=mix(sky,vec3(.025,.047,.084)+.019*haze,1.-smoothstep(near_ridge-.002,near_ridge+.002,dir.y));
 }
 return sky;
}
