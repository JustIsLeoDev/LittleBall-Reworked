extends TextureRect

var cantidad_toques: int = 0

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
			cantidad_toques += 1
			print("Toques: ", cantidad_toques)
			$"../../../AudioStreamPlayer".stop()
			$"../../../AudioStreamPlayer".play()
			evento_secreto()


func evento_secreto() -> void:
	match cantidad_toques:
		12:
			print("Evento 1")
			Global.state_event_OG1 = 1
		56:
			print("Evento 2")
			Global.state_event_OG1 = 2
		100:
			print("Evento 3")
		250:
			print("EVOLETT DESBLOQUEADA")
		300:
			Global.state_event_OG1 = 100
