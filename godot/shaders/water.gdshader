shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx, cull_back;

varying vec3 world_position;

float hash21(vec2 p) {
	return fract(sin(dot(p, vec2(41.7, 289.3))) * 24634.6345);
}

float noise21(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(
		mix(hash21(i), hash21(i + vec2(1.0, 0.0)), f.x),
		mix(hash21(i + vec2(0.0, 1.0)), hash21(i + vec2(1.0, 1.0)), f.x),
		f.y
	);
}

void vertex() {
	world_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float long_wave = sin(VERTEX.x * 0.095 + TIME * 0.82) * 0.035;
	float cross_wave = sin(VERTEX.z * 0.34 - TIME * 0.63) * 0.022;
	VERTEX.y += long_wave + cross_wave;
}

void fragment() {
	vec2 p = world_position.xz;
	float ripple_a = sin(p.x * 0.40 + p.y * 0.22 - TIME * 1.25);
	float ripple_b = sin(p.x * 0.19 - p.y * 0.62 + TIME * 0.82);
	float fine_noise = noise21(p * 0.52 + vec2(TIME * 0.035, -TIME * 0.02));
	float shimmer = clamp(0.5 + ripple_a * 0.20 + ripple_b * 0.13 + fine_noise * 0.12, 0.0, 1.0);
	vec3 deep = vec3(0.018, 0.135, 0.19);
	vec3 light = vec3(0.075, 0.34, 0.39);
	vec3 water_color = mix(deep, light, shimmer);
	float bank_distance = abs(p.y + 37.0);
	float foam_noise = noise21(vec2(p.x * 0.38, TIME * 0.10 + p.y * 0.7));
	float foam = smoothstep(10.9, 12.25, bank_distance) * smoothstep(0.38, 0.78, foam_noise);
	water_color = mix(water_color, vec3(0.60, 0.68, 0.61), foam * 0.34);
	ALBEDO = water_color;
	ROUGHNESS = mix(0.22, 0.42, foam);
	METALLIC = 0.06;
	SPECULAR = 0.72;
}
