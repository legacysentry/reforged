shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;

// A single batch of camera-facing filaments. First quad is the hot core.
// Each spark gets its own arc and cooling time, driven by the rig's hit clock.
instance uniform vec2 impact_clock = vec2(0.);
varying float heat;
varying float core;
float hash(float n) {return fract(sin(n*43.124)*1763.273);}
void vertex(){
    float t=impact_clock.x;
    float i=UV2.x;
    float seed=i+impact_clock.y;
    vec2 p=UV*2.-1.;
    float depth=length(MODELVIEW_MATRIX[3].xyz);
    float size=clamp(depth*.095,1.,2.15);
    vec3 pos=MODELVIEW_MATRIX[3].xyz;
    core=1.-step(.5,i);
    if(i<.5){
        heat=1.-smoothstep(.012,.146,t);
        pos.xy+=p*(.32+t*.45)*size;
    }else{
        float a=i*2.399963+hash(seed)*.86+impact_clock.y;
        vec2 dir=vec2(cos(a),sin(a));
        float velocity=1.6+hash(seed+9.3)*5.35;
        float life=.11+hash(seed+4.1)*.20;
        float age=clamp(t/life,0.,1.);
        heat=1.-smoothstep(.12,1.,age);
        vec2 v=dir*velocity+vec2(0.,.8);
        vec2 center=v*t*(1.-t*1.52)+vec2(0.,-4.9*t*t);
        vec2 tangent=normalize(v*(1.-t*3.04)+vec2(.0001,-9.8*t));
        float length_scale=(.009+.011*velocity)*(.18+.82*heat);
        vec2 along=tangent*length_scale*p.x;
        vec2 across=vec2(-tangent.y,tangent.x)*p.y*(.009+.016*hash(seed+5.9));
        pos.xy+=(center+along+across)*size;
    }
    POSITION=PROJECTION_MATRIX*vec4(pos,1.);
}
void fragment(){
    vec2 p=UV*2.-1.;
    float r=dot(p,p);
    float shape;
    if(core>.5){
        vec2 d=abs(p);
        float star=exp(-19.*min(d.x,d.y)-3.4*max(d.x,d.y));
        shape=exp(-47.*r)*6.+exp(-5.*r)*.64+star*1.75;
    }else{
        shape=exp(-7.*p.y*p.y-2.8*p.x*p.x)*4.1;
    }
    vec3 tint=mix(vec3(1.,.092,.014),vec3(1.,.65,.18),heat*heat);
    ALBEDO=tint*shape*heat*1.95;
    ALPHA=1.;
}
