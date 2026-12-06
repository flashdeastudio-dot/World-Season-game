shader_type canvas_item;

uniform sampler2D map : filter_nearest, repeat_enable;
uniform float spin = 0.0;
uniform float night = 0.0;
uniform float span = 0.9;
uniform float depth = 2.4;

void fragment() {
	vec2 d = UV * 2.0 - 1.0;
	float r = length(d);
	if (r > 1.0) {
		discard;
	}
	float a = atan(d.x, -d.y);
	vec2 uv = vec2(fract(0.5 + a / (3.14159 * span) + spin), clamp((1.0 - r) * depth, 0.0, 0.999));
	vec3 col = texture(map, uv).rgb;
	float edge = 1.0 - r;
	col *= 0.55 + 0.45 * smoothstep(0.0, 0.08, edge);
	col = mix(col, vec3(0.45, 0.72, 1.0), (1.0 - smoothstep(0.0, 0.012, edge)) * 0.55);
	col = mix(col, vec3(0.03, 0.05, 0.14), night * 0.7);
	col = mix(col, vec3(0.02, 0.03, 0.08), smoothstep(0.3, 0.5, edge));
	COLOR = vec4(col, 1.0);
}
