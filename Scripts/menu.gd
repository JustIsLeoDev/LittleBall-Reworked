extends CanvasLayer
@export var texture_rect: TextureRect

@onready var language_selector: OptionButton = $Control2/OptionButton
@export var objetis : Array[Node]
# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	Global.actual_player = 0
	Global.muertes = 0
	respirar_sprite(objetis)
	texture_rect.texture = Global.player_sprite_texture#preload("res://Sprites/littleball2 - copia.png")
	$Control/VBoxContainer/Label.text = "Version: " + str(Global.version)
	Global.can_pause = false
	Global.can_quit = false
	Global.can_reset = false
	Global.actual_level = "Menu"
	Global.level_text = ""
	Global.is_in_level = false
	DiscordManager.actualizar_presence(
	"LittleBall",
	"En el menú principal",
	"icon_main",
    "LittleBall"
)
	language_selector.select(Global.indice_lan)
	$Control/VBoxContainer/Label2.text = "Build: " + str(PM.session_number)
	$Control2/HBoxContainer/Play.grab_focus()
	await get_tree().create_timer(0.1).timeout
	$Opciones.queue_free()



func _on_play_pressed() -> void:
	PM.info_print("Play button")
	#get_tree().change_scene_to_file("res://Scenes/Stage1LVL1.tscn")
	
	#get_tree().change_scene_to_file("res://Scenes/Menu2.tscn")
	get_tree().change_scene_to_file("res://Scenes/test_dream_transition.tscn")
	reiniciar_valores()

func _on_quit_pressed() -> void:
	PM.info_print("Quit button")
	get_tree().quit()

func _on_estadisticas_pressed() -> void:
	get_tree().change_scene_to_file("res://Scenes/estadisticas.tscn")
func reiniciar_valores():
	Global.actual_player = 0
	Global.muertes = 0
	Global.can_pause = true
	Global.can_quit = true


func _on_option_button_item_selected(index: int) -> void:
	Global.language_item_sel(index)

func _process(delta: float) -> void:
	if Global.state_event_OG1 == 1:
		texture_rect.texture = preload("res://Sprites/bolaog1.png")
		$ColorRect.visible = true
		$Control2/Control4.visible = false
		$Control2/TextureRect2.visible = false
		$Control2/TextureRect.visible = false

		$Control/TextureRect.visible =false
	if Global.state_event_OG1 == 100:
		$ColorRect.visible = false
		$Control2/Control4.visible = false
		$Control2/TextureRect2.visible = false
		$Control2/TextureRect.visible = false
		$Control/RichTextLabel.visible = false
		$Control/TextureRect2.visible = true
		$Control/Control/TextureRect.visible = false
		$Control/TextureRect.visible =false
		MusicManager.try_play_music_por_ruta(Global.datos_canciones[13][1])
	elif Global.state_event_OG1 == 2:
		texture_rect.texture = preload("res://Sprites/bolaog2.png")
	Global.player_sprite_texture = texture_rect.texture
	delta = delta
func respirar_sprite(objetos: Array[Node]) -> void:
	for objeto in objetos:
		var escala_original: Vector3
		var propiedad: NodePath  = "scale"

		if objeto is Node3D:
			escala_original = objeto.scale

		elif objeto is Node2D or objeto is Control:
			escala_original = Vector3(objeto.scale.x, objeto.scale.y, 1.0)

		else:
			continue

		var escala_inhalar := escala_original * Vector3(0.9, 1.1, 1.0)
		var escala_exhalar := escala_original * Vector3(1.1, 0.9, 1.0)

		var tween := objeto.create_tween()
		tween.set_loops()

		if objeto is Node3D:
			tween.tween_property(objeto, propiedad, escala_inhalar, 1.5)
		else:
			tween.tween_property(objeto, propiedad, Vector2(escala_inhalar.x, escala_inhalar.y), 1.5)

		tween.tween_property(
			objeto,
			propiedad,
			Vector2(escala_exhalar.x, escala_exhalar.y) if not objeto is Node3D else escala_exhalar,
			3.0
		).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

		tween.tween_property(
			objeto,
			propiedad,
			Vector2(escala_inhalar.x, escala_inhalar.y) if not objeto is Node3D else escala_inhalar,
			3.0
		).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


func _on_opciones_pressed() -> void:
	var existente = get_tree().get_first_node_in_group("EscenaOpciones")

	if existente:
		existente.queue_free()
	else:
		var opciones = preload("res://Scenes/opciones.tscn").instantiate()
		get_tree().root.add_child(opciones)
