shader_type canvas_item;

uniform float night = 0.0;
uniform float spin = 0.0;
uniform float flat = 1.0;

const float BAYER[16] = float[](0.0, 8.0, 2.0, 10.0, 12.0, 4.0, 14.0, 6.0, 3.0, 11.0, 1.0, 9.0, 15.0, 7.0, 13.0, 5.0);

void fragment() {
	vec2 d = UV * 2.0 - 1.0;
	float r = length(d);
	if (r > 1.0) {
		discard;
	}
	float z = sqrt(1.0 - r * r);
	vec2 uv = clamp(0.5 + d * 0.5 * (1.0 - 0.22 * z), 0.0, 1.0);
	uv.x = fract(uv.x * flat + spin);
	vec4 v = texture(TEXTURE, uv);
	int s = int(floor(v.r * 255.0 / 40.0 + 0.5));
	int c = int(floor(v.b * 255.0 + 0.5));
	int ter = c / 16;
	int bio = c - ter * 16;
	vec3 col = vec3(0.30, 0.62, 0.30);
	if (bio == 3 || bio == 10) col = vec3(0.18, 0.46, 0.20);
	if (bio == 4) col = vec3(0.18, 0.34, 0.28);
	if (bio == 5 || bio == 6) col = vec3(0.86, 0.92, 0.98);
	if (bio == 7 || bio == 9) col = vec3(0.76, 0.70, 0.36);
	if (bio == 8) col = vec3(0.92, 0.78, 0.50);
	if (bio == 11) col = vec3(0.36, 0.44, 0.28);
	if (bio == 12) col = vec3(0.36, 0.32, 0.36);
	if (s == 4) col = vec3(0.20, 0.08, 0.30);
	if (ter == 1 && s != 3) col = vec3(0.12, 0.34, 0.70);
	if (ter == 1 && s == 3) col = vec3(0.86, 0.92, 0.98);
	float light = clamp(dot(normalize(vec3(d.x, -d.y, z)), normalize(vec3(-0.5, 0.5, 0.8))), 0.0, 1.0);
	ivec2 fc = ivec2(FRAGCOORD.xy) % 4;
	float dith = (BAYER[fc.y * 4 + fc.x] + 0.5) / 16.0;
	float lv = floor((0.25 + 0.85 * light) * 5.0 + dith) / 5.0;
	col *= lv;
	float rim = floor(smoothstep(0.82, 1.0, r) * 3.0 + dith) / 3.0;
	col = mix(col, vec3(0.45, 0.7, 1.0), rim * 0.6);
	col = mix(col, vec3(0.02, 0.04, 0.14), night * 0.75);
	COLOR = vec4(col, 1.0);
}
