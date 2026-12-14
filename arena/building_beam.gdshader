shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;
void fragment() {
 float y = UV.y*2.-1.;
 if (UV2.x>.5) {
  // Metres from the beacon. A bright leading edge fades into a trailing wake.
  float age = UV2.y;
  float travel = age*4.8-UV.x;
  float phase = mod(travel+.19,2.4)-.19;
  float head = exp(-phase*phase*73.);
  float wake = smoothstep(-.075,.07,phase)*(1.-smoothstep(.07,.77,phase));
  float wave = .32*sin(UV.x*8.-age*11.);
  float strands = exp(-320.*pow(abs(abs(y)-abs(wave)),2.));
  float core = exp(-390.*y*y);
  float halo = exp(-6.*y*y);
  float front = smoothstep(-.19,.015,travel);
  vec3 team = COLOR.rgb;
  vec3 light = mix(team,vec3(1.),.51);
  ALBEDO = front*(team*(.16*halo+.68*core+.28*strands+1.32*wake*halo)
        +light*(.29*core+head*(1.09*halo+2.7*exp(-48.*y*y))));
 } else {
  float core = exp(-156.*y*y);
  float sheen = exp(-6.*y*y);
  ALBEDO = COLOR.rgb*(2.5*core+.32*sheen)+vec3(.39)*core;
 }
 ALPHA = 1.;
}
