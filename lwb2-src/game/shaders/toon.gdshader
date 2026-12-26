shader_type spatial;
render_mode cull_disabled;
uniform vec4 flash : source_color = vec4(1.0,1.0,1.0,0.0);
uniform float dim = 1.0;
uniform float ember = 1.0;
uniform vec3 ember_dir = vec3(0.80,0.30,-0.52);
varying float metal; varying vec3 base; varying vec3 rest;
void vertex(){ metal = COLOR.a; base = pow(COLOR.rgb, vec3(1.95)); base = mix(vec3(dot(base,vec3(0.3,0.59,0.11))), base, 0.74); rest = vec3(UV, UV2.x); }
float h3(vec3 p){ p = fract(p*vec3(0.1031,0.1030,0.0973)); p += dot(p,p.yxz+33.33); return fract((p.x+p.y)*p.z); }
float n3(vec3 p){ vec3 i=floor(p),f=fract(p); f=f*f*(3.0-2.0*f);
	return mix(mix(mix(h3(i),h3(i+vec3(1,0,0)),f.x),mix(h3(i+vec3(0,1,0)),h3(i+vec3(1,1,0)),f.x),f.y),mix(mix(h3(i+vec3(0,0,1)),h3(i+vec3(1,0,1)),f.x),mix(h3(i+vec3(0,1,1)),h3(i+vec3(1,1,1)),f.x),f.y),f.z); }
float band(float x, float n){ float s = x*n; float f = floor(s); return (f + smoothstep(0.38,0.62,s-f))/n; }
varying float mm; varying float glow; varying float skin;
void fragment(){
	if(!FRONT_FACING) { NORMAL = -NORMAL; }
	glow = step(0.86,metal)*step(metal,0.94); mm = smoothstep(0.6,0.75,metal)*(1.0-glow); skin = smoothstep(0.45,0.5,metal)*(1.0-smoothstep(0.5,0.55,metal));
	vec3 q = rest+20.0; float grain = n3(q*vec3(70.0)); float pit = n3(q*34.0); float weave = n3(q*vec3(58.0,9.0,58.0)); float scratch = n3(q*vec3(16.0,90.0,24.0));
	float wear = mix(0.72+0.50*weave, 0.62+0.42*pit+0.30*grain, mm); wear = mix(wear, 0.90+0.16*grain, skin);
	wear *= mix(0.55+0.62*smoothstep(0.30,0.62,n3(q*vec3(15.0,1.7,15.0))), 1.0, max(mm,smoothstep(0.1,0.25,metal))); // long folds in cloth
	vec3 al = base*wear; al *= 1.0 - mm*0.45*smoothstep(0.70,0.80,scratch);
	vec3 wr = (INV_VIEW_MATRIX*vec4(reflect(-VIEW,NORMAL),0.0)).xyz;
	al *= 1.0 + mm*(smoothstep(0.15,0.25,wr.y)*0.10 + smoothstep(0.62,0.70,wr.y)*0.22 - smoothstep(0.0,-0.15,wr.y)*0.45);
	ALBEDO = mix(al*dim, flash.rgb, flash.a);
	vec3 ev = normalize((VIEW_MATRIX*vec4(ember_dir,0.0)).xyz);
	float edge = 1.0-abs(dot(NORMAL,VIEW)); float e = smoothstep(mix(0.58,0.34,mm),mix(0.74,0.52,mm),edge)*smoothstep(0.28,0.55,dot(NORMAL,ev));
	EMISSION = vec3(1.0,0.36,0.08)*e*(0.40+0.42*mm)*dim*ember + base*glow*1.8 + flash.rgb*flash.a*0.6;
	ROUGHNESS = 1.0; SPECULAR = 0.0;
}
void light(){
	float d = dot(NORMAL,LIGHT)*0.5+0.5;
	float lit = band(clamp((d-0.36)/0.58,0.0,1.0)*mix(0.22,1.0,ATTENUATION),6.0);
	lit = mix(lit, max(lit,0.38), skin); lit = lit*lit*0.45+lit*0.55;
	DIFFUSE_LIGHT += mix(vec3(0.15,0.14,0.24), vec3(1.16,1.10,1.04), lit)*LIGHT_COLOR*0.60;
	float h = max(dot(NORMAL,normalize(LIGHT+VIEW)),0.0);
	SPECULAR_LIGHT += (smoothstep(0.88,0.92,h)*0.8+smoothstep(0.970,0.982,h)*1.5)*mm*ATTENUATION*LIGHT_COLOR*0.12*(base+0.22);
}
