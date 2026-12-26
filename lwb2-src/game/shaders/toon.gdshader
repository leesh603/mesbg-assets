shader_type spatial;
render_mode cull_disabled;
uniform vec4 flash : source_color = vec4(1.0,1.0,1.0,0.0);
uniform float dim = 1.0;
varying float metal;
varying vec3 base;
void vertex(){ metal = COLOR.a; base = pow(COLOR.rgb, vec3(1.75)); base = mix(vec3(dot(base,vec3(0.3,0.59,0.11))), base, 0.84); }
float band(float x, float n){ float s = x*n; float f = floor(s); return (f + smoothstep(0.42,0.58,s-f))/n; }
void fragment(){
	if(!FRONT_FACING) { NORMAL = -NORMAL; }
	vec3 wn = (INV_VIEW_MATRIX*vec4(NORMAL,0.0)).xyz;
	vec3 r = reflect(-VIEW, NORMAL);
	vec3 wr = (INV_VIEW_MATRIX*vec4(r,0.0)).xyz;
	float m = smoothstep(0.6,0.75,metal);
	float env = smoothstep(0.15,0.25,wr.y)*0.16 + smoothstep(0.62,0.70,wr.y)*0.26 - smoothstep(0.0,-0.15,wr.y)*0.30;
	ALBEDO = mix(base*dim*(1.0+m*env), flash.rgb, flash.a);
	float rim = smoothstep(0.62,0.80,1.0-abs(dot(NORMAL,VIEW)))*smoothstep(-0.1,0.6,wn.y);
	EMISSION = base*rim*0.22*dim + flash.rgb*flash.a*0.6;
	ROUGHNESS = 1.0; SPECULAR = 0.0;
}
void light(){
	float d = dot(NORMAL,LIGHT)*0.5+0.5;
	float lit = band(clamp((d-0.30)/0.62,0.0,1.0)*mix(0.30,1.0,ATTENUATION),4.0);
	vec3 cold = vec3(0.30,0.31,0.46); vec3 warm = vec3(1.06,1.0,0.90);
	float skin = smoothstep(0.45,0.5,metal)*(1.0-smoothstep(0.5,0.55,metal));
	lit = mix(lit, max(lit,0.45), skin);
	DIFFUSE_LIGHT += mix(cold, warm, lit)*LIGHT_COLOR*0.40;
	float h = max(dot(NORMAL,normalize(LIGHT+VIEW)),0.0);
	float s = smoothstep(0.90,0.93,h)*0.9 + smoothstep(0.975,0.985,h)*1.2;
	float m = smoothstep(0.6,0.75,metal);
	SPECULAR_LIGHT += s*m*ATTENUATION*LIGHT_COLOR*0.13*(base+0.35);
}
