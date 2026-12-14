shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;
void fragment() {
 float y = abs(UV.y*2.-1.);
 float core = exp(-156.*y*y);
 float sheen = exp(-6.*y*y);
 float pulse = pow(.5+.5*cos(17.*UV.x-10.*TIME),6.)*UV2.x;
 ALBEDO = COLOR.rgb*(2.5*core+.32*sheen)*(1.+pulse*1.6)+vec3(.39)*core;
 ALPHA = 1.;
}
