extends CanvasLayer

@export var camera: Camera2D

func _process(_delta: float) -> void:
	if camera == null:
		return

	$ColorRect.material.set_shader_parameter(
		"camera_position",
		camera.global_position / 100
	)
