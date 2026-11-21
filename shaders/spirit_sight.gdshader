shader_type canvas_item;

// Spirit sight overlay: the view cools, darkens and closes in softly at the edges. Overload deepens the edge
// frost; the only motion is a slow breath at high overload, switched off by reduced motion. Never flashes.
uniform float intensity : hint_range(0.0, 1.0) = 0.0;
uniform float overload : hint_range(0.0, 1.0) = 0.0;
uniform float breath : hint_range(0.0, 1.0) = 0.0;
uniform vec4 frost : source_color = vec4(0.03, 0.07, 0.09, 1.0);

void fragment() {
	vec2 centered = UV - vec2(0.5);
	float edge = smoothstep(0.22, 0.62, length(centered * vec2(1.25, 1.0)));
	float pressure = max(0.0, overload - 0.5) * 2.0;
	// Edges ~30% darker under sight (1A target), the centre stays clear; overload adds frost on top.
	float vignette = edge * (0.30 * intensity + 0.30 * pressure * (0.85 + 0.15 * breath));
	float wash = 0.10 * intensity;
	COLOR = vec4(frost.rgb, clamp(vignette + wash, 0.0, 0.75));
}
