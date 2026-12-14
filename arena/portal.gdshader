shader_type spatial;
render_mode unshaded, cull_disabled;
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
uniform vec3 tint : source_color;
instance uniform float phase;
instance uniform float pulse;
varying vec2 p;
void vertex(){
 p=vec2(VERTEX.x/.575,VERTEX.y/.9375-1.);
}
float hash(vec2 v){
 vec3 h=fract(vec3(v.xyx)*.1031);
 h+=dot(h,h.yzx+33.33);
 return fract((h.x+h.y)*h.z);
}
float noise(vec2 v){
 vec2 a=floor(v);
 vec2 f=fract(v);
 f*=f*(3.-2.*f);
 return mix(mix(hash(a),hash(a+vec2(1.,0.)),f.x),
            mix(hash(a+vec2(0.,1.)),hash(a+vec2(1.,1.)),f.x),f.y);
}
void fragment(){
 float t=TIME+phase;
 float radius=length(p);
 float turn=5.*radius-.51*t;
 vec2 q=mat2(vec2(cos(turn),sin(turn)),vec2(-sin(turn),cos(turn)))*p;
 vec2 flow=vec2(noise(q*3.1+t*.18),noise(q*4.2-t*.16))-.5;
 float wave=noise(q*4.+flow*1.35);
 float mist=noise(q*9.+flow*3.+t*.13);
 float grainy=texture(grain,q*.18-.016*t).b;
 float curl=smoothstep(.30,.86,wave*.62+mist*.29+grainy*.09);
 float edge=smoothstep(.66,.99,radius+wave*.074-.04);
 float flame=pow(edge,3.)+pow(1.-smoothstep(.0,.13,radius),5.)*.32;
 float thread=pow(.5+.5*cos((wave+.20*mist+.027*grainy)*12.),9.);
 vec2 stars=q*17.;
 float mote=step(.93,hash(floor(stars)))*(1.-smoothstep(.015,.14,length(fract(stars)-.5)));
 vec3 hot=mix(tint,vec3(1.),.29);
 ALBEDO=tint*(.015+radius*.05+(curl*.82+thread*.42)*(.1+radius)+edge*.18)+hot*(flame*1.65+pulse*2.2+mote);
}
