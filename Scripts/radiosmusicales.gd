
extends Node2D
class_name RadioMusical


@export_group("Canción")

@export var indice_cancion: int = 0:
	set(value):
		if indice_cancion == value:
			return

		indice_cancion = value

		if is_inside_tree() and reproduciendo:
			_reemplazar_cancion()


@export var reproducir_al_iniciar: bool = true
@export var repetir: bool = true


@export_group("Audio")

@export_range(0.0, 60000.0, 100.0) var distancia: float = 300.0
@export_range(-80.0, 6.0, 0.1) var volumen_db: float = 0.0

@export_group("Efecto Doppler")

@export var efecto_doppler: bool = false

# Nodo que escucha la radio (normalmente el jugador).
@export var objetivo_doppler: Node2D

# Velocidad aproximada de propagación del sonido.
@export_range(100.0, 5000.0, 50.0)
var velocidad_sonido: float = 1200.0

# Límites de pitch.
@export_range(0.1, 2.0, 0.05)
var pitch_minimo: float = 0.7

@export_range(0.1, 3.0, 0.05)
var pitch_maximo: float = 1.3

# Velocidad máxima relativa considerada.
@export var velocidad_relativa_maxima: float = 300.0

# Suavizado del cambio.
@export var suavizado_pitch: float = 8.0


var distancia_anterior: float = 0.0
var pitch_actual: float = 1.0
var reproduciendo: bool = false
var reproductor_disponible: bool = false


func _ready() -> void:
	if objetivo_doppler != null:
		distancia_anterior = global_position.distance_to(
			objetivo_doppler.global_position
		)

	if reproducir_al_iniciar:
		reproducir()


# --------------------------------------------------
# INFORMACIÓN DE LA CANCIÓN
# --------------------------------------------------

func obtener_datos_cancion() -> Array:
	if indice_cancion < 0 or indice_cancion >= Global.datos_canciones.size():
		push_warning("RadioMusical: El índice de canción no existe.")
		return []

	return Global.datos_canciones[indice_cancion]


func obtener_titulo() -> String:
	var datos: Array = obtener_datos_cancion()

	if datos.is_empty():
		return ""

	return str(datos[0])


func obtener_ruta() -> String:
	var datos: Array = obtener_datos_cancion()

	if datos.is_empty():
		return ""

	return str(datos[1])


# --------------------------------------------------
# CARGA Y CONFIGURACIÓN
# --------------------------------------------------

func _obtener_stream() -> AudioStream:
	var ruta: String = obtener_ruta()

	if ruta.is_empty():
		return null

	if not ResourceLoader.exists(ruta):
		push_warning("RadioMusical: No existe el archivo: " + ruta)
		return null

	var stream: AudioStream = load(ruta) as AudioStream

	if stream == null:
		push_warning("RadioMusical: No se pudo cargar " + ruta)
		return null

	stream = stream.duplicate() as AudioStream

	if stream is AudioStreamOggVorbis:
		var ogg: AudioStreamOggVorbis = stream as AudioStreamOggVorbis
		ogg.loop = repetir

	return stream


# --------------------------------------------------
# REPRODUCCIÓN
# --------------------------------------------------

func reproducir() -> void:
	if reproduciendo:
		return

	if Global.music_bypass:
		return

	var stream: AudioStream = _obtener_stream()

	if stream == null:
		return

	MusicManager.play_personal_music(
		stream,
		self,
		distancia,
		volumen_db
	)

	reproduciendo = true
	reproductor_disponible = true

	print("Radio reproduciendo: ", obtener_titulo())


func _reemplazar_cancion() -> void:
	if Global.music_bypass:
		return

	var stream: AudioStream = _obtener_stream()

	if stream == null:
		detener()
		return

	# MusicManager reutiliza el reproductor de esta radio.
	# Al asignar el nuevo stream y llamar a play(), comienza desde cero.
	MusicManager.play_personal_music(
		stream,
		self,
		distancia,
		volumen_db
	)

	print("Radio cambió a: ", obtener_titulo())


func detener() -> void:
	if not reproduciendo:
		return

	MusicManager.stop_personal_music(self)

	reproduciendo = false
	reproductor_disponible = false


func alternar() -> void:
	if reproduciendo:
		detener()
	else:
		reproducir()


# --------------------------------------------------
# CONTROL DE CANCIÓN
# --------------------------------------------------

func cambiar_cancion(nuevo_indice: int) -> void:
	indice_cancion = nuevo_indice


# --------------------------------------------------
# LIMPIEZA
# --------------------------------------------------

func _exit_tree() -> void:
	if reproduciendo:
		MusicManager.stop_personal_music(self)
func _physics_process(delta: float) -> void:
	if not efecto_doppler:
		return

	if not reproduciendo:
		return

	if not is_instance_valid(objetivo_doppler):
		return

	_actualizar_doppler(delta)


func _actualizar_doppler(delta: float) -> void:
	var distancia_actual: float = global_position.distance_to(
		objetivo_doppler.global_position
	)

	# Positivo = acercándose.
	# Negativo = alejándose.
	var velocidad_relativa: float = (
		distancia_anterior - distancia_actual
	) / maxf(delta, 0.001)

	distancia_anterior = distancia_actual

	velocidad_relativa = clampf(
		velocidad_relativa,
		-velocidad_relativa_maxima,
		velocidad_relativa_maxima
	)

	# Fórmula Doppler.
	var pitch_objetivo: float = velocidad_sonido / (
		velocidad_sonido - velocidad_relativa
	)

	pitch_objetivo = clampf(
		pitch_objetivo,
		pitch_minimo,
		pitch_maximo
	)

	# Evitar cambios bruscos.
	pitch_actual = lerpf(
		pitch_actual,
		pitch_objetivo,
		1.0 - exp(-suavizado_pitch * delta)
	)

	MusicManager.set_personal_pitch(self, pitch_actual)
