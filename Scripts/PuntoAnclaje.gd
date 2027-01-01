extends Area2D

@onready var spritecont: Sprite2D = $spritecont

func _ready() -> void:
	add_to_group("grapple_points")
	spritecont.visible = false
	print("Anclaje listo: ", name)
	print("Sprite encontrado: ", spritecont)

func set_grapple_selected(selected: bool) -> void:
	spritecont.visible = selected
	print("Resaltado ", name, ": ", selected)
