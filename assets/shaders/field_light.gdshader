shader_type canvas_item;
render_mode blend_add;
// Additive light over the battlefield: slanted sun shafts from the upper
// left that slowly breathe, and soft sunlit patches drifting with the wind.
// Drawn under the HUD; strengths come from the battlefield theme.

uniform vec4 light_color : source_color = vec4(1.0, 0.92, 0.7, 1.0);
uniform float ray_strength = 0.0;
uniform float glow_strength = 0.0;

float hash(float x) {
	return fract(sin(x * 91.17) * 43758.5453);
}

void fragment() {
	vec2 uv = UV;
	// Shafts: bands along a diagonal, each with its own width and pulse.
	float d = uv.x * 0.8 + uv.y * 0.55;
	float rays = 0.0;
	for (int i = 0; i < 5; i++) {
		float fi = float(i);
		float centre = 0.12 + fi * 0.19 + sin(TIME * 0.05 + fi) * 0.02;
		float width = 0.025 + hash(fi + 3.0) * 0.045;
		float pulse = 0.55 + 0.45 * sin(TIME * (0.25 + hash(fi) * 0.3) + fi * 2.0);
		rays += smoothstep(width, 0.0, abs(d - centre)) * pulse;
	}
	// Stronger near the top-left, fading towards the enemy side and ground.
	float fall = clamp(1.35 - uv.x * 0.75 - uv.y * 0.45, 0.0, 1.0);
	float shafts = rays * fall * ray_strength * 1.6;
	// Warm wash in the upper-left corner where the light comes from.
	float wash = pow(clamp(1.0 - length((uv - vec2(-0.05, -0.1)) * vec2(1.0, 1.4)), 0.0, 1.0), 2.0) * glow_strength;
	COLOR = vec4(light_color.rgb * (shafts + wash), 1.0);
}
