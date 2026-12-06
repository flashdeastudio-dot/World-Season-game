shader_type canvas_item;

uniform sampler2D baked : filter_nearest;
uniform sampler2D baked_old : filter_nearest;
uniform sampler2D turn : filter_nearest;
uniform float fade = 1.0;
uniform sampler2D data : filter_nearest;
uniform vec2 grid = vec2(176.0, 100.0);
uniform int part = 0;

void fragment() {
	vec4 col = texture(baked, UV);
	if (fade < 1.0) {
		float n = texelFetch(turn, clamp(ivec2(UV * grid), ivec2(0, 0), ivec2(int(grid.x) - 1, int(grid.y) - 1)), 0).r;
		if (n >= fade) {
			col = texture(baked_old, UV);
		}
	}
	vec2 p = UV * grid;
	vec4 v = texelFetch(data, clamp(ivec2(p), ivec2(0, 0), ivec2(int(grid.x) - 1, int(grid.y) - 1)), 0);
	int o = int(floor(v.r * 255.0 / 40.0 + 0.5));
	if (o == 4) {
		float lum = dot(col.rgb, vec3(0.3, 0.3, 0.4));
		float pulse = 0.75 + 0.35 * sin(TIME * 2.2 + p.x * 0.35 + p.y * 0.21);
		col.rgb = mix(col.rgb, col.rgb * pulse * 1.25, smoothstep(0.18, 0.4, lum));
	}
	COLOR = col;
}
