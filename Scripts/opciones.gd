extends Node


func _on_window_close_requested() -> void:
	$Window.queue_free()
	pass # Replace with function body.
