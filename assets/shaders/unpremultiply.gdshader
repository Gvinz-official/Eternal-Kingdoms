shader_type canvas_item;
// Draws a texture rendered into a transparent viewport (whose colours are
// premultiplied by alpha) as a normal straight-alpha texture, so modulate,
// fades and hit flashes look the same as drawing the art directly.

varying vec4 v_color;

void vertex() {
	v_color = COLOR;
}

void fragment() {
	vec4 tex = texture(TEXTURE, UV);
	COLOR = vec4(tex.rgb / max(tex.a, 0.0001), tex.a) * v_color;
}
