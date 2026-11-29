shader_type canvas_item;

uniform sampler2D screen: hint_screen_texture, filter_linear;
uniform float gray: hint_range(0.0, 1.0) = 0.0;
uniform float dark: hint_range(0.0, 1.0) = 0.0;

void fragment() {
	vec3 c = texture(screen, SCREEN_UV).rgb;
	float luma = dot(c, vec3(0.299, 0.587, 0.114));
	c = mix(c, vec3(luma), gray);
	COLOR = vec4(c * (1.0 - dark), 1.0);
}
