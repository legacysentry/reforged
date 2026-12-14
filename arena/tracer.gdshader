shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;

// x runs tail to tip, y crosses the ribbon. UV2 selects the pulse and intensity.
void fragment() {
    float x = UV.x;
    float y = abs(UV.y*2.-1.);
    float spine = exp(-85.*y*y);
    float bloom = exp(-5.*y*y);
    float shape = smoothstep(0.,.11,x)*(1.-smoothstep(.88,1.,x));
    float glow = .27;
    if (UV2.x < .5) {
        float head = exp(-300.*(x-.84)*(x-.84));
        shape *= .12+.62*x+head*3.;
    } else if (UV2.x > 1.5) {
        float r2 = dot(UV-.5,UV-.5)*4.;
        spine = exp(-36.*r2);
        bloom = exp(-6.*r2);
        shape = 1.;
        glow = .43;
    }
    ALBEDO = ((.52+COLOR.rgb)*spine+COLOR.rgb*bloom*glow)*shape*UV2.y;
    ALPHA = 1.;
}
