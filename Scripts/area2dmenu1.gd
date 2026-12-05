extends Area2D

var cantidad_toques: int = 0
var toques_necesarios: int = 5

func _input_event(_viewport: Viewport, event: InputEvent, _shape_idx: int) -> void:
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
			cantidad_toques += 1

			print("Toques: ", cantidad_toques)

			if cantidad_toques >= toques_necesarios:
				evento_secreto()


func evento_secreto() -> void:
	print("¡EVENTO DESBLOQUEADO!")
