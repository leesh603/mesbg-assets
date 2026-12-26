shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never;
uniform vec4 color : source_color = vec4(1.0); uniform float r=1.0; uniform float fill=0.12; uniform float dash=0.0; uniform float w=0.05;
varying vec3 p;
void vertex(){ p=VERTEX; }
void fragment(){ float d=length(p.xz); float e=step(abs(d-r+w),w); if(dash>0.0) e*=step(0.45,fract(atan(p.x,p.z)/6.28318*dash+TIME*0.15)); float a=max(e,step(d,r)*fill); if(a<0.01) discard; ALBEDO=color.rgb; ALPHA=a*color.a; }
