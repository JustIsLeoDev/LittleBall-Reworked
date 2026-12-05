shader_type canvas_item;

uniform vec2 camera_position;

void fragment() {
	vec2 pos = FRAGCOORD.xy;

	pos.x += sin(camera_position.x * 0.002) * 2000.0;
	pos.y += camera_position.y;

	vec2 brick_size = vec2(64.0, 32.0);

	float row = floor(pos.y / brick_size.y);
	pos.x += step(0.5, fract(row * 0.5)) * brick_size.x * 0.5;

	vec2 grid = fract(pos / brick_size);

	float mortar = max(
		step(grid.x, 0.04),
		step(grid.y, 0.04)
	);

	vec3 color = mix(
		vec3(0.15, 0.10, 0.25),
		vec3(0.03),
		mortar
	);

	COLOR = vec4(color, 1.0);
}
