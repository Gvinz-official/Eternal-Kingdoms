shader_type canvas_item;
// Battlefield atmosphere drawn over the field (under the HUD): a soft
// vignette, a colour grade towards the theme's mood, warm light from the
// defenders' side and a menacing glow from the enemy side.

uniform vec4 grade_color : source_color = vec4(0.5, 0.5, 0.6, 1.0);
uniform float grade_strength = 0.12;
uniform float vignette_strength = 0.8;
uniform vec4 base_light : source_color = vec4(0.5, 0.9, 0.8, 1.0);
uniform vec4 enemy_light : source_color = vec4(0.9, 0.3, 0.15, 1.0);
uniform float side_light_strength = 0.12;
// Slow cloud shadows drifting over the field (0 = none).
uniform float cloud_strength = 0.0;
uniform vec2 cloud_drift = vec2(0.018, 0.006);

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), u.x),
		mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), u.x), u.y);
}

void fragment() {
	vec2 uv = UV;
	vec2 c = uv - vec2(0.5, 0.52);
	c.x *= 1.25;
	float vig = smoothstep(0.3, 0.92, length(c));
	vec3 col = grade_color.rgb * grade_strength;
	float alpha = grade_strength * 0.6 + vig * vignette_strength;
	// Side lights: additive-looking tint fading towards the centre.
	float left = pow(1.0 - clamp(uv.x * 2.2, 0.0, 1.0), 2.0);
	float right = pow(clamp((uv.x - 0.55) * 2.2, 0.0, 1.0), 2.0);
	vec3 side = base_light.rgb * left + enemy_light.rgb * right;
	float side_a = (left + right) * side_light_strength;
	vec3 dark = vec3(0.02, 0.01, 0.04);
	vec3 out_col = mix(col, dark, clamp(vig * vignette_strength / max(alpha, 0.001), 0.0, 1.0));
	out_col = mix(out_col, side, side_a / max(alpha + side_a, 0.001));
	float out_a = alpha + side_a;
	if (cloud_strength > 0.0) {
		vec2 q = vec2(uv.x * 1.8, uv.y) * 2.6 + TIME * cloud_drift * 2.6;
		float n = noise(q) * 0.65 + noise(q * 2.1 + 7.3) * 0.35;
		float shade = smoothstep(0.44, 0.8, n) * cloud_strength;
		out_col = mix(out_col, vec3(0.02, 0.03, 0.06), shade / max(out_a + shade, 0.001));
		out_a += shade;
	}
	COLOR = vec4(out_col, clamp(out_a, 0.0, 0.85));
}
