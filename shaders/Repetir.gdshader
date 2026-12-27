shader_type canvas_item;

uniform float texture_scale = 1.0;

void fragment() {
	vec2 local_uv = VERTEX / TEXTURE_PIXEL_SIZE;
	vec2 tiled_uv = local_uv / vec2(textureSize(TEXTURE, 0)) * texture_scale;

	COLOR = texture(TEXTURE, tiled_uv);
}
