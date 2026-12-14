shader_type spatial;
render_mode cull_disabled;
uniform sampler2D wear : repeat_enable,filter_linear_mipmap_anisotropic;
varying vec3 local;
varying vec3 axis;

void vertex() {
    local=VERTEX;
    axis=abs(NORMAL);
}

vec3 grain(vec3 p) {
    vec3 w=pow(axis,vec3(4.));
    w/=max(.001,w.x+w.y+w.z);
    return texture(wear,p.yz).rgb*w.x+texture(wear,p.xz).rgb*w.y+texture(wear,p.xy).rgb*w.z;
}

void fragment() {
    vec3 coarse=grain(local*.93);
    vec3 fine=grain(local*2.7);
    vec3 metal=pow(COLOR.rgb,vec3(.69));
    float abrasion=smoothstep(.15,.43,length(fine.xy-.5))*smoothstep(.42,.69,coarse.b);
    float rust=smoothstep(.55,.79,coarse.b)*.42;
    metal=mix(metal,vec3(.23,.095,.044),rust);
    metal=mix(metal,vec3(.52,.44,.36),abrasion*.52);
    ALBEDO=metal*(.38+fine.b*.72+coarse.b*.43);
    METALLIC=.41;
    ROUGHNESS=clamp(.65-fine.b*.25+rust*.42,.33,.79);
    SPECULAR=.31;
    NORMAL=normalize((FRONT_FACING ? NORMAL : -NORMAL)+.23*(coarse-.5)+.19*(fine-.5));
    EMISSION=ALBEDO*.072;
}
