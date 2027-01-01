shader_type canvas_item;

uniform sampler2D screen_texture : hint_screen_texture, filter_linear;
uniform float brightness : hint_range(0.0, 2.0) = 1.0;

void fragment() {
	vec4 screen = texture(screen_texture, SCREEN_UV);
	COLOR = vec4(screen.rgb * brightness, screen.a);
}
