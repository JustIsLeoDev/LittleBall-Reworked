extends CanvasLayer

@onready var rich_text_label: RichTextLabel = $Control/Panel/RichTextLabel
@onready var cbc: AudioStreamPlayer = $CBC

@export var Vel_speed: float = 20.0

var fade_effect: FadeCharacter

var character_accumulator: float = 0.0
var new_visible_characters: int = 0
var old_visible_characters: int = 0
var text_finished: bool = false

var dialogos: Dictionary = {}
var traducciones: Dictionary = {}

var dialogo_actual: String = ""
var siguiente_dialogo: String = ""


func _ready() -> void:
	
	fade_effect = FadeCharacter.new()
	fade_effect.bbcode = "fadein"
	rich_text_label.install_effect(fade_effect)

	cargar_dialogos()
	cargar_traducciones()

	MusicManager.try_play_music_por_ruta("res://Music/silent.ogg")

	mostrar_dialogo("INTRO_001")
	#hide()
func _process(delta: float) -> void:
	old_visible_characters = rich_text_label.visible_characters

	var total_characters: int = rich_text_label.get_total_character_count()

	if rich_text_label.visible_characters < total_characters and Vel_speed > 0.0:
		character_accumulator += 60.0 * delta * (Vel_speed / 100.0)

		if character_accumulator >= 1.0:
			var characters_to_add: int = int(character_accumulator)
			var start_index: int = rich_text_label.visible_characters
			var end_index: int = mini(start_index + characters_to_add, total_characters)

			var current_time: float = Time.get_ticks_msec() / 1000.0

			for i in range(start_index, end_index):
				fade_effect.tiempos_caracteres[i] = current_time

			rich_text_label.visible_characters = end_index
			character_accumulator -= end_index - start_index

	new_visible_characters = rich_text_label.visible_characters

	if new_visible_characters != old_visible_characters:
		cbc.stop()
		cbc.pitch_scale = randf_range(0.8, 1.2)
		cbc.play()

	if rich_text_label.visible_characters >= total_characters:
		if not text_finished:
			text_finished = true
			print("Todo el texto ya es visible")


func cargar_dialogos() -> void:
	var ruta: String = "res://traductions/Dialogs.csv"
	var archivo: FileAccess = FileAccess.open(ruta, FileAccess.READ)

	if archivo == null:
		push_error("No se pudo abrir: " + ruta)
		return

	var encabezado: PackedStringArray = archivo.get_csv_line()
	PM.info_print("Encabezado diálogos: " + str(encabezado))

	while not archivo.eof_reached():
		var fila: PackedStringArray = archivo.get_csv_line()

		if fila.size() < 4:
			continue

		var id: String = fila[0].strip_edges()

		dialogos[id] = {
			"personaje": fila[1],
			"text_key": fila[2],
			"siguiente": fila[3]
		}

		PM.info_print("Diálogo registrado: " + id)

	archivo.close()

	PM.satisfactory_print("Diálogos cargados: " + str(dialogos.size()))


func cargar_traducciones() -> void:
	var archivo: FileAccess = FileAccess.open("res://traductions/traduction.csv", FileAccess.READ)

	if archivo == null:
		push_error("No se pudo abrir traduction.csv")
		return

	var encabezado: PackedStringArray = archivo.get_csv_line()

	var idioma: String = TranslationServer.get_locale().substr(0, 2)
	var columna_idioma: int = encabezado.find(idioma)

	if columna_idioma == -1:
		push_error("No existe el idioma: " + idioma)
		archivo.close()
		return

	while not archivo.eof_reached():
		var fila: PackedStringArray = archivo.get_csv_line()

		if fila.size() <= columna_idioma:
			continue

		traducciones[fila[0]] = fila[columna_idioma]

	archivo.close()

	print("Traducciones cargadas: ", traducciones.size())


func mostrar_dialogo(id: String) -> void:
	if not dialogos.has(id):
		push_error("No existe el diálogo: " + id)
		return
	show()

	var datos: Dictionary = dialogos[id]

	var text_key: String = datos["text_key"]

	if not traducciones.has(text_key):
		push_error("No existe la traducción: " + text_key)
		return

	dialogo_actual = id
	siguiente_dialogo = datos["siguiente"]

	var personaje: String = datos["personaje"]
	var texto: String = traducciones[text_key]

	print("Personaje: ", personaje)
	print("Diálogo: ", id)

	rich_text_label.text = "[fadein]" + texto + "[/fadein]"

	next_message()


func avanzar_dialogo() -> void:
	if not text_finished:
		rich_text_label.visible_characters = -1
		text_finished = true
		return

	if siguiente_dialogo == "END":
		print("Conversación terminada")
		hide()
		return

	mostrar_dialogo(siguiente_dialogo)


func next_message() -> void:
	rich_text_label.visible_characters = 0

	character_accumulator = 0.0
	new_visible_characters = 0
	old_visible_characters = 0
	text_finished = false

	if fade_effect != null:
		fade_effect.tiempos_caracteres.clear()
func _input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_accept"):
		avanzar_dialogo()
