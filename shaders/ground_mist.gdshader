shader_type canvas_item;
render_mode unshaded;

uniform float phase = 0.0;
uniform float density : hint_range(0.0, 1.0) = 0.3;
uniform vec2 seed_offset = vec2(0.0);
uniform vec4 mist_color : source_color = vec4(0.30, 0.46, 0.51, 1.0);

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float noise(vec2 p) {
	vec2 cell = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(cell), hash(cell + vec2(1.0, 0.0)), u.x),
		mix(hash(cell + vec2(0.0, 1.0)), hash(cell + vec2(1.0)), u.x), u.y);
}

void fragment() {
	vec2 drift = vec2(sin(phase), cos(phase)) * 0.6;
	vec2 p = UV * vec2(7.0, 3.0) + seed_offset + drift;
	float cloud = noise(p) * 0.6 + noise(p * 2.1 - drift) * 0.3 + noise(p * 4.3) * 0.1;
	float edge = texture(TEXTURE, UV).a;
	float opacity = edge * smoothstep(0.18, 0.75, cloud) * density;
	COLOR = vec4(mist_color.rgb, opacity);
}
