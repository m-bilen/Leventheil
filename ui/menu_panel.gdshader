shader_type canvas_item;

void fragment() {
	COLOR = vec4(0.0, 0.0, 0.0, 0.85 * smoothstep(0.45, 0.9, UV.x));
}