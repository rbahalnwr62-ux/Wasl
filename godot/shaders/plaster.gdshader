shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

uniform vec4 base_color : source_color = vec4(0.76, 0.63, 0.47, 1.0);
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
	float wall_variation = noise21(world_position.xz * 1.15);
	float plaster_grain = noise21(world_position.xz * 6.5);
	float lower_dust = 1.0 - smoothstep(0.02, 0.34, UV.y);
	vec3 plaster = base_color.rgb * (0.86 + wall_variation * 0.19 + plaster_grain * 0.045);
	plaster = mix(plaster, base_color.rgb * 0.72, lower_dust * 0.13);
	ALBEDO = plaster;
	ROUGHNESS = 0.93;
	SPECULAR = 0.14;
}
