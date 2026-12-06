shader_type canvas_item;

uniform float k = 0.0;
uniform vec2 size = vec2(1280.0, 720.0);
uniform vec3 air = vec3(0.45, 0.72, 1.0);

void fragment() {
	vec2 p = (UV - 0.5) * size;
	vec2 rad = size * 0.5 * mix(1.5, 0.9, k);
	float d = length(p / rad);
	vec4 col = vec4(0.0);
	if (d < 1.0) {
		float limb = smoothstep(0.82, 1.0, d);
		col = vec4(0.02, 0.04, 0.1, limb * 0.55 * k);
		col = mix(col, vec4(air, 0.7 * k), smoothstep(0.965, 1.0, d));
	} else {
		vec2 cell = floor(FRAGCOORD.xy / 2.0);
		float h = fract(sin(dot(cell, vec2(12.9898, 78.233))) * 43758.5453);
		vec3 sky = vec3(0.01, 0.015, 0.045);
		if (h > 0.996) sky = vec3(0.9, 0.92, 1.0);
		float glow = 1.0 - smoothstep(1.0, 1.06, d);
		sky = mix(sky, air * 0.8, glow * 0.6);
		col = vec4(sky, 1.0);
	}
	COLOR = col;
}
