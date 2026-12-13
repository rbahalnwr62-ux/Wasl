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
	return mix(
		mix(hash21(i), hash21(i + vec2(1.0, 0.0)), f.x),
		mix(hash21(i + vec2(0.0, 1.0)), hash21(i + vec2(1.0, 1.0)), f.x),
		f.y
	);
}

void vertex() {
	world_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = world_position.xz;
	float aggregate = noise21(p * 3.6);
	float patches = noise21(p * 0.22);
	float grain = hash21(floor(p * 27.0));
	vec3 asphalt = vec3(0.105, 0.115, 0.116);
	asphalt *= 0.82 + patches * 0.28;
	asphalt += (aggregate - 0.5) * 0.075;
	asphalt += (grain - 0.5) * 0.035;
	ALBEDO = asphalt;
	ROUGHNESS = 0.94;
	SPECULAR = 0.18;
}
