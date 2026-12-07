
extends Control

# LABERINTO
var columns: int = 40
var rows: int = 30
var visited: Array = []
var visible_cells: Array = []
var stack: Array[Vector2i] = []
var current_cell: Vector2i = Vector2i.ZERO
var grid: Array = []
var generation_speed: int = 8
var generating: bool = false

# TEXTURAS
var wall_texture: Texture2D
var floor_texture: Texture2D
var ceiling_texture: Texture2D

var wall_image: Image
var floor_image: Image
var ceiling_image: Image

# CÁMARA
var camera_pos: Vector2 = Vector2(0.5, 0.5)
var camera_angle: float = 0.0
var camera_fov: float = deg_to_rad(70.0)
var camera_move_speed: float = 2.0
var camera_turn_speed: float = 3.0
var previous_cell: Vector2i = Vector2i(-1, -1)
var target_cell: Vector2i = Vector2i.ZERO
var target_pos: Vector2 = Vector2.ZERO
var target_angle: float = 0.0
var camera_initialized: bool = false

# RENDERIZADO
var render_width: int = 120
var render_height: int = 90
var max_distance: float = 50.0
var render_image: Image
var render_texture: ImageTexture
var render_timer: float = 0.0
var render_interval: float = 1.0 / 20.0


func _ready() -> void:
	set_process(false)
	load_textures()
	initialize_grid()
	create_render_target()


func activar() -> void:
	print("[MAZE] Activando")
	print("[MAZE] Tamaño: ", size)

	initialize_grid()
	start_generation()
	render_timer = 0.0
	set_process(true)


func load_textures() -> void:
	wall_texture = load("res://Sprites/logo/1000081652-Photoroom.png")
	floor_texture = load("res://Sprites/logo/littleball2 - copia.png")
	ceiling_texture = load("res://Sprites/26_sin_titulo_20260712212940.png")

	wall_image = wall_texture.get_image() if wall_texture != null else null
	floor_image = floor_texture.get_image() if floor_texture != null else null
	ceiling_image = ceiling_texture.get_image() if ceiling_texture != null else null

	if wall_image == null:
		push_warning("No se pudo cargar la textura de paredes.")
	if floor_image == null:
		push_warning("No se pudo cargar la textura del piso.")
	if ceiling_image == null:
		push_warning("No se pudo cargar la textura del techo.")


func create_render_target() -> void:
	render_image = Image.create(render_width, render_height, false, Image.FORMAT_RGBA8)
	render_texture = ImageTexture.create_from_image(render_image)


func _process(delta: float) -> void:
	if generating:
		for i in range(generation_speed):
			generation_step()

			if not generating:
				break

		if not generating:
			print("[MAZE] Generación terminada")
			initialize_camera()
	else:
		update_camera(delta)

	render_timer += delta

	if render_timer >= render_interval:
		render_timer = 0.0
		render_scene()
		queue_redraw()


# GENERACIÓN

func initialize_grid() -> void:
	grid.clear()

	for y in range(rows):
		var row: Array = []
		for x in range(columns):
			row.append([true, true, true, true])
		grid.append(row)


func start_generation() -> void:
	visited.clear()
	visible_cells.clear()
	stack.clear()

	for y in range(rows):
		var visited_row: Array = []
		var visible_row: Array = []

		for x in range(columns):
			visited_row.append(false)
			visible_row.append(false)

		visited.append(visited_row)
		visible_cells.append(visible_row)

	current_cell = Vector2i.ZERO
	visited[0][0] = true
	visible_cells[0][0] = true
	generating = true


func generation_step() -> void:
	var neighbors: Array[Vector2i] = get_unvisited_neighbors(current_cell)

	if not neighbors.is_empty():
		stack.append(current_cell)

		var next_cell: Vector2i = neighbors.pick_random()

		remove_walls(current_cell, next_cell)

		current_cell = next_cell
		visited[current_cell.y][current_cell.x] = true
		visible_cells[current_cell.y][current_cell.x] = true

	elif not stack.is_empty():
		current_cell = stack.pop_back()

	else:
		generating = false


func get_unvisited_neighbors(cell: Vector2i) -> Array[Vector2i]:
	var neighbors: Array[Vector2i] = []

	var directions: Array[Vector2i] = [
		Vector2i(0, -1), Vector2i(1, 0),
		Vector2i(0, 1), Vector2i(-1, 0)
	]

	for direction in directions:
		var neighbor: Vector2i = cell + direction

		if neighbor.x < 0 or neighbor.x >= columns:
			continue
		if neighbor.y < 0 or neighbor.y >= rows:
			continue
		if visited[neighbor.y][neighbor.x]:
			continue

		neighbors.append(neighbor)

	return neighbors


func remove_walls(current: Vector2i, neighbor: Vector2i) -> void:
	var direction: Vector2i = neighbor - current

	if direction == Vector2i(0, -1):
		grid[current.y][current.x][0] = false
		grid[neighbor.y][neighbor.x][2] = false
	elif direction == Vector2i(1, 0):
		grid[current.y][current.x][1] = false
		grid[neighbor.y][neighbor.x][3] = false
	elif direction == Vector2i(0, 1):
		grid[current.y][current.x][2] = false
		grid[neighbor.y][neighbor.x][0] = false
	elif direction == Vector2i(-1, 0):
		grid[current.y][current.x][3] = false
		grid[neighbor.y][neighbor.x][1] = false


# NAVEGACIÓN

func initialize_camera() -> void:
	current_cell = Vector2i.ZERO
	camera_pos = Vector2(0.5, 0.5)
	previous_cell = Vector2i(-1, -1)
	camera_angle = 0.0
	camera_initialized = false

	choose_next_path()

	if target_cell != current_cell:
		camera_angle = target_angle
		camera_initialized = true


func choose_next_path() -> void:
	var directions: Array[Vector2i] = [
		Vector2i(0, -1), Vector2i(1, 0),
		Vector2i(0, 1), Vector2i(-1, 0)
	]

	var available: Array[Vector2i] = []

	for i in range(4):
		if not grid[current_cell.y][current_cell.x][i]:
			var neighbor: Vector2i = current_cell + directions[i]

			if neighbor.x < 0 or neighbor.x >= columns:
				continue
			if neighbor.y < 0 or neighbor.y >= rows:
				continue
			if neighbor != previous_cell:
				available.append(neighbor)

	if available.is_empty():
		for i in range(4):
			if not grid[current_cell.y][current_cell.x][i]:
				var neighbor: Vector2i = current_cell + directions[i]

				if neighbor.x >= 0 and neighbor.x < columns and neighbor.y >= 0 and neighbor.y < rows:
					available.append(neighbor)

	if available.is_empty():
		camera_initialized = false
		return

	var next_cell: Vector2i = available.pick_random()

	previous_cell = current_cell
	target_cell = next_cell
	target_pos = Vector2(target_cell) + Vector2(0.5, 0.5)

	var direction: Vector2 = Vector2(target_cell - current_cell)
	target_angle = atan2(direction.y, direction.x)


func update_camera(delta: float) -> void:
	if not camera_initialized:
		return

	var angle_difference: float = wrapf(target_angle - camera_angle, -PI, PI)

	if absf(angle_difference) > 0.03:
		camera_angle = wrapf(
			camera_angle + clampf(angle_difference, -camera_turn_speed * delta, camera_turn_speed * delta),
			-PI, PI
		)
		return

	camera_pos = camera_pos.move_toward(target_pos, camera_move_speed * delta)

	if camera_pos.distance_to(target_pos) < 0.02:
		camera_pos = target_pos
		current_cell = target_cell
		choose_next_path()


# RAYCASTING

func cast_ray(ray_dir: Vector2) -> Vector3:
	var map_x: int = floori(camera_pos.x)
	var map_y: int = floori(camera_pos.y)

	var delta_x: float = abs(1.0 / ray_dir.x) if abs(ray_dir.x) > 0.00001 else 1.0e20
	var delta_y: float = abs(1.0 / ray_dir.y) if abs(ray_dir.y) > 0.00001 else 1.0e20

	var step_x: int
	var step_y: int
	var side_x: float
	var side_y: float

	if ray_dir.x < 0.0:
		step_x = -1
		side_x = (camera_pos.x - map_x) * delta_x
	else:
		step_x = 1
		side_x = (map_x + 1.0 - camera_pos.x) * delta_x

	if ray_dir.y < 0.0:
		step_y = -1
		side_y = (camera_pos.y - map_y) * delta_y
	else:
		step_y = 1
		side_y = (map_y + 1.0 - camera_pos.y) * delta_y

	for i in range(1000):
		var distance: float
		var hit_side: int
		var old_x: int = map_x
		var old_y: int = map_y

		if side_x < side_y:
			distance = side_x
			side_x += delta_x
			map_x += step_x
			hit_side = 0

			if map_x < 0 or map_x >= columns or map_y < 0 or map_y >= rows:
				return Vector3(distance, hit_side, 0.0)

			if not visible_cells[map_y][map_x]:
				return Vector3(distance, hit_side, 0.0)

			var wall_index: int = 1 if step_x > 0 else 3

			if grid[old_y][old_x][wall_index]:
				var wall_x: float = camera_pos.y + distance * ray_dir.y
				var texture_x: float = wall_x - floor(wall_x)

				if ray_dir.x > 0.0:
					texture_x = 1.0 - texture_x

				return Vector3(distance, hit_side, texture_x)

		else:
			distance = side_y
			side_y += delta_y
			map_y += step_y
			hit_side = 1

			if map_x < 0 or map_x >= columns or map_y < 0 or map_y >= rows:
				return Vector3(distance, hit_side, 0.0)

			if not visible_cells[map_y][map_x]:
				return Vector3(distance, hit_side, 0.0)

			var wall_index: int = 2 if step_y > 0 else 0

			if grid[old_y][old_x][wall_index]:
				var wall_x: float = camera_pos.x + distance * ray_dir.x
				return Vector3(distance, hit_side, wall_x - floor(wall_x))

	return Vector3(max_distance, 0.0, 0.0)


# TEXTURAS

func get_texture_pixel(image: Image, uv: Vector2) -> Color:
	if image == null:
		return Color.BLACK

	var tex_x: int = int(fposmod(uv.x, 1.0) * image.get_width())
	var tex_y: int = int(fposmod(uv.y, 1.0) * image.get_height())

	return image.get_pixel(tex_x, tex_y)


# RENDERIZADO

func render_scene() -> void:
	var half_height: float = render_height / 2.0
	var forward: Vector2 = Vector2(cos(camera_angle), sin(camera_angle))
	var plane: Vector2 = Vector2(-forward.y, forward.x) * tan(camera_fov / 2.0)

	# PISO Y TECHO
	for y in range(render_height):
		var is_floor: bool = y >= half_height
		var row_distance: float = render_height / (2.0 * absf(y - half_height) + 0.001)

		for x in range(render_width):
			var camera_x: float = (2.0 * x / render_width) - 1.0
			var ray_dir: Vector2 = forward + plane * camera_x
			var world_pos: Vector2 = camera_pos + ray_dir * row_distance

			var cell_x: int = floori(world_pos.x)
			var cell_y: int = floori(world_pos.y)

			if cell_x < 0 or cell_x >= columns or cell_y < 0 or cell_y >= rows:
				render_image.set_pixel(x, y, Color.BLACK)
				continue

			if not visible_cells[cell_y][cell_x]:
				render_image.set_pixel(x, y, Color.BLACK)
				continue

			var uv: Vector2 = world_pos

			var pixel: Color = get_texture_pixel(
				floor_image if is_floor else ceiling_image,
				uv
			)

			var shade: float = clampf(1.0 - row_distance / max_distance, 0.2, 1.0)
			render_image.set_pixel(x, y, pixel * shade)

	# PAREDES
	if wall_image != null:
		for x in range(render_width):
			var camera_x: float = (2.0 * x / render_width) - 1.0
			var ray_dir: Vector2 = forward + plane * camera_x
			var result: Vector3 = cast_ray(ray_dir)

			var distance: float = maxf(result.x * cos(atan2(ray_dir.y, ray_dir.x) - camera_angle), 0.001)
			var side: int = int(result.y)
			var texture_x: float = result.z

			var wall_height: float = render_height / distance
			var wall_top: int = maxi(0, int((render_height - wall_height) / 2.0))
			var wall_bottom: int = mini(render_height - 1, int((render_height + wall_height) / 2.0))

			var tex_x: int = clampi(int(texture_x * wall_image.get_width()), 0, wall_image.get_width() - 1)

			for y in range(wall_top, wall_bottom + 1):
				var tex_y: int = int(
					float(y - (render_height - wall_height) / 2.0) / wall_height
					* wall_image.get_height()
				)
				tex_y = clampi(tex_y, 0, wall_image.get_height() - 1)

				var pixel: Color = wall_image.get_pixel(tex_x, tex_y)
				pixel.a = 1.0

				if side == 1:
					pixel *= 0.65

				var shade: float = clampf(1.0 - distance / max_distance, 0.2, 1.0)
				render_image.set_pixel(x, y, pixel * shade)

	render_texture.update(render_image)


func _draw() -> void:
	if render_texture != null:
		draw_texture_rect(render_texture, Rect2(Vector2.ZERO, size), false)
