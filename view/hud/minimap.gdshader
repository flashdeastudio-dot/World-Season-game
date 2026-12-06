shader_type canvas_item;

uniform int part = 0;
uniform int body = 0;

vec3 bio_col(int b) {
	if (b == 1) return vec3(0.10, 0.26, 0.40);
	if (b == 2) return vec3(0.45, 0.70, 0.30);
	if (b == 3) return vec3(0.22, 0.50, 0.22);
	if (b == 4) return vec3(0.18, 0.34, 0.28);
	if (b == 5) return vec3(0.56, 0.58, 0.46);
	if (b == 6) return vec3(0.90, 0.95, 1.0);
	if (b == 7) return vec3(0.72, 0.70, 0.36);
	if (b == 8) return vec3(0.92, 0.78, 0.50);
	if (b == 9) return vec3(0.80, 0.70, 0.36);
	if (b == 10) return vec3(0.12, 0.44, 0.16);
	if (b == 11) return vec3(0.36, 0.44, 0.28);
	if (b == 12) return vec3(0.36, 0.32, 0.36);
	if (b == 13) return vec3(0.62, 0.62, 0.64);
	if (b == 14) return vec3(0.76, 0.40, 0.20);
	if (b == 15) return vec3(0.55, 0.58, 0.64);
	return vec3(0.08, 0.20, 0.44);
}

void fragment() {
	vec4 v = texture(TEXTURE, UV);
	int o = int(floor(v.r * 255.0 / 40.0 + 0.5));
	int c = int(floor(v.b * 255.0 + 0.5));
	int ter = c / 16;
	int bio = c - ter * 16;
	vec3 col = bio_col(bio);
	if (body == 2 && bio == 15) col = vec3(0.0, 0.0, 0.03);
	else if (body > 0 && ter == 1) col = body == 1 ? vec3(0.02, 0.03, 0.08) : (body == 2 ? vec3(0.22, 0.23, 0.26) : vec3(0.30, 0.12, 0.08));
	if (body == 0 && part == 3 && bio != 8 && bio != 9 && bio != 10 && ter != 1) col = mix(col, vec3(0.92, 0.95, 1.0), 0.5);
	if (ter == 2) col = mix(col, vec3(0.55, 0.52, 0.56), 0.5);
	if (ter != 1) col *= 0.85 + 0.3 * v.a;
	if (body == 0 && ter == 1) col = mix(col * 0.7, col * 1.4 + vec3(0.06, 0.2, 0.18), clamp(v.a / 0.1, 0.0, 1.0));
	if (o == 0) col = mix(col, vec3(1.0, 0.49, 0.71), 0.45);
	if (o == 1) col = mix(col, vec3(1.0, 0.81, 0.25), 0.45);
	if (o == 2) col = mix(col, vec3(1.0, 0.48, 0.18), 0.45);
	if (o == 3 && ter != 1) col = mix(col, vec3(0.37, 0.69, 1.0), 0.45);
	if (o == 3 && ter == 1) col = vec3(0.86, 0.92, 0.98);
	if (o == 4) col = vec3(0.16, 0.08, 0.24);
	COLOR = vec4(col, 1.0);
}
