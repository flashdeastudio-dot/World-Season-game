shader_type canvas_item;

uniform sampler2D screen : hint_screen_texture, filter_nearest;
uniform int mode = 0;

void fragment() {
	vec3 c = texture(screen, SCREEN_UV).rgb;
	if (mode == 0) {
		COLOR = vec4(c, 1.0);
	} else {
		mat3 to_lms = mat3(vec3(17.8824, 3.45565, 0.0299566), vec3(43.5161, 27.1554, 0.184309), vec3(4.11935, 3.86714, 1.46709));
		mat3 to_rgb = mat3(vec3(0.0809444479, -0.0102485335, -0.000365296938), vec3(-0.130504409, 0.0540193266, -0.00412161469), vec3(0.116721066, -0.113614708, 0.693511405));
		vec3 lms = to_lms * c;
		vec3 s = lms;
		if (mode == 1) {
			s = vec3(2.02344 * lms.y - 2.52581 * lms.z, lms.y, lms.z);
		} else if (mode == 2) {
			s = vec3(lms.x, 0.494207 * lms.x + 1.24827 * lms.z, lms.z);
		} else {
			s = vec3(lms.x, lms.y, -0.395913 * lms.x + 0.801109 * lms.y);
		}
		vec3 sim = to_rgb * s;
		vec3 err = c - sim;
		vec3 fix = vec3(0.0, err.r * 0.7 + err.g, err.r * 0.7 + err.b);
		COLOR = vec4(clamp(c + fix, 0.0, 1.0), 1.0);
	}
}
