shader_type canvas_item;

uniform sampler2D map : filter_nearest, repeat_enable;
uniform float spin = 0.0;
uniform vec2 sun = vec2(-0.6, -0.3);

void fragment() {
	vec2 d = UV * 2.0 - 1.0;
	float r = length(d);
	if (r > 1.0) {
		discard;
	}
	float z = sqrt(1.0 - r * r);
	vec3 n = vec3(d.x, d.y, z);
	vec2 uv = vec2(fract(0.5 + atan(n.x, n.z) / 6.2832 * 1.6 + spin), clamp(0.5 + asin(n.y) / 3.1416 * 1.1, 0.0, 1.0));
	vec3 col = texture(map, uv).rgb;
	float light = dot(n, normalize(vec3(sun, 0.5)));
	float step_light = floor(clamp(light * 1.4 + 0.35, 0.0, 1.0) * 4.0) / 4.0;
	col *= 0.08 + 0.92 * step_light;
	col = mix(col, vec3(0.5, 0.75, 1.0), smoothstep(0.86, 1.0, r) * 0.5 * clamp(light + 0.4, 0.0, 1.0));
	COLOR = vec4(col, 1.0);
}
