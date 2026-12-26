shader_type spatial;
global uniform float px_world;
varying vec3 w;
float h(vec2 p){ p=fract(p*vec2(123.34,456.21)); p+=dot(p,p+45.32); return fract(p.x*p.y); }
float n(vec2 p){ vec2 i=floor(p),f=fract(p); f=f*f*(3.0-2.0*f); return mix(mix(h(i),h(i+vec2(1,0)),f.x),mix(h(i+vec2(0,1)),h(i+vec2(1,1)),f.x),f.y); }
void vertex(){ w=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz; }
void fragment(){
	vec2 q=floor(w.xz/0.035)*0.035; vec2 st=floor(w.xz/vec2(0.03,0.07))*vec2(0.03,0.07);
	float big=n(q*0.45+3.0)*0.6+n(q*1.3)*0.4; float fine=h(st*3.1+0.7); float mid=n(q*4.0);
	vec3 a=vec3(0.205,0.245,0.085), b=vec3(0.285,0.315,0.115), c=vec3(0.36,0.355,0.15), dirt=vec3(0.36,0.27,0.155);
	float v=big*0.62+mid*0.25+fine*0.22; vec3 col=v<0.42?a:(v<0.60?b:c);
	float road=abs(w.x*0.86+sin(w.z*0.42+0.6)*1.3-0.2)+n(q*2.2)*0.75; if(road<1.15){ col=mix(col,dirt*(0.82+0.3*mid),road<0.92?1.0:0.55); if(fine>0.975) col*=1.2; }
	if(fine>0.993&&road>1.3) col=vec3(0.52,0.50,0.28);
	float far=smoothstep(9.0,19.0,max(abs(w.x)*1.15,abs(w.z))); col=mix(vec3(dot(col,vec3(0.3,0.59,0.11))),col,0.55)*vec3(0.80,0.76,0.80); ALBEDO=col*(1.0-far); EMISSION=vec3(0.0212,0.0144,0.0194)*far; ROUGHNESS=1.0; SPECULAR=0.0;
}
void light(){ float l=mix(0.42,1.0,ATTENUATION); DIFFUSE_LIGHT+=mix(vec3(0.30,0.33,0.50),vec3(1.05,1.0,0.88),l)*LIGHT_COLOR*0.36; }
