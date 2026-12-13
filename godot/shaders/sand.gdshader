shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

varying vec3 world_position;

float hash21(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float noise21(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = hash21(i);
	float b = hash21(i + vec2(1.0, 0.0));
	float c = hash21(i + vec2(0.0, 1.0));
	float d = hash21(i + vec2(1.0, 1.0));
	return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

void vertex() {
	world_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = world_position.xz;
	float broad = noise21(p * 0.045);
	float medium = noise21(p * 0.42);
	float grain = hash21(floor(p * 13.0));
	float wind_ripple = sin((p.x + p.y * 0.58) * 1.55 + broad * 3.0) * 0.5 + 0.5;
	vec3 dark_sand = vec3(0.38, 0.255, 0.145);
	vec3 light_sand = vec3(0.76, 0.59, 0.385);
	vec3 sand = mix(dark_sand, light_sand, broad * 0.58 + medium * 0.20);
	sand = mix(sand, vec3(0.80, 0.65, 0.45), wind_ripple * 0.075);
	sand += (grain - 0.5) * 0.035;
	ALBEDO = sand;
	ROUGHNESS = 0.98;
	SPECULAR = 0.12;
}
