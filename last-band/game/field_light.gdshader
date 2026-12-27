shader_type canvas_item;
// Only the fighter pages receive a key light. Keep the reference band,
// ground, overlays, text and particle colours as authored.
varying vec4 dye;
void vertex() {
    dye = COLOR;
}
void fragment() {
    ivec2 page = textureSize(TEXTURE, 0);
    if ((page.x == 1280 && page.y == 960) || (page.x == 1600 && page.y == 1200)) {
        vec4 ink = texture(TEXTURE, UV);
        if (ink.a > .45) {
            vec4 above = texture(TEXTURE, UV - vec2(0., TEXTURE_PIXEL_SIZE.y));
            vec4 below = texture(TEXTURE, UV + vec2(0., TEXTURE_PIXEL_SIZE.y));
            vec3 weights = vec3(.25,.62,.13);
            float value = dot(ink.rgb, weights);
            float ridge = dot(ink.rgb - (above.rgb + below.rgb) * .5, weights);
            // Let the top row of ink pick up light only where backed by paint.
            float edge = (1. - above.a) * below.a * smoothstep(.10,.42,dot(below.rgb,weights));
            vec3 rgb = ink.rgb + vec3(.025,.042,.085)*(1.-value);
            rgb += vec3(.11,.087,.04)*smoothstep(.25,.85,value);
            rgb += clamp(ridge*.25,-.045,.09) + vec3(.32,.25,.16)*edge;
            COLOR = vec4(clamp(rgb,0.,1.),ink.a)*dye;
        }
    }
}
