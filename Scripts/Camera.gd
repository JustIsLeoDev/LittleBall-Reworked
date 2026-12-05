
extends Camera2D

@export var target: Node2D

enum MODE {
	STATIC,
	FOLLOWXY,
	FOLLOWX,
	FOLLOWY,
	CINEMATIC
}

@export var ID_cam: String = "Cam"
@export var cinematic_points: Array[CameraPoint] = []
@export var mode: MODE = MODE.STATIC


# ==================================================
# DEBUG FREECAM
# ==================================================

@export_group("Debug Freecam")

@export var freecam_speed: float = 800.0
@export var freecam_acceleration: float = 1.0

@export var freecam_speed_step: float = 100.0
@export var freecam_min_speed: float = 100.0
@export var freecam_max_speed: float = 50000.0

@export var freecam_zoom_step: float = 0.05
@export var freecam_min_zoom: float = 0.001
@export var freecam_max_zoom: float = 5.0

var freecam_enabled: bool = false
var freecam_previous_mode: MODE = MODE.STATIC
var freecam_previous_position: Vector2 = Vector2.ZERO
var freecam_velocity: Vector2 = Vector2.ZERO

var freecam_previous_zoom: Vector2 = Vector2.ONE
var freecam_previous_base_zoom: Vector2 = Vector2.ONE
var freecam_previous_speed: float = 800.0
var freecam_previous_rotation: float = 0.0
var freecam_previous_offset: Vector2 = Vector2.ZERO


# ==================================================
# DRUNK EFFECT
# ==================================================

@export_group("Drunk Effect")
@export var drunk_enabled: bool = false
@export_range(0.0, 3.0, 0.1) var drunk_intensity: float = 1.0
@export_range(0.1, 5.0, 0.1) var drunk_speed: float = 1.0
@export_range(0.0, 30.0, 0.5) var drunk_rotation_degrees: float = 3.0
@export_range(0.0, 50.0, 1.0) var drunk_movement: float = 12.0
@export_range(0.0, 0.1, 0.005) var drunk_zoom_amount: float = 0.015


# ==================================================
# DRUNK WINDOW
# ==================================================

@export_group("Drunk Window")
@export var drunk_window_enabled: bool = false
@export_range(0.0, 50.0, 1.0) var drunk_window_movement: float = 8.0
@export_range(0.1, 5.0, 0.1) var drunk_window_speed: float = 0.8

var drunk_time: float = 0.0
var drunk_offset: Vector2 = Vector2.ZERO
var base_zoom: Vector2 = Vector2.ONE
var base_rotation: float = 0.0

var window_time: float = 0.0
var window_base_position: Vector2i = Vector2i.ZERO
var window_last_position: Vector2i = Vector2i.ZERO
var window_last_offset: Vector2i = Vector2i.ZERO
var window_position_initialized: bool = false


# ==================================================
# CAMERA SHAKE
# ==================================================

var shake_intensity: float = 0.0
var time_passed: float = 0.0
var current_bpm: float = 120.0
var shake_duration: float = 0.0
var shake_timer: float = 0.0
var initial_intensity: float = 0.0
var shake_offset: Vector2 = Vector2.ZERO


# ==================================================
# CINEMATIC
# ==================================================

var cinematic_index: int = 0
var cinematic_timer: float = 0.0
var cinematic_start_position: Vector2 = Vector2.ZERO


# ==================================================
# BPM ZOOM
# ==================================================

@export_group("BPM Zoom")

@export var bpm_zoom_enabled: bool = false

@export_range(0.0, 0.2, 0.001)
var bpm_zoom_amount: float = 0.025

@export_range(0.0, 5.0, 0.01)
var bpm_zoom_intensity: float = 1.0

@export_range(0.01, 16.0, 0.01)
var bpm_zoom_beat_interval: float = 1.0

@export_range(0.1, 30.0, 0.1)
var bpm_zoom_smoothing: float = 8.0

var bpm_zoom_time: float = 0.0
var bpm_zoom_factor: float = 1.0
var bpm_zoom_applied: float = 1.0
var bpm_zoom_previous_bpm: float = -1.0


func _ready() -> void:
	if ID_cam != "Cam":
		add_to_group(str(ID_cam))
	else:
		add_to_group("Cam")

	base_zoom = zoom
	base_rotation = rotation

	window_base_position = DisplayServer.window_get_position()
	window_last_position = window_base_position
	window_position_initialized = true

	trigger_bpm_shake(80.0, 0.0, 180.0)


func _process(delta: float) -> void:
	if not freecam_enabled and bpm_zoom_applied != 1.0:
		zoom /= bpm_zoom_applied
		bpm_zoom_applied = 1.0

	if Global.debug:
		if Input.is_action_just_pressed("freecam"):
			toggle_freecam()

	if freecam_enabled:
		if bpm_zoom_applied != 1.0:
			zoom /= bpm_zoom_applied
			bpm_zoom_applied = 1.0

		process_freecam(delta)
	else:
		match mode:
			MODE.STATIC:
				pass

			MODE.FOLLOWXY:
				if is_instance_valid(target):
					global_position = target.global_position

			MODE.FOLLOWX:
				if is_instance_valid(target):
					global_position.x = target.global_position.x

			MODE.FOLLOWY:
				if is_instance_valid(target):
					global_position.y = target.global_position.y

			MODE.CINEMATIC:
				process_cinematic(delta)

	process_shake(delta)
	process_drunk(delta)
	process_drunk_window(delta)

	if not freecam_enabled:
		process_bpm_zoom(delta)
		zoom *= bpm_zoom_factor
		bpm_zoom_applied = bpm_zoom_factor

	offset = shake_offset + drunk_offset


# ==================================================
# DEBUG FREECAM
# ==================================================

func toggle_freecam() -> void:
	if not Global.debug:
		return

	freecam_enabled = not freecam_enabled

	if freecam_enabled:
		freecam_previous_mode = mode
		freecam_previous_position = global_position
		freecam_previous_zoom = zoom
		freecam_previous_base_zoom = base_zoom
		freecam_previous_speed = freecam_speed
		freecam_previous_rotation = rotation
		freecam_previous_offset = offset

		freecam_velocity = Vector2.ZERO

	else:
		mode = freecam_previous_mode
		global_position = freecam_previous_position
		zoom = freecam_previous_zoom
		base_zoom = freecam_previous_base_zoom
		freecam_speed = freecam_previous_speed
		rotation = freecam_previous_rotation
		offset = freecam_previous_offset

		freecam_velocity = Vector2.ZERO


func process_freecam(delta: float) -> void:
	var direction: Vector2 = Input.get_vector(
		"ui_left",
		"ui_right",
		"ui_up",
		"ui_down"
	)

	freecam_velocity = (
		direction
		* freecam_speed
		* freecam_acceleration
	)

	global_position += freecam_velocity * delta

	process_freecam_controls()


func process_freecam_controls() -> void:
	var zoom_modifier: bool = Input.is_key_pressed(KEY_TAB)

	if zoom_modifier:
		if Input.is_action_just_pressed("debug_plus"):
			change_freecam_zoom(1.0)

		if Input.is_action_just_pressed("debug_minus"):
			change_freecam_zoom(-1.0)
	else:
		if Input.is_action_just_pressed("debug_plus"):
			change_freecam_speed(1.0)

		if Input.is_action_just_pressed("debug_minus"):
			change_freecam_speed(-1.0)


func change_freecam_speed(direction: float) -> void:
	freecam_speed += freecam_speed_step * direction

	freecam_speed = clampf(
		freecam_speed,
		freecam_min_speed,
		freecam_max_speed
	)


func change_freecam_zoom(direction: float) -> void:
	var new_zoom: float = zoom.x + (
		freecam_zoom_step * direction
	)

	new_zoom = clampf(
		new_zoom,
		freecam_min_zoom,
		freecam_max_zoom
	)

	zoom = Vector2.ONE * new_zoom
	base_zoom = zoom


# ==================================================
# CAMERA SHAKE
# ==================================================

func process_shake(delta: float) -> void:
	shake_offset = Vector2.ZERO

	if shake_timer > 0.0:
		time_passed += delta
		shake_timer = maxf(shake_timer - delta, 0.0)

		var life_ratio: float = 0.0

		if shake_duration > 0.0:
			life_ratio = shake_timer / shake_duration

		shake_intensity = initial_intensity * life_ratio

		var beat_duration: float = 60.0 / maxf(current_bpm, 1.0)
		var period: float = beat_duration * 4.0
		var angular_frequency: float = (2.0 * PI) / period

		var horizontal_shake: float = (
			sin(time_passed * angular_frequency) * shake_intensity
		)

		shake_offset = Vector2(horizontal_shake, 0.0)
	else:
		shake_intensity = 0.0
		time_passed = 0.0


# ==================================================
# DRUNK EFFECT
# ==================================================

func process_drunk(delta: float) -> void:
	if not drunk_enabled:
		drunk_offset = Vector2.ZERO
		rotation = base_rotation
		return

	drunk_time += delta * drunk_speed

	var intensity: float = drunk_intensity

	var horizontal: float = (
		sin(drunk_time * 1.3) * drunk_movement
		+ sin(drunk_time * 0.55) * drunk_movement * 0.6
	) * intensity

	var vertical: float = (
		sin(drunk_time * 0.8 + 1.2)
		+ sin(drunk_time * 1.7)
	) * drunk_movement * 0.5 * intensity

	drunk_offset = Vector2(horizontal, vertical)

	rotation = base_rotation + deg_to_rad(
		sin(drunk_time * 0.9)
		* drunk_rotation_degrees
		* intensity
	)

	var zoom_factor: float = 1.0 + (
		sin(drunk_time * 1.1)
		* drunk_zoom_amount
		* intensity
	)

	zoom = base_zoom * zoom_factor


# ==================================================
# DRUNK WINDOW
# ==================================================

func process_drunk_window(delta: float) -> void:
	if not window_position_initialized:
		return

	var current_position: Vector2i = (
		DisplayServer.window_get_position()
	)

	if not drunk_enabled or not drunk_window_enabled:
		window_base_position = current_position
		window_last_position = current_position
		window_last_offset = Vector2i.ZERO
		return

	if DisplayServer.window_get_mode() != DisplayServer.WINDOW_MODE_WINDOWED:
		window_last_position = current_position
		return

	if current_position != window_last_position:
		var external_movement: Vector2i = (
			current_position - window_last_position
		)

		window_base_position += external_movement

	window_time += delta * drunk_window_speed

	var movement: Vector2 = Vector2(
		sin(window_time * 1.3),
		sin(window_time * 0.8)
	) * drunk_window_movement * drunk_intensity

	var new_offset: Vector2i = Vector2i(
		roundi(movement.x),
		roundi(movement.y)
	)

	var new_position: Vector2i = (
		window_base_position + new_offset
	)

	if new_position != current_position:
		DisplayServer.window_set_position(new_position)

	window_last_offset = new_offset
	window_last_position = new_position


# ==================================================
# CINEMATIC
# ==================================================

func process_cinematic(delta: float) -> void:
	if cinematic_points.is_empty():
		return

	if cinematic_index >= cinematic_points.size():
		return

	var point: CameraPoint = cinematic_points[cinematic_index]

	cinematic_timer += delta

	var progress: float = cinematic_timer / point.duration
	progress = clampf(progress, 0.0, 1.0)

	var destination: Vector2 = point.position + point.direction

	global_position = point.position.lerp(
		destination,
		progress
	)

	if progress >= 1.0:
		global_position = destination

		cinematic_index += 1
		cinematic_timer = 0.0

		if cinematic_index < cinematic_points.size():
			cinematic_start_position = (
				cinematic_points[cinematic_index].position
			)


func trigger_cinematic() -> void:
	if cinematic_points.is_empty():
		return

	cinematic_index = 0
	cinematic_timer = 0.0
	cinematic_start_position = cinematic_points[0].position

	global_position = cinematic_start_position


# ==================================================
# CAMERA BPM SHAKE
# ==================================================

func trigger_bpm_shake(
	intensity: float,
	duration: float,
	bpm: float
) -> void:
	initial_intensity = intensity
	shake_intensity = intensity
	shake_duration = maxf(duration, 0.0)
	shake_timer = shake_duration
	current_bpm = maxf(bpm, 1.0)


# ==================================================
# BPM ZOOM
# ==================================================

func process_bpm_zoom(delta: float) -> void:
	if not bpm_zoom_enabled:
		bpm_zoom_time = 0.0
		bpm_zoom_previous_bpm = -1.0

		bpm_zoom_factor = lerpf(
			bpm_zoom_factor,
			1.0,
			clampf(delta * bpm_zoom_smoothing, 0.0, 1.0)
		)
		return

	var bpm: float = clampf(
		MusicManager.bpm_actual,
		1.0,
		300.0
	)

	if not is_equal_approx(bpm, bpm_zoom_previous_bpm):
		bpm_zoom_time = 0.0
		bpm_zoom_previous_bpm = bpm

	var beat_duration: float = (
		60.0 / bpm
	) * bpm_zoom_beat_interval

	bpm_zoom_time += delta

	var phase: float = fposmod(
		bpm_zoom_time,
		beat_duration
	) / beat_duration

	var wave: float = (
		1.0 - cos(phase * TAU)
	) * 0.5

	var target_factor: float = 1.0 + (
		wave
		* bpm_zoom_amount
		* bpm_zoom_intensity
	)

	bpm_zoom_factor = lerpf(
		bpm_zoom_factor,
		target_factor,
		clampf(delta * bpm_zoom_smoothing, 0.0, 1.0)
	)
