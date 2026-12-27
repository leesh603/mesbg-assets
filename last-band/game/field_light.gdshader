shader_type canvas_item;
// Only smooth the UI atlas. Fighter pages, including the last partial page,
// must show the same palette as close-ups, orders and portraits.
varying vec4 dye;
void vertex() {
    dye = COLOR;
}
void fragment() {
    ivec2 page = textureSize(TEXTURE, 0);
    if (page.x == 768 && page.y == 640) {
        vec2 px = UV * vec2(page) - .5;
        vec2 f = smoothstep(vec2(.15),vec2(.85),fract(px));
        ivec2 p = clamp(ivec2(floor(px)),ivec2(0),page-ivec2(2));
        vec4 a = mix(texelFetch(TEXTURE,p,0),texelFetch(TEXTURE,p+ivec2(1,0),0),f.x);
        vec4 b = mix(texelFetch(TEXTURE,p+ivec2(0,1),0),texelFetch(TEXTURE,p+ivec2(1),0),f.x);
        COLOR = mix(a,b,f.y)*dye;
    }
}
