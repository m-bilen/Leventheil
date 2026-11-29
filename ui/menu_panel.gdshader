shader_type canvas_item;

void fragment() {
	COLOR = vec4(0.0, 0.0, 0.0, 0.85 * (1.0 - smoothstep(0.55, 1.0, 1.0 - UV.x)));
}