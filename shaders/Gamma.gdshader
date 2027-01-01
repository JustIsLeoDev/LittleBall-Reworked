shader_type canvas_item;

uniform sampler2D screen_texture : hint_screen_texture, filter_linear;

uniform float gamma : hint_range(0.5, 2.0) = 1.0;

void fragment() {
	vec4 screen = texture(screen_texture, SCREEN_UV);

	screen.rgb = pow(
		max(screen.rgb, vec3(0.0)),
		vec3(1.0 / gamma)
	);

	COLOR = screen;
}
