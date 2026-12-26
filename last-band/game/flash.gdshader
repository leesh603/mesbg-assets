shader_type canvas_item;
varying vec4 paint;
void vertex() {
	paint = COLOR;
}
void fragment() {
	COLOR = vec4(paint.rgb, step(0.4, texture(TEXTURE, UV).a) * paint.a);
}
