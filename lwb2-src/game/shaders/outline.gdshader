shader_type spatial;
render_mode unshaded, cull_front, shadows_disabled;
global uniform float px_world;
uniform float width = 1.0;
varying vec3 c;
void vertex(){ c = pow(COLOR.rgb, vec3(1.75)); vec3 n=normalize(NORMAL); float s=length(MODEL_MATRIX[0].xyz); VERTEX += n*px_world*width/s; }
void fragment(){ ALBEDO = c*0.07 + vec3(0.006,0.004,0.006); }
