
extends Node2D

@export var camera: Camera2D
@export var speed: float = 300.0
@export var margin: float = 150.0

enum LAVAMODE { LEFT, RIGHT, UP, DOWN, STOP }
@export var mode: LAVAMODE = LAVAMODE.UP

var finished: bool = false


func _ready() -> void:
	if camera == null:
		camera = get_viewport().get_camera_2d()


func _process(delta: float) -> void:
	if camera == null or finished:
		return

	var view_size: Vector2 = get_viewport_rect().size / camera.zoom
	var center: Vector2 = camera.get_screen_center_position()

	var bounds: Rect2 = Rect2(
		center - view_size / 2.0,
		view_size
	)

	var movement: float = speed * delta

	match mode:
		LAVAMODE.UP:
			global_position.y -= movement
			finished = global_position.y <= bounds.position.y - margin
			
			global_position.x = camera.position.x

		LAVAMODE.DOWN:
			global_position.y += movement
			finished = global_position.y >= bounds.end.y + margin

		LAVAMODE.LEFT:
			global_position.x -= movement
			finished = global_position.x <= bounds.position.x - margin

		LAVAMODE.RIGHT:
			global_position.x += movement
			finished = global_position.x >= bounds.end.x + margin
