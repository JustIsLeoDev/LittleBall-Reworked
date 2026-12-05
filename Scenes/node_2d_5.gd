
extends RadioMusical

@export_group("Pulso")
@export_range(1.0, 2.0, 0.01) var escala_maxima: float = 1.12
@export_range(0.1, 20.0, 0.1) var velocidad_retorno: float = 5.0

var escala_original: Vector2
var tiempo_pulso: float = 0.0

var intervalo_beat: float = 0.5
var ultimo_beat: int = -1
var ultima_posicion: float = 0.0

var indice_anterior: int = -1


func _ready() -> void:
	super._ready()

	escala_original = scale
	actualizar_bpm()


func actualizar_bpm() -> void:
	var datos: Array = obtener_datos_cancion()

	if datos.is_empty() or datos.size() < 4:
		return

	var bpm: float = float(datos[3])

	if bpm <= 0.0:
		return

	intervalo_beat = 60.0 / bpm

	ultimo_beat = -1
	ultima_posicion = 0.0
	tiempo_pulso = 0.0

	indice_anterior = indice_cancion


func _process(delta: float) -> void:
	# Detectar cambio de canción.
	if indice_anterior != indice_cancion:
		actualizar_bpm()

	# Obtener el reproductor de esta radio.
	var reproductor: AudioStreamPlayer2D = (
		MusicManager.reproductores_personales.get(self)
		as AudioStreamPlayer2D
	)

	if reproductor == null or not reproductor.playing:
		tiempo_pulso = move_toward(
			tiempo_pulso,
			0.0,
			velocidad_retorno * delta
		)

		actualizar_escala()
		return

	# Posición real del audio.
	var posicion: float = (
		reproductor.get_playback_position()
		+ AudioServer.get_time_since_last_mix()
	)

	# Detectar reinicio o repetición de la canción.
	if posicion < ultima_posicion - 0.1:
		ultimo_beat = -1

	# Detectar beats según el BPM.
	var beat_actual: int = int(floor(posicion / intervalo_beat))

	if beat_actual > ultimo_beat:
		tiempo_pulso = 1.0
		ultimo_beat = beat_actual

	ultima_posicion = posicion

	# Regresar a la escala original.
	tiempo_pulso = move_toward(
		tiempo_pulso,
		0.0,
		velocidad_retorno * delta
	)

	actualizar_escala()


func actualizar_escala() -> void:
	var factor: float = lerpf(
		1.0,
		escala_maxima,
		tiempo_pulso
	)

	scale = escala_original * factor
