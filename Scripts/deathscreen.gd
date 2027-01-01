
extends CanvasLayer

@onready var reiniciar_rchtxt: RichTextLabel = $Control2/RichTextLabel2
@onready var muerte_txt: RichTextLabel = $Control2/RichTextLabel

var activo: bool = false
var escribiendo: bool = false
var velocidad: float = 30.0
var caracteres: float = 0.0
var tiempo_espera: float = 0.0

var tween_muerte: Tween
var posicion_original: Vector2


func _ready() -> void:
	ControlManager.asignaciones_cambiadas.connect(actualizar)
	ControlManager.controlador_cambiado.connect(func(_nuevo): actualizar())

	posicion_original = muerte_txt.position
	actualizar()
	reset()


func reset() -> void:
	var fade_effect = FadeCharacter.new()
	fade_effect.bbcode = "fadein"
	reiniciar_rchtxt.install_effect(fade_effect)

	activo = false
	escribiendo = false
	caracteres = 0.0
	tiempo_espera = 0.0

	if tween_muerte and tween_muerte.is_running():
		tween_muerte.kill()

	visible = false
	muerte_txt.visible = false
	reiniciar_rchtxt.visible = false
	reiniciar_rchtxt.visible_characters = 0

	muerte_txt.position = posicion_original


func _toggle() -> void:
	activo = true
	escribiendo = true
	caracteres = 0.0
	tiempo_espera = 1.5

	visible = true
	muerte_txt.visible = true
	reiniciar_rchtxt.visible = true
	reiniciar_rchtxt.visible_characters = 0

	_animar_muerte()



func _animar_muerte() -> void:
	var inicio: Vector2 = Vector2(
		-posicion_original.x + 30,#muerte_txt.size.x,
		-posicion_original.y - 50#muerte_txt.size.y
	)

	var destino: Vector2 = posicion_original

	muerte_txt.position = inicio

	tween_muerte = create_tween()

	# Caída diagonal.
	tween_muerte.tween_property(
		muerte_txt,
		"position",
		destino,
		0.7
	).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)

	# Primer rebote: arco grande.
	tween_muerte.tween_property(
		muerte_txt,
		"position",
		destino + Vector2(0, -75),
		0.25
	).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

	tween_muerte.tween_property(
		muerte_txt,
		"position",
		destino,
		0.25
	).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)

	# Segundo rebote: arco pequeño.
	tween_muerte.tween_property(
		muerte_txt,
		"position",
		destino + Vector2(0, -30),
		0.18
	).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

	tween_muerte.tween_property(
		muerte_txt,
		"position",
		destino,
		0.18
	).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)

func _process(delta: float) -> void:
	if not activo:
		return

	if tiempo_espera > 0.0:
		tiempo_espera -= delta
		return

	if escribiendo:
		caracteres += velocidad * delta
		reiniciar_rchtxt.visible_characters = int(caracteres)

		if reiniciar_rchtxt.visible_characters >= reiniciar_rchtxt.get_total_character_count():
			reiniciar_rchtxt.visible_characters = -1
			escribiendo = false


func _input(event: InputEvent) -> void:
	if event.is_action_pressed("Reiniciar") and activo:
		reset()
		#get_tree().reload_current_scene()
func actualizar() -> void:
	reiniciar_rchtxt.clear()

	reiniciar_rchtxt.add_text(tr("TEXTREINICIAR"))

	for i in range(1, 4):
		var evento: InputEvent = ControlManager.get("Reiniciar_" + str(i))

		if evento == null:
			continue

		var icono: Texture2D = ControlManager.obtener_icono(evento)

		if icono != null:
			reiniciar_rchtxt.add_image(icono, 24, 24)
		else:
			reiniciar_rchtxt.add_text("?")

		var hay_siguiente := false

		for j in range(i + 1, 4):
			if ControlManager.get("reset_" + str(j)) != null:
				hay_siguiente = true
				break

		if hay_siguiente:
			reiniciar_rchtxt.add_text(", ")

	reiniciar_rchtxt.add_text(tr("TEXTREINICIARFINAL"))
