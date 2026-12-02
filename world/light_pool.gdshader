shader_type spatial;
render_mode blend_add, unshaded, depth_draw_never, shadows_disabled, fog_disabled, cull_disabled;

uniform vec3 color: source_color = vec3(1.0, 0.9, 0.72);
uniform float strength = 0.2;

void fragment() {
	float d = clamp(length(UV - 0.5) * 2.0, 0.0, 1.0);
	float glow = pow(1.0 - d, 2.5);
	ALBEDO = color * glow * strength;
}