shader_type canvas_item;

uniform sampler2D data : filter_nearest;
uniform vec2 grid = vec2(176.0, 100.0);
uniform sampler2D noise_a : filter_linear, repeat_enable;
uniform sampler2D noise_b : filter_linear, repeat_enable;
uniform sampler2D noise_c : filter_linear, repeat_enable;
uniform int part = 0;
uniform int body = 0;
uniform float disc = 48.5;
uniform bool borders = true;
uniform vec4 people_0 : source_color = vec4(1.0, 0.5, 0.7, 1.0);
uniform vec4 people_1 : source_color = vec4(1.0, 0.8, 0.25, 1.0);
uniform vec4 people_2 : source_color = vec4(1.0, 0.48, 0.18, 1.0);
uniform vec4 people_3 : source_color = vec4(0.37, 0.69, 1.0, 1.0);

float na(vec2 uv) { return texture(noise_a, uv).r; }
float nb(vec2 uv) { return clamp((texture(noise_b, uv).r - 0.5) * 1.9 + 0.5, 0.0, 1.0); }
float nc(vec2 uv) { return clamp((texture(noise_c, uv).r - 0.5) * 1.9 + 0.5, 0.0, 1.0); }

vec4 cell_at(ivec2 c) {
	ivec2 cc = clamp(c, ivec2(0, 0), ivec2(int(grid.x) - 1, int(grid.y) - 1));
	return texelFetch(data, cc, 0);
}

int owner(vec4 v) { return int(floor(v.r * 255.0 / 40.0 + 0.5)); }
int code(vec4 v) { return int(floor(v.b * 255.0 + 0.5)); }
int ter_of(vec4 v) { return code(v) / 16; }
int bio_of(vec4 v) { return code(v) - (code(v) / 16) * 16; }

bool frozen(vec4 v) {
	if (ter_of(v) != 1) return false;
	if (owner(v) == 3) return true;
	return part == 3 && bio_of(v) == 1 && v.a > 0.035;
}

float sea(vec4 v) {
	return (body == 0 && ter_of(v) == 1 && !frozen(v) && owner(v) != 4) ? 1.0 : 0.0;
}

vec4 people_col(int o) {
	if (o == 0) return people_0;
	if (o == 1) return people_1;
	if (o == 2) return people_2;
	return people_3;
}

vec3 snow(vec3 col, float n1, float n2, float amount, float t) {
	vec3 white = mix(vec3(0.84, 0.90, 0.97), vec3(0.98, 0.99, 1.0), n1);
	float cover = smoothstep(1.0 - amount - 0.08, 1.0 - amount + 0.08, n2);
	white += vec3(smoothstep(0.95, 0.98, fract(n1 * 37.0 + n2 * 11.0)) * 0.25 * (0.5 + 0.5 * sin(t * 3.0 + n1 * 20.0)));
	return mix(col, white, cover);
}

vec3 land(int bio, vec2 p, float n1, float n2, float n3, float tr, float t) {
	vec3 col = vec3(0.4, 0.6, 0.3);
	float wint = part == 3 ? 1.0 : 0.0;
	if (bio == 2) {
		col = mix(vec3(0.36, 0.62, 0.26), vec3(0.55, 0.78, 0.34), n1);
		if (part == 0) col = mix(col, vec3(1.0, 0.72, 0.86), smoothstep(0.8, 0.84, n3));
		if (part == 0) col = mix(col, vec3(1.0, 0.92, 0.45), smoothstep(0.84, 0.88, fract(n3 * 3.0)));
		if (part == 1) col = mix(col, vec3(0.70, 0.74, 0.30), 0.3);
		if (part == 2) col = mix(col, vec3(0.78, 0.62, 0.26), 0.55);
		col = mix(col, col * 0.8, smoothstep(0.72, 0.8, tr) * 0.6);
		col = snow(col, n1, n2, 0.62 * wint, t);
	} else if (bio == 3) {
		float tree = smoothstep(0.42, 0.7, tr);
		vec3 leaf = mix(vec3(0.20, 0.47, 0.20), vec3(0.32, 0.60, 0.26), n1);
		if (part == 0) leaf = mix(leaf, vec3(0.42, 0.72, 0.30), 0.4);
		if (part == 2) leaf = mix(vec3(0.78, 0.36, 0.12), vec3(0.95, 0.66, 0.18), n1);
		if (part == 3) leaf = vec3(0.36, 0.30, 0.26);
		col = mix(leaf * 0.72, leaf, tree);
		if (part == 0) col = mix(col, vec3(1.0, 0.80, 0.90), smoothstep(0.86, 0.9, n3) * tree);
		col = snow(col, n1, n2, 0.7 * wint, t);
	} else if (bio == 4) {
		float tree = smoothstep(0.38, 0.66, tr);
		col = mix(vec3(0.20, 0.33, 0.28), vec3(0.12, 0.26, 0.22), tree);
		col = mix(col, vec3(0.30, 0.42, 0.30), smoothstep(0.7, 0.9, n1) * 0.4);
		if (part == 2) col = mix(col, vec3(0.62, 0.55, 0.22), (1.0 - tree) * 0.6);
		col = snow(col, n1, n2, wint * 0.92 + 0.12, t);
		col = mix(col, vec3(0.12, 0.24, 0.20), tree * wint * 0.55);
	} else if (bio == 5) {
		col = mix(vec3(0.48, 0.52, 0.42), vec3(0.62, 0.60, 0.48), n1);
		col = mix(col, vec3(0.55, 0.38, 0.30), smoothstep(0.7, 0.8, n3) * 0.5);
		if (part == 1) col = mix(col, vec3(0.92, 0.88, 0.98), smoothstep(0.86, 0.9, n3));
		col = snow(col, n1, n2, part == 1 ? 0.12 : (part == 3 ? 1.0 : 0.5), t);
	} else if (bio == 6) {
		col = mix(vec3(0.80, 0.89, 0.97), vec3(0.97, 0.99, 1.0), n1);
		float crack = 1.0 - smoothstep(0.0, 0.03, abs(n3 - 0.5));
		col = mix(col, vec3(0.55, 0.72, 0.88), crack * 0.7);
		col += vec3(smoothstep(0.94, 0.97, n2) * 0.25 * (0.5 + 0.5 * sin(t * 3.0 + n1 * 20.0)));
	} else if (bio == 7) {
		col = mix(vec3(0.62, 0.66, 0.32), vec3(0.76, 0.74, 0.38), n1);
		float rows = sin((p.x * 0.7 + p.y * 0.3) * 5.0 + n2 * 4.0) * 0.5 + 0.5;
		col *= 0.92 + 0.08 * rows;
		if (part == 0) col = mix(col, vec3(0.45, 0.66, 0.28), 0.5);
		if (part == 1) col = mix(col, vec3(0.86, 0.74, 0.38), 0.45);
		if (part == 2) col = mix(col, vec3(0.66, 0.50, 0.28), 0.5);
		if (part == 0) col = mix(col, vec3(0.95, 0.30, 0.25), smoothstep(0.88, 0.91, n3));
		col = snow(col, n1, n2, 0.48 * wint, t);
	} else if (bio == 8) {
		float dune = sin(p.x * 1.1 + p.y * 0.45 + n2 * 9.0) * 0.5 + 0.5;
		col = mix(vec3(0.86, 0.70, 0.42), vec3(0.97, 0.86, 0.58), n1);
		col *= 0.88 + 0.16 * smoothstep(0.3, 0.9, dune);
		col = mix(col, col * 0.78, smoothstep(0.92, 0.98, dune));
		col = mix(col, vec3(0.70, 0.52, 0.36), smoothstep(0.82, 0.88, n3) * 0.6);
		if (part == 1) col *= vec3(1.06, 1.0, 0.9);
		if (part == 3) col = mix(col, vec3(0.80, 0.74, 0.66), 0.25);
	} else if (bio == 9) {
		col = mix(vec3(0.74, 0.66, 0.30), vec3(0.86, 0.76, 0.40), n1);
		if (part == 0) col = mix(col, vec3(0.50, 0.66, 0.26), 0.55);
		if (part == 1) col = mix(col, vec3(0.92, 0.72, 0.36), 0.3);
		col = mix(col, vec3(0.42, 0.50, 0.20), smoothstep(0.78, 0.84, tr) * 0.8);
	} else if (bio == 10) {
		float tree = smoothstep(0.3, 0.62, tr);
		col = mix(vec3(0.08, 0.36, 0.14), vec3(0.18, 0.54, 0.18), n1);
		col = mix(col * 0.7, col * 1.12, tree);
		col = mix(col, vec3(0.95, 0.35, 0.45), smoothstep(0.9, 0.93, n3));
		col = mix(col, vec3(1.0, 0.85, 0.25), smoothstep(0.9, 0.93, fract(n3 * 2.3)));
	} else if (bio == 11) {
		col = mix(vec3(0.32, 0.40, 0.24), vec3(0.44, 0.50, 0.28), n1);
		float pool = smoothstep(0.62, 0.68, n3);
		vec3 water = part == 3 ? vec3(0.78, 0.86, 0.92) : mix(vec3(0.22, 0.32, 0.30), vec3(0.32, 0.46, 0.44), n2);
		col = mix(col, water, pool);
		if (part == 2) col = mix(col, vec3(0.56, 0.46, 0.24), (1.0 - pool) * 0.4);
		col = snow(col, n1, n2, 0.5 * wint * (1.0 - pool), t);
	} else if (bio == 12) {
		col = mix(vec3(0.30, 0.27, 0.30), vec3(0.45, 0.40, 0.42), n1);
		col = mix(col, vec3(0.20, 0.16, 0.22), smoothstep(0.7, 0.8, n3) * 0.6);
		col = mix(col, vec3(0.55, 0.42, 0.66), smoothstep(0.92, 0.95, n2) * 0.5);
	}
	return col;
}

vec3 space_ground(int ter, int bio, vec2 p, float n1, float n2, float n3, float t) {
	vec3 col = vec3(0.0);
	if (body == 1) {
		if (ter == 1) {
			col = mix(vec3(0.01, 0.015, 0.05), vec3(0.04, 0.05, 0.12), n1);
			col += vec3(0.9, 0.92, 1.0) * smoothstep(0.975, 0.99, n3) * (0.6 + 0.4 * sin(t * 1.5 + n2 * 20.0));
			return col;
		}
		if (ter == 2) {
			return mix(vec3(0.16, 0.15, 0.17), vec3(0.32, 0.30, 0.30), n2) * (0.7 + 0.4 * smoothstep(0.4, 0.6, n3));
		}
		vec2 g = fract(p * 0.5);
		float seam = step(g.x, 0.08) + step(g.y, 0.08);
		col = mix(vec3(0.46, 0.50, 0.56), vec3(0.62, 0.66, 0.72), n1);
		col = mix(col, vec3(0.22, 0.26, 0.32), clamp(seam, 0.0, 1.0) * 0.7);
		col = mix(col, vec3(0.95, 0.75, 0.35), smoothstep(0.93, 0.97, n2) * 0.6);
		return col;
	}
	if (body == 2) {
		if (ter == 1) {
			return mix(vec3(0.17, 0.18, 0.21), vec3(0.27, 0.28, 0.31), n1) * (0.85 + 0.2 * n3);
		}
		col = mix(vec3(0.56, 0.56, 0.58), vec3(0.74, 0.74, 0.76), n1);
		col = mix(col, vec3(0.42, 0.42, 0.45), smoothstep(0.62, 0.72, n3) * 0.6);
		col += vec3(0.08) * smoothstep(0.9, 0.96, n2);
		if (ter == 2) {
			col = mix(col, vec3(0.86, 0.86, 0.88), 0.45) * (0.75 + 0.35 * smoothstep(0.4, 0.6, n2));
		}
		return col;
	}
	if (ter == 1) {
		return mix(vec3(0.24, 0.09, 0.06), vec3(0.36, 0.15, 0.09), n1) * (0.8 + 0.25 * n3);
	}
	if (bio < 13) {
		return land(bio, p, n1, n2, n3, nb(p * 0.0211), t);
	}
	col = mix(vec3(0.66, 0.32, 0.16), vec3(0.82, 0.46, 0.24), n1);
	col = mix(col, vec3(0.52, 0.22, 0.12), smoothstep(0.6, 0.75, n3) * 0.55);
	col = mix(col, vec3(0.92, 0.66, 0.42), smoothstep(0.88, 0.95, n2) * 0.4);
	if (ter == 2) {
		col = mix(col, vec3(0.30, 0.14, 0.10), 0.6) * (0.8 + 0.3 * smoothstep(0.4, 0.6, n2));
	}
	return col;
}

vec3 biome(vec4 v, vec2 p, float n1, float n2, float n3, float vs, float vc, float t) {
	float tr = nb(p * 0.0211);
	int o = owner(v);
	int ter = ter_of(v);
	int bio = bio_of(v);
	vec3 col = vec3(0.0);

	if (o == 4) {
		col = mix(vec3(0.05, 0.03, 0.08), vec3(0.20, 0.10, 0.28), vs);
		float crack = 1.0 - smoothstep(0.0, 0.018, abs(vc - 0.63));
		float pulse = 0.6 + 0.4 * sin(t * 2.0 + n1 * 8.0);
		col += vec3(0.55, 0.26, 0.95) * crack * pulse;
		col += vec3(0.35, 0.10, 0.5) * smoothstep(0.9, 0.97, n3) * pulse;
		return col;
	}

	if (body > 0) {
		return space_ground(ter, bio, p, n1, n2, n3, t);
	}

	if (ter == 1) {
		if (frozen(v)) {
			col = mix(vec3(0.78, 0.90, 0.97), vec3(0.95, 0.98, 1.0), n2);
			float crack = 1.0 - smoothstep(0.0, 0.03, abs(n3 - 0.5));
			col = mix(col, vec3(0.55, 0.74, 0.88), crack * 0.7);
		} else {
			float wave = sin(p.x * 2.6 + p.y * 1.3 + t * 2.0 + n2 * 6.0) * 0.5 + 0.5;
			float shallow = pow(clamp(v.a / 0.1, 0.0, 1.0), 1.6);
			vec3 deep = mix(vec3(0.04, 0.13, 0.34), vec3(0.07, 0.20, 0.45), n1);
			vec3 reef = mix(vec3(0.16, 0.50, 0.66), vec3(0.28, 0.68, 0.74), n1);
			if (bio == 1) {
				deep = mix(vec3(0.05, 0.15, 0.28), vec3(0.08, 0.22, 0.36), n1);
				reef = mix(vec3(0.24, 0.44, 0.54), vec3(0.34, 0.56, 0.62), n1);
			}
			col = mix(deep, reef, shallow);
			col = mix(col, vec3(0.75, 0.88, 1.0), smoothstep(0.9, 1.0, wave) * (0.25 + 0.35 * shallow));
			col += vec3(0.05, 0.08, 0.1) * smoothstep(0.82, 0.9, n3) * (1.0 - shallow);
			col = mix(col, vec3(0.62, 0.72, 0.62), smoothstep(0.86, 0.94, n2) * shallow * 0.35);
			if (bio == 1 && part == 3) col = mix(col, vec3(0.86, 0.94, 1.0), smoothstep(0.78, 0.86, n2) * 0.7);
		}
		return col;
	}

	col = land(bio, p, n1, n2, n3, tr, t);

	if (ter == 2) {
		vec3 rock = mix(vec3(0.36, 0.33, 0.31), vec3(0.58, 0.55, 0.52), n2);
		if (bio == 8 || bio == 9) rock = mix(vec3(0.56, 0.40, 0.28), vec3(0.74, 0.56, 0.38), n2);
		rock *= 0.8 + 0.3 * smoothstep(0.45, 0.55, n3);
		col = mix(col, rock, 0.7);
		float cap = (bio == 4 || bio == 5 || bio == 6 || part == 3) ? 0.45 : 0.68;
		if (bio == 8 || bio == 10) cap = 0.9;
		col = mix(col, vec3(0.96, 0.97, 1.0), smoothstep(cap, cap + 0.1, n1) * 0.85);
	}
	return col;
}

void fragment() {
	vec2 p = floor(UV * grid * 5.0) / 5.0 + 0.1;
	float t = TIME;
	float n1 = na(p * 0.0078);
	float n2 = nb(p * 0.0125);
	float n3 = nc(p * 0.0156);
	float vs = na(p * 0.0078 + vec2(t * 0.0006, -t * 0.0004));
	float vc = na(p * 0.0112 - vec2(t * 0.0003, 0.0) + vec2(0.37, 0.61));

	vec2 warp = (vec2(nb(p * 0.0055 + 0.31), nb(p * 0.0055 + vec2(0.57, 0.13))) - 0.5) * 1.4
		+ (vec2(nb(p * 0.018 + 0.71), nb(p * 0.018 + vec2(0.23, 0.89))) - 0.5) * 0.6;
	vec2 q = p - 0.5 + warp;
	vec2 base = floor(q);
	vec2 f = smoothstep(0.12, 0.88, fract(q));
	ivec2 b = ivec2(base);

	vec4 v00 = cell_at(b);
	vec4 v10 = cell_at(b + ivec2(1, 0));
	vec4 v01 = cell_at(b + ivec2(0, 1));
	vec4 v11 = cell_at(b + ivec2(1, 1));
	vec3 c00 = biome(v00, p, n1, n2, n3, vs, vc, t);
	vec3 c10 = biome(v10, p, n1, n2, n3, vs, vc, t);
	vec3 c01 = biome(v01, p, n1, n2, n3, vs, vc, t);
	vec3 c11 = biome(v11, p, n1, n2, n3, vs, vc, t);
	vec3 col = mix(mix(c00, c10, f.x), mix(c01, c11, f.x), f.y);
	float wf = mix(mix(sea(v00), sea(v10), f.x), mix(sea(v01), sea(v11), f.x), f.y);
	float beach = smoothstep(0.18, 0.36, wf) * (1.0 - smoothstep(0.42, 0.56, wf));
	vec3 sand = mix(vec3(0.90, 0.82, 0.60), vec3(0.97, 0.91, 0.72), n2);
	if (part == 3) sand = mix(sand, vec3(0.88, 0.92, 0.96), 0.35);
	float hh = mix(mix(v00.a, v10.a, f.x), mix(v01.a, v11.a, f.x), f.y);
	float lh = 0.0;
	if (ter_of(v00) != 1) lh = max(lh, v00.a);
	if (ter_of(v10) != 1) lh = max(lh, v10.a);
	if (ter_of(v01) != 1) lh = max(lh, v01.a);
	if (ter_of(v11) != 1) lh = max(lh, v11.a);
	float cliff = smoothstep(0.4, 0.5, lh);
	col = mix(col, sand, beach * 0.8 * (1.0 - cliff));
	float zone = clamp((wf - 0.16) / 0.42, 0.0, 1.0);
	float layer = floor(zone * 5.0 + (n2 - 0.5) * 0.8);
	vec3 strata = vec3(0.34, 0.27, 0.18);
	if (layer >= 1.0) strata = mix(vec3(0.58, 0.42, 0.26), vec3(0.66, 0.50, 0.30), n3);
	if (layer >= 2.0) strata = mix(vec3(0.72, 0.60, 0.42), vec3(0.78, 0.66, 0.46), n1);
	if (layer >= 3.0) strata = mix(vec3(0.46, 0.44, 0.42), vec3(0.56, 0.54, 0.50), n2);
	if (layer >= 4.0) strata = vec3(0.24, 0.24, 0.26);
	strata *= 0.92 + 0.16 * step(0.5, fract(p.x * 1.7 + n3 * 2.0));
	float face = step(0.16, wf) * (1.0 - step(0.6, wf));
	col = mix(col, strata, face * cliff);
	float depth = clamp(1.0 - hh / 0.1, 0.0, 1.0);
	float band = floor(depth * 5.0 + (n1 - 0.5) * 0.7);
	vec3 bath = vec3(0.30, 0.70, 0.76);
	if (band >= 1.0) bath = vec3(0.20, 0.55, 0.70);
	if (band >= 2.0) bath = vec3(0.13, 0.40, 0.62);
	if (band >= 3.0) bath = vec3(0.08, 0.28, 0.52);
	if (band >= 4.0) bath = vec3(0.04, 0.16, 0.38);
	float rim = 1.0 - smoothstep(0.0, 0.06, fract(depth * 5.0 + (n1 - 0.5) * 0.7));
	bath *= 1.0 - rim * 0.18;
	float sea_w = smoothstep(0.62, 0.8, wf);
	bool ice_here = frozen(v00) || frozen(v11);
	if (!ice_here && part != 3) col = mix(col, mix(col, bath, 0.72), sea_w);
	col = mix(col, col * vec3(0.93, 0.9, 0.86) + vec3(0.04, 0.03, 0.02), smoothstep(0.48, 0.66, hh) * (1.0 - sea_w) * 0.6);
	float surf = smoothstep(0.54, 0.6, wf) * (1.0 - smoothstep(0.62, 0.78, wf));
	col = mix(col, vec3(0.94, 0.98, 1.0), surf * (0.45 + 0.35 * sin(t * 2.2 + p.x * 1.7 + p.y * 1.3)));
	float gx = mix(v10.a - v00.a, v11.a - v01.a, f.y);
	float gy = mix(v01.a - v00.a, v11.a - v10.a, f.x);
	col *= clamp(1.0 + (-gx * 1.1 - gy * 0.8) * 2.4, 0.55, 1.4);
	col *= 0.86 + hh * 0.3;
	float contour = smoothstep(0.0, 0.03, abs(fract(hh * 9.0) - 0.5) - 0.46);
	col = mix(col, col * 0.78, contour * step(0.5, hh) * 0.5);

	ivec2 cc = ivec2(floor(p));
	vec4 me = cell_at(cc);
	int o = owner(me);
	if (borders && o < 4 && ter_of(me) != 1) {
		vec3 pc = people_col(o).rgb;
		col = mix(col, pc, 0.09);
		vec2 fp = fract(p);
		float edge = 0.0;
		vec4 l = cell_at(cc + ivec2(-1, 0));
		vec4 r = cell_at(cc + ivec2(1, 0));
		vec4 u = cell_at(cc + ivec2(0, -1));
		vec4 d = cell_at(cc + ivec2(0, 1));
		if (owner(l) != o && ter_of(l) != 1 && fp.x < 0.2) edge = 1.0;
		if (owner(r) != o && ter_of(r) != 1 && fp.x > 0.79) edge = 1.0;
		if (owner(u) != o && ter_of(u) != 1 && fp.y < 0.2) edge = 1.0;
		if (owner(d) != o && ter_of(d) != 1 && fp.y > 0.79) edge = 1.0;
		col = mix(col, pc * 1.05, edge * (0.5 + 0.35 * me.g));
	}
	col = floor(col * 28.0 + 0.5) / 28.0;

	col *= 0.92 + 0.12 * (n1 - 0.5) + 0.06;
	vec2 uvc = UV - 0.5;
	float alpha = 1.0;
	if (body == 2) {
		vec2 dc = p - grid * 0.5;
		float r = length(dc) / disc;
		if (r > 1.0) {
			alpha = 0.0;
		}
		float lit = clamp(dot(normalize(dc + vec2(0.001)), vec2(-0.62, -0.5)), -1.0, 1.0);
		float limb = smoothstep(0.62, 1.0, r);
		col *= 1.0 - 0.6 * limb * (0.6 - 0.4 * lit);
		col += vec3(0.1, 0.1, 0.12) * limb * max(lit, 0.0);
		col = mix(col, vec3(0.9, 0.92, 0.98), step(0.975, r) * max(lit, 0.15) * 0.6);
		col = floor(col * 24.0 + 0.5) / 24.0;
	} else {
		col *= 1.0 - dot(uvc, uvc) * 0.35;
	}
	COLOR = vec4(col, alpha);
}
