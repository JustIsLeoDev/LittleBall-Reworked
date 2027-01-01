extends Node
var reproductores_personales: Dictionary = {}
var volumenes_personales: Dictionary = {}
var buses_personales: Dictionary = {}
var efectos_pitch_personales: Dictionary = {}
var ultimo_scroll_linea: int = -1
@export_group("Música personal 2D")
@export var distancia_personal: float = 300.0
@export var volumen_personal_db: float = 0.0

@onready var music_player_1: AudioStreamPlayer = $"Player 1"
@onready var music_player_2: AudioStreamPlayer = $"Player 2"
@onready var Album_texture: TextureRect = $CanvasLayer/Control/TextureRect
@onready var RichText: RichTextLabel = $CanvasLayer/Control/RichTextLabel

var settings: ConfigFile = ConfigFile.new()

var canciones: Array[AudioStream] = []
var nombres_canciones: Array[String] = []
var rutas_canciones: Array[String] = []
var rutas_por_cancion: Dictionary = {}

var album_saliendo: bool = false
var album_en_pantalla: bool = false

var player_actual: AudioStreamPlayer
var player_siguiente: AudioStreamPlayer

var tween_fade: Tween
var album_tween: Tween
var texto_tween: Tween
var album_timer_tween: Tween

var efecto_aparecer: FadeCharacter = FadeCharacter.new()
var efecto_desaparecer: FadeCharacter = FadeCharacter.new()

var groups: Array[Array] = []

@export var fade_time: float = 0.5
@export var volumen_maximo_db: float = 0.0
@export var velocidad_rotacion: float = 0.8
@export var bpm_referencia: float = 120.0
@export var distancia_icono: float = 150.0
@export var duracion_album_no_rotable: float = 5.0
@export var album_default_path: String = "res://Music/Albums/default.svg"

@export_group("Animación de salida")

@export var tiempo_frenazo: float = 0.6
@export var angulo_frenazo: float = 15.0
@export var ciclos_frenazo: float = 2.0

@export var tiempo_impulso: float = 1.0
@export var angulo_impulso: float = 50.0
@export var intensidad_temblor: float = 2.0
@export var frecuencia_temblor: float = 12.0

@export var tiempo_regreso: float = 0.8

@export var tiempo_estabilizacion: float = 0.35
@export var angulo_estabilizacion: float = 2.0

@export var tiempo_bajada: float = 0.8

@export_group("Texto")

@export var texto_velocidad: float = 5.0
@export var texto_retraso: float = 0.035
@export var texto_duracion: float = 3.5

var album_offset_top: float = -40.0
var album_offset_bottom: float = 0.0
var album_escala_base: Vector2 = Vector2.ONE
var album_escala_actual: Vector2 = Vector2.ONE

var album_rotando: bool = false
var album_actual: String = ""
var bpm_actual: float = 120.0

var ultimo_titulo: String = ""
var ultimo_titulo_key: String = ""
var ultimo_album_path: String = ""
var ultimo_album_rotable: bool = true
var ultimo_album_escala: Vector2 = Vector2.ONE
var album_configurado: bool = false

var musica_silenciada: bool = false

var texto_id: int = 0
var texto_actual: String = ""
var texto_visible_activo: bool = false
var album_timer_id: int = 0

var transicion_album_pendiente: bool = false
var pendiente_album_path: String = ""
var pendiente_album_rotable: bool = true
var pendiente_album_titulo: String = ""
var pendiente_titulo_key: String = ""
var pendiente_album_escala: Vector2 = Vector2.ONE

const VOLUMEN_SILENCIO_DB: float = -40.0

@export_group("Scroll del título")
@export var scroll_margen: int = 2
@export var scroll_duracion: float = 0.5

var scroll_tween: Tween
var ultima_linea_scroll: int = 0


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED:
		_refrescar_idioma_musica()


func _resolver_titulo(clave_o_texto: String) -> String:
	var limpio: String = clave_o_texto.strip_edges()
	if limpio.is_empty():
		return "LittleBall"
	var traducido: String = tr(limpio)
	if traducido.strip_edges().is_empty():
		return limpio
	return traducido


func _refrescar_idioma_musica() -> void:
	if not ultimo_titulo_key.is_empty():
		ultimo_titulo = _resolver_titulo(ultimo_titulo_key)

	if not pendiente_titulo_key.is_empty():
		pendiente_album_titulo = _resolver_titulo(pendiente_titulo_key)

	if texto_visible_activo and not ultimo_titulo_key.is_empty():
		var nuevo_texto: String = _resolver_titulo(ultimo_titulo_key)
		if nuevo_texto != texto_actual:
			texto_actual = nuevo_texto
			RichText.text = "[fadein]" + texto_actual + "[/fadein]"
			RichText.visible_characters = -1


func _ready() -> void:
	_configurar_album()
	_configurar_texto()
	_cargar_musica()

	musica_silenciada = PauseMenu.is_music_muted()

	for player: AudioStreamPlayer in [music_player_1, music_player_2]:
		player.bus = "Music"
		player.volume_db = VOLUMEN_SILENCIO_DB
		player.stop()
	player_actual = music_player_1
	player_siguiente = music_player_2

	PM.info_print("REPRODUCTORES: Inicial actual=" + player_actual.name + " | siguiente=" + player_siguiente.name)

	var seleccion: int = randi_range(1, 100)

	if seleccion <= 25:
		try_play_music_por_ruta(Global.datos_canciones[28][1])
	elif seleccion <= 35:
		try_play_music_por_ruta(Global.datos_canciones[29][1])
	else:
		try_play_music_por_ruta(Global.datos_canciones[30][1])


func _process(delta: float) -> void:
	_actualizar_volumenes_personales()
	_actualizar_scroll_texto()

	if album_rotando and bpm_actual > 0.0 and bpm_referencia > 0.0:
		var velocidad_actual: float = velocidad_rotacion * (bpm_actual / bpm_referencia)
		Album_texture.rotation += velocidad_actual * delta

	var silenciada: bool = PauseMenu.is_music_muted()

	if silenciada == musica_silenciada:
		return

	musica_silenciada = silenciada

	if silenciada:
		PM.info_print("MÚSICA: Silenciada. Ocultando álbum.")

		_limpiar_transicion_pendiente()
		_cancelar_timer_album()
		_ocultar_texto()

		if album_en_pantalla and not album_saliendo:
			album_salir()

	else:
		PM.info_print("MÚSICA: Volumen restaurado.")

		if _hay_musica_reproduciendose() and album_configurado:
			PM.satisfactory_print("ÁLBUM: Recuperando álbum anterior.")

			var titulo_actualizado: String = _resolver_titulo(ultimo_titulo_key) if not ultimo_titulo_key.is_empty() else ultimo_titulo
			ultimo_titulo = titulo_actualizado

			album_entrar(
				ultimo_album_path,
				ultimo_album_rotable,
				titulo_actualizado,
				ultimo_album_escala,
				ultimo_titulo_key
			)
	if RichText.visible_ratio > 0.0:
		_actualizar_scroll_texto()


func _hay_musica_reproduciendose() -> bool:
	return music_player_1.playing or music_player_2.playing


func _configurar_album() -> void:
	Album_texture.anchor_left = 0.9
	Album_texture.anchor_top = 0.9
	Album_texture.anchor_right = 0.9
	Album_texture.anchor_bottom = 0.9

	Album_texture.offset_left = -40.0
	Album_texture.offset_top = -40.0
	Album_texture.offset_right = 0.0
	Album_texture.offset_bottom = 0.0

	Album_texture.pivot_offset = Vector2(20.0, 20.0)
	Album_texture.rotation = 0.0

	album_offset_top = Album_texture.offset_top
	album_offset_bottom = Album_texture.offset_bottom

	Album_texture.offset_top += distancia_icono
	Album_texture.offset_bottom += distancia_icono
	var texture_size: Vector2 = Album_texture.get_size()
	var target_size: Vector2 = Vector2(40.0, 40.0)

	if texture_size.x != 0.0 and texture_size.y != 0.0:
		album_escala_base = target_size / texture_size
	else:
		album_escala_base = Vector2.ONE

	Album_texture.scale = album_escala_base * album_escala_actual


func _aplicar_escala_album(escala: Vector2) -> void:
	if is_zero_approx(escala.x) or is_zero_approx(escala.y):
		album_escala_actual = Vector2.ONE
	else:
		album_escala_actual = escala

	Album_texture.scale = album_escala_base * album_escala_actual


func _resolver_album_path(album_path: String) -> String:
	var ruta_limpia: String = album_path.strip_edges()

	if ruta_limpia != "" and ResourceLoader.exists(ruta_limpia):
		var recurso: Resource = load(ruta_limpia)
		if recurso is Texture2D:
			return ruta_limpia

	var ruta_default: String = album_default_path.strip_edges()
	if ruta_default != "" and ResourceLoader.exists(ruta_default):
		var recurso_default: Resource = load(ruta_default)
		if recurso_default is Texture2D:
			if ruta_limpia != "":
				PM.info_print("ÁLBUM: No se encontró textura válida en '" + ruta_limpia + "'. Usando default de LittleBall.")
			else:
				PM.info_print("ÁLBUM: Canción sin álbum asignado. Usando default de LittleBall.")
			return ruta_default

	PM.error_print("ÁLBUM: Ni la textura '" + ruta_limpia + "' ni el default '" + ruta_default + "' son válidos.")
	return ""


func _cargar_textura_album(album_path: String) -> Texture2D:
	var ruta_resuelta: String = _resolver_album_path(album_path)
	if ruta_resuelta.is_empty():
		return null

	var textura: Resource = load(ruta_resuelta)
	if textura is Texture2D:
		return textura as Texture2D

	return null


func _limpiar_transicion_pendiente() -> void:
	transicion_album_pendiente = false
	pendiente_album_path = ""
	pendiente_album_rotable = true
	pendiente_album_titulo = ""
	pendiente_titulo_key = ""
	pendiente_album_escala = Vector2.ONE


func _programar_transicion_album(
	album_path: String,
	rotable: bool,
	song_title: String,
	escala: Vector2,
	title_key: String = ""
) -> void:
	transicion_album_pendiente = true
	pendiente_album_path = album_path
	pendiente_album_rotable = rotable
	pendiente_titulo_key = title_key
	pendiente_album_titulo = _resolver_titulo(title_key) if not title_key.is_empty() else song_title
	pendiente_album_escala = escala


func _cancelar_timer_album() -> void:
	album_timer_id += 1

	if album_timer_tween and album_timer_tween.is_running():
		album_timer_tween.kill()

	album_timer_tween = null


func _programar_salida_album(rotable: bool) -> void:
	_cancelar_timer_album()

	if rotable or PauseMenu.is_music_muted():
		return

	var id_actual: int = album_timer_id
	album_timer_tween = create_tween()
	album_timer_tween.tween_interval(duracion_album_no_rotable)
	album_timer_tween.tween_callback(func() -> void:
		if id_actual != album_timer_id:
			return

		album_timer_tween = null

		if not PauseMenu.is_music_muted() and album_en_pantalla and not album_saliendo:
			PM.info_print("ÁLBUM: Tiempo visible finalizado para carátula no rotativa. Saliendo.")
			album_salir()
	)


func _configurar_texto() -> void:
	efecto_aparecer.bbcode = "fadein"
	efecto_aparecer.fade_out = false
	efecto_aparecer.velocidad = texto_velocidad
	efecto_aparecer.retraso_caracter = texto_retraso

	efecto_desaparecer.bbcode = "fadeout"
	efecto_desaparecer.fade_out = true
	efecto_desaparecer.velocidad = texto_velocidad
	efecto_desaparecer.retraso_caracter = texto_retraso

	RichText.install_effect(efecto_aparecer)
	RichText.install_effect(efecto_desaparecer)

	RichText.visible_characters = -1


func _cargar_musica() -> void:
	var dir: DirAccess = DirAccess.open("res://Music")

	if dir == null:
		PM.error_print("No se pudo abrir res://Music")
		return

	dir.list_dir_begin()
	var archivo: String = dir.get_next()

	while archivo != "":
		if not dir.current_is_dir() and archivo.to_lower().ends_with(".ogg"):
			var ruta: String = "res://Music/" + archivo
			var cancion: AudioStream = load(ruta)

			if cancion != null:
				canciones.append(cancion)
				nombres_canciones.append(archivo.get_basename())
				rutas_canciones.append(ruta)
				rutas_por_cancion[cancion] = ruta

		archivo = dir.get_next()

	dir.list_dir_end()
	PM.satisfactory_print("Canciones cargadas: " + str(canciones.size()))


func get_music_path(audio: AudioStream) -> String:
	return str(rutas_por_cancion.get(audio, ""))


func play_music(
	nueva_cancion: AudioStream,
	album_path: String = "",
	rotable: bool = true,
	song_title: String = "PlaceHolder",
	bpm: float = 120.0,
	escala: Vector2 = Vector2.ONE,
	title_key: String = ""
) -> void:
	if nueva_cancion == null:
		PM.error_print("No se encontró la canción")
		return

	if player_actual.playing and player_actual.stream == nueva_cancion:
		return

	if player_siguiente.playing and player_siguiente.stream == nueva_cancion:
		return

	bpm_actual = maxf(bpm, 0.0)

	var clave_resuelta: String = title_key.strip_edges()
	var album_resuelto: String = _resolver_album_path(album_path)
	var titulo_base: String = _resolver_titulo(clave_resuelta) if not clave_resuelta.is_empty() else song_title
	var titulo_final: String = titulo_base if not titulo_base.strip_edges().is_empty() else "LittleBall"
	var escala_final: Vector2 = escala if (not is_zero_approx(escala.x) and not is_zero_approx(escala.y)) else Vector2.ONE

	_cancelar_timer_album()
	_limpiar_transicion_pendiente()
	_ocultar_texto()

	if tween_fade and tween_fade.is_running():
		tween_fade.kill()

	var cambiar_album: bool = album_actual != album_resuelto
	var cambio_rotable_a_no_rotable: bool = album_configurado and ultimo_album_rotable and not rotable
	var necesita_bajar_antes: bool = (cambiar_album or cambio_rotable_a_no_rotable) and not _album_esta_oculto()

	PM.info_print("REPRODUCCIÓN: Solicitud: " + nueva_cancion.resource_path)
	PM.info_print("REPRODUCCIÓN: Álbum='" + album_resuelto + "' | Título='" + titulo_final + "' | Rotable=" + str(rotable) + " | Escala=" + str(escala_final))

	if not player_actual.playing and player_siguiente.playing:
		PM.info_print("REPRODUCCIÓN: Corrigiendo referencias de reproductores.")
		_intercambiar_reproductores()

	if necesita_bajar_antes:
		_programar_transicion_album(album_resuelto, rotable, titulo_final, escala_final, clave_resuelta)
		album_salir()

	player_siguiente.stop()
	player_siguiente.stream = nueva_cancion
	player_siguiente.volume_db = VOLUMEN_SILENCIO_DB

	tween_fade = create_tween().set_parallel(true)

	if player_actual.playing:
		var tiempo_actual: float = player_actual.get_playback_position()

		PM.info_print("CROSSFADE: " + player_actual.name + " -> " + player_siguiente.name)
		PM.info_print("CROSSFADE: Nuevo stream=" + nueva_cancion.resource_path + " | posición=" + str(tiempo_actual))

		player_siguiente.play(tiempo_actual)

		PM.satisfactory_print("CROSSFADE: " + player_siguiente.name + " inició. Playing=" + str(player_siguiente.playing))

		tween_fade.tween_property(
			player_actual,
			"volume_db",
			VOLUMEN_SILENCIO_DB,
			fade_time
		).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)

		tween_fade.tween_property(
			player_siguiente,
			"volume_db",
			volumen_maximo_db,
			fade_time
		).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)

		tween_fade.chain().tween_callback(func() -> void:
			player_actual.stop()
			_intercambiar_reproductores()

			if necesita_bajar_antes:
				if album_saliendo:
					_programar_transicion_album(album_resuelto, rotable, titulo_final, escala_final, clave_resuelta)
				else:
					album_entrar(album_resuelto, rotable, titulo_final, escala_final, clave_resuelta)
			elif cambiar_album or cambio_rotable_a_no_rotable or not album_en_pantalla:
				album_entrar(album_resuelto, rotable, titulo_final, escala_final, clave_resuelta)
			else:
				ultimo_titulo_key = clave_resuelta
				ultimo_titulo = titulo_final
				ultimo_album_rotable = rotable
				ultimo_album_escala = escala_final
				_aplicar_escala_album(escala_final)
				album_rotando = rotable and bpm_actual > 0.0
				_mostrar_texto(titulo_final)
				if album_en_pantalla and not album_saliendo:
					_programar_salida_album(rotable)
		)

	else:
		player_actual.stream = nueva_cancion
		player_actual.volume_db = VOLUMEN_SILENCIO_DB
		player_actual.play()

		PM.satisfactory_print("REPRODUCCIÓN: " + player_actual.name + " inició " + nueva_cancion.resource_path + ". Playing=" + str(player_actual.playing))

		tween_fade.tween_property(
			player_actual,
			"volume_db",
			volumen_maximo_db,
			fade_time
		).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)

		if necesita_bajar_antes:
			if not album_saliendo:
				album_entrar(album_resuelto, rotable, titulo_final, escala_final, clave_resuelta)
		elif cambiar_album or cambio_rotable_a_no_rotable or album_actual == "" or not album_en_pantalla:
			album_entrar(album_resuelto, rotable, titulo_final, escala_final, clave_resuelta)
		else:
			ultimo_titulo_key = clave_resuelta
			ultimo_titulo = titulo_final
			ultimo_album_rotable = rotable
			ultimo_album_escala = escala_final
			_aplicar_escala_album(escala_final)
			album_rotando = rotable and bpm_actual > 0.0
			_mostrar_texto(titulo_final)
			if album_en_pantalla and not album_saliendo:
				_programar_salida_album(rotable)


func try_play_music(
	nueva_cancion: AudioStream,
	album_path: String = "",
	rotable: bool = true,
	song_title: String = "PlaceHolder",
	bpm: float = 120.0,
	escala: Vector2 = Vector2.ONE,
	title_key: String = ""
) -> void:
	if Global.music_bypass:
		return

	play_music(nueva_cancion, album_path, rotable, song_title, bpm, escala, title_key)


func try_play_music_por_ruta(ruta: String, desde_player: bool = false) -> void:
	if Global.music_bypass and not desde_player:
		return

	if ruta.strip_edges().is_empty():
		PM.error_print("Ruta de canción vacía.")
		return

	for datos: Array in Global.datos_canciones:
		if datos.size() < 2 or not (datos[1] is String):
			continue

		if str(datos[1]) == ruta:
			var clave_titulo: String = str(datos[0]).strip_edges() if datos.size() >= 1 and datos[0] != null else ""
			var titulo: String = _resolver_titulo(clave_titulo)

			var album: String = ""
			if datos.size() >= 3 and datos[2] != null:
				album = str(datos[2])

			var bpm: float = 120.0
			if datos.size() >= 4 and (datos[3] is float or datos[3] is int):
				bpm = maxf(float(datos[3]), 0.0)

			var rotable: bool = true
			if datos.size() >= 5 and datos[4] is bool:
				rotable = bool(datos[4])

			var escala: Vector2 = Vector2.ONE
			if datos.size() >= 6 and datos[5] is Vector2:
				var vec_escala: Vector2 = datos[5]
				if not is_zero_approx(vec_escala.x) and not is_zero_approx(vec_escala.y):
					escala = vec_escala

			if not ResourceLoader.exists(ruta):
				PM.error_print("No existe el archivo de audio: " + ruta)
				return

			var recurso_audio: Resource = load(ruta)
			if not (recurso_audio is AudioStream):
				PM.error_print("El recurso no es un AudioStream válido: " + ruta)
				return

			play_music(recurso_audio as AudioStream, album, rotable, titulo, bpm, escala, clave_titulo)
			return

	PM.error_print("Canción no registrada en Global: " + ruta)


func album_entrar(
	album_path: String,
	rotable: bool,
	song_title: String,
	escala: Vector2 = Vector2.ONE,
	title_key: String = ""
) -> void:

	_cancelar_timer_album()
	_limpiar_transicion_pendiente()

	var clave_resuelta: String = title_key.strip_edges() if not title_key.strip_edges().is_empty() else ultimo_titulo_key
	var album_resuelto: String = _resolver_album_path(album_path)
	var titulo_base: String = _resolver_titulo(clave_resuelta) if not clave_resuelta.is_empty() else song_title
	var titulo_final: String = titulo_base if not titulo_base.strip_edges().is_empty() else "LittleBall"

	ultimo_album_path = album_resuelto
	ultimo_album_rotable = rotable
	ultimo_titulo_key = clave_resuelta
	ultimo_titulo = titulo_final
	ultimo_album_escala = escala
	album_configurado = true

	album_actual = album_resuelto
	_aplicar_escala_album(escala)

	if PauseMenu.is_music_muted():
		album_saliendo = false
		album_en_pantalla = false
		album_rotando = false

		if album_tween and album_tween.is_running():
			album_tween.kill()

		Album_texture.offset_top = album_offset_top + distancia_icono
		Album_texture.offset_bottom = album_offset_bottom + distancia_icono

		return

	album_saliendo = false

	if album_tween and album_tween.is_running():
		album_tween.kill()

	var nueva_textura: Texture2D = _cargar_textura_album(album_resuelto)
	if nueva_textura != null:
		Album_texture.texture = nueva_textura

	album_en_pantalla = true

	PM.satisfactory_print("ÁLBUM: Entrada iniciada. Ruta='" + album_resuelto + "' | Rotable=" + str(rotable) + " | Escala=" + str(album_escala_actual))

	album_rotando = false
	Album_texture.rotation = 0.0

	Album_texture.offset_top = album_offset_top + distancia_icono
	Album_texture.offset_bottom = album_offset_bottom + distancia_icono

	album_tween = create_tween().set_parallel(true)

	album_tween.tween_property(
		Album_texture,
		"offset_top",
		album_offset_top,
		fade_time
	).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

	album_tween.tween_property(
		Album_texture,
		"offset_bottom",
		album_offset_bottom,
		fade_time
	).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

	album_tween.chain().tween_callback(func() -> void:
		album_rotando = rotable and bpm_actual > 0.0
		_mostrar_texto(titulo_final)
		_programar_salida_album(rotable)
	)


func album_salir() -> void:
	_cancelar_timer_album()

	if album_saliendo:
		PM.error_print("ÁLBUM: Ya está saliendo.")
		return

	PM.satisfactory_print("ÁLBUM: Iniciando animación de frenazo.")

	album_saliendo = true
	album_rotando = false

	if album_tween and album_tween.is_running():
		album_tween.kill()

	var rotacion_inicial: float = wrapf(
		Album_texture.rotation,
		-PI,
		PI
	)

	Album_texture.rotation = rotacion_inicial

	var sentido_giro: float = signf(velocidad_rotacion * bpm_actual)

	if is_zero_approx(sentido_giro):
		sentido_giro = 1.0

	album_tween = create_tween()

	album_tween.tween_method(
		Callable(self, "_animar_frenazo").bind(
			rotacion_inicial,
			deg_to_rad(angulo_frenazo)
		),
		0.0,
		tiempo_frenazo,
		tiempo_frenazo
	).set_trans(Tween.TRANS_LINEAR)

	var rotacion_impulso: float = (
		rotacion_inicial
		+ sentido_giro * deg_to_rad(angulo_impulso)
	)

	album_tween.tween_method(
		Callable(self, "_animar_impulso").bind(
			rotacion_inicial,
			rotacion_impulso,
			deg_to_rad(intensidad_temblor)
		),
		0.0,
		tiempo_impulso,
		tiempo_impulso
	).set_trans(Tween.TRANS_LINEAR)

	album_tween.tween_property(
		Album_texture,
		"rotation",
		0.0,
		tiempo_regreso
	).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)

	album_tween.tween_method(
		Callable(self, "_animar_estabilizacion").bind(
			deg_to_rad(angulo_estabilizacion)
		),
		0.0,
		tiempo_estabilizacion,
		tiempo_estabilizacion
	).set_trans(Tween.TRANS_LINEAR)
	album_tween.tween_property(
		Album_texture,
		"offset_top",
		album_offset_top + distancia_icono,
		tiempo_bajada
	).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)

	album_tween.parallel().tween_property(
		Album_texture,
		"offset_bottom",
		album_offset_bottom + distancia_icono,
		tiempo_bajada
	).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	album_tween.tween_callback(func() -> void:
		album_saliendo = false
		album_en_pantalla = false

		PM.satisfactory_print("ÁLBUM: Icono escondido. Salida completada.")

		if transicion_album_pendiente and not PauseMenu.is_music_muted():
			var next_path: String = pendiente_album_path
			var next_rotable: bool = pendiente_album_rotable
			var next_titulo: String = pendiente_album_titulo
			var next_key: String = pendiente_titulo_key
			var next_escala: Vector2 = pendiente_album_escala
			_limpiar_transicion_pendiente()
			album_entrar(next_path, next_rotable, next_titulo, next_escala, next_key)
	)


func _animar_frenazo(
	tiempo: float,
	base: float,
	amplitud: float
) -> void:
	var progreso: float = tiempo / maxf(tiempo_frenazo, 0.001)

	var oscilacion: float = sin(
		progreso * TAU * ciclos_frenazo
	)

	var amortiguacion: float = 1.0 - progreso

	Album_texture.rotation = (
		base + oscilacion * amplitud * amortiguacion
	)


func _animar_impulso(
	tiempo: float,
	inicio: float,
	destino: float,
	amplitud: float
) -> void:
	var progreso: float = tiempo / maxf(tiempo_impulso, 0.001)

	var rotacion_base: float = lerpf(
		inicio,
		destino,
		progreso
	)

	var temblor: float = (
		sin(tiempo * TAU * frecuencia_temblor)
		* amplitud
		* sin(progreso * PI)
	)

	Album_texture.rotation = rotacion_base + temblor


func _animar_estabilizacion(
	tiempo: float,
	amplitud: float
) -> void:
	var progreso: float = (
		tiempo / maxf(tiempo_estabilizacion, 0.001)
	)

	var oscilacion: float = sin(
		progreso * TAU * 3.0
	)

	Album_texture.rotation = (
		oscilacion
		* amplitud
		* (1.0 - progreso)
	)


func _ocultar_texto() -> void:
	PM.satisfactory_print("TEXTO: Iniciando desaparición del título: " + texto_actual)

	texto_visible_activo = false
	texto_id += 1
	var id_actual: int = texto_id

	if texto_tween and texto_tween.is_running():
		texto_tween.kill()

	if texto_actual.is_empty():
		RichText.clear()
		return

	texto_tween = create_tween()

	RichText.text = "[fadeout]" + texto_actual + "[/fadeout]"
	RichText.visible_characters = -1

	var cantidad: int = RichText.get_total_character_count()
	var duracion: float = float(cantidad) * texto_retraso + (1.0 / texto_velocidad)

	texto_tween.tween_interval(duracion)

	texto_tween.tween_callback(func() -> void:
		if id_actual != texto_id:
			return

		RichText.clear()
		texto_actual = ""
		texto_tween = null
	)


func _mostrar_texto(titulo: String) -> void:
	ultima_linea_scroll = 0

	if scroll_tween and scroll_tween.is_running():
		scroll_tween.kill()

	RichText.get_v_scroll_bar().value = 0.0
	efecto_aparecer.caracteres_procesados = 0
	RichText.scroll_to_line(0)
	texto_id += 1
	var id_actual: int = texto_id

	if texto_tween and texto_tween.is_running():
		texto_tween.kill()

	texto_actual = titulo
	texto_visible_activo = true

	RichText.text = "[fadein]" + titulo + "[/fadein]"
	RichText.visible_characters = -1

	var cantidad: int = RichText.get_total_character_count()
	var duracion: float = float(cantidad) * texto_retraso + (1.0 / texto_velocidad)

	texto_tween = create_tween()

	texto_tween.tween_interval(duracion)
	texto_tween.tween_interval(texto_duracion)

	texto_tween.tween_callback(func() -> void:
		if id_actual != texto_id:
			return

		_ocultar_texto()
	)


func _album_esta_oculto() -> bool:
	return is_equal_approx(
		Album_texture.offset_top,
		album_offset_top + distancia_icono
	)


func stop_music() -> void:
	_limpiar_transicion_pendiente()
	_cancelar_timer_album()

	if tween_fade and tween_fade.is_running():
		tween_fade.kill()

	if album_tween and album_tween.is_running():
		album_tween.kill()

	_ocultar_texto()
	album_rotando = false

	tween_fade = create_tween().set_parallel(true)

	for player: AudioStreamPlayer in [player_actual, player_siguiente]:
		if player.playing:
			tween_fade.tween_property(
				player,
				"volume_db",
				VOLUMEN_SILENCIO_DB,
				fade_time
			)

	tween_fade.chain().tween_callback(func() -> void:
		player_actual.stop()
		player_siguiente.stop()

		_comprobar_salir_album()
	)


func _intercambiar_reproductores() -> void:
	var temp: AudioStreamPlayer = player_actual
	player_actual = player_siguiente
	player_siguiente = temp

	PM.info_print("REPRODUCTORES: Actual=" + player_actual.name + " | Siguiente=" + player_siguiente.name)


func _comprobar_salir_album() -> void:
	PM.info_print("MÚSICA: Comprobando final de reproducción.")

	_debug_reproductor(music_player_1)
	_debug_reproductor(music_player_2)

	if album_saliendo:
		PM.info_print("MÚSICA: La salida del álbum ya está en curso.")
		return

	if music_player_1.playing or music_player_2.playing:
		PM.info_print("MÚSICA: Otro reproductor continúa activo.")
		return

	if not album_en_pantalla:
		PM.info_print("MÚSICA: No hay un álbum visible que ocultar.")
		return

	PM.satisfactory_print("MÚSICA: Ambos reproductores están detenidos. Cerrando álbum.")

	_ocultar_texto()
	album_salir()


func _on_player_1_finished() -> void:
	PM.satisfactory_print("FINISHED: Player 1 terminó: " + (music_player_1.stream.resource_path if music_player_1.stream != null else "sin stream"))
	_comprobar_salir_album()


func _on_player_2_finished() -> void:
	PM.satisfactory_print("FINISHED: Player 2 terminó: " + (music_player_2.stream.resource_path if music_player_2.stream != null else "sin stream"))
	_comprobar_salir_album()


func _debug_reproductor(player: AudioStreamPlayer) -> void:
	var nombre_stream: String = "Sin stream"
	var duracion: float = 0.0
	var posicion: float = 0.0

	if player.stream != null:
		nombre_stream = player.stream.resource_path
		duracion = player.stream.get_length()
		posicion = player.get_playback_position()

	PM.info_print(
		player.name
		+ " | Playing: " + str(player.playing)
		+ " | Stream: " + nombre_stream
		+ " | Posición: " + str(snappedf(posicion, 0.01))
		+ " / " + str(duracion)
	)


func play_personal_music(
	nueva_cancion: AudioStream,
	radio: Node2D,
	distancia: float = -1.0,
	volumen_db: float = -999.0
) -> void:

	if nueva_cancion == null:
		PM.error_print("MÚSICA PERSONAL: No se encontró la canción.")
		return

	if not is_instance_valid(radio) or not radio.is_inside_tree():
		PM.error_print("MÚSICA PERSONAL: La radio no es válida.")
		return

	var reproductor: AudioStreamPlayer2D
	if reproductores_personales.has(radio):
		reproductor = reproductores_personales[radio]

		if not is_instance_valid(reproductor):
			_retirar_bus_personal(radio)
			reproductores_personales.erase(radio)
			volumenes_personales.erase(radio)
			reproductor = null
	if reproductor == null:
		reproductor = AudioStreamPlayer2D.new()
		reproductor.name = "PersonalMusicPlayer"

		var bus_personal: String = _crear_bus_personal(radio)
		if bus_personal.is_empty():
			PM.error_print("MÚSICA PERSONAL: No se pudo crear el bus de la radio.")
			reproductor.free()
			return

		reproductor.bus = bus_personal
		radio.add_child(reproductor)

		reproductores_personales[radio] = reproductor

		if not radio.tree_exiting.is_connected(
			_on_personal_radio_exit.bind(radio)
		):
			radio.tree_exiting.connect(
				_on_personal_radio_exit.bind(radio),
				CONNECT_ONE_SHOT
			)
	reproductor.max_distance = (
		distancia if distancia > 0.0 else distancia_personal
	)
	var volumen_final: float = (
		volumen_db if volumen_db != -999.0 else volumen_personal_db
	)
	volumenes_personales[radio] = volumen_final
	if PauseMenu.is_music_muted():
		reproductor.volume_db = VOLUMEN_SILENCIO_DB
	else:
		reproductor.volume_db = volumen_final
	reproductor.stream = nueva_cancion
	reproductor.play()

	PM.satisfactory_print(
		"MÚSICA PERSONAL: Reproduciendo "
		+ nueva_cancion.resource_path
	)


func play_personal_music_por_ruta(
	ruta: String,
	radio: Node2D,
	distancia: float = -1.0,
	volumen_db: float = -999.0
) -> void:
	if Global.music_bypass:
		return
	var cancion: AudioStream = load(ruta)
	if cancion == null:
		PM.error_print("MÚSICA PERSONAL: No se pudo cargar " + ruta)
		return
	play_personal_music(
		cancion,
		radio,
		distancia,
		volumen_db
	)


func stop_personal_music(radio: Node2D) -> void:

	if not reproductores_personales.has(radio):
		return

	var reproductor: AudioStreamPlayer2D = reproductores_personales[radio]

	if is_instance_valid(reproductor):
		reproductor.stop()
		reproductor.queue_free()

	_retirar_bus_personal(radio)
	reproductores_personales.erase(radio)
	volumenes_personales.erase(radio)
	PM.info_print("MÚSICA PERSONAL: Radio detenida y bus eliminado.")


func stop_all_personal_music() -> void:
	for radio: Node2D in reproductores_personales.keys():
		stop_personal_music(radio)


func _on_personal_radio_exit(radio: Node2D) -> void:
	_retirar_bus_personal(radio)
	reproductores_personales.erase(radio)
	volumenes_personales.erase(radio)
	PM.info_print("MÚSICA PERSONAL: Radio eliminada; bus liberado.")


func _actualizar_volumenes_personales() -> void:

	var silenciada: bool = PauseMenu.is_music_muted()

	for radio: Node2D in reproductores_personales.keys():

		var reproductor: AudioStreamPlayer2D = reproductores_personales[radio]

		if not is_instance_valid(reproductor):
			continue

		var volumen: float = float(
			volumenes_personales.get(radio, volumen_personal_db)
		)

		reproductor.volume_db = (
			VOLUMEN_SILENCIO_DB if silenciada else volumen
		)


func _crear_bus_personal(radio: Node2D) -> String:
	if AudioServer.get_bus_index("Music") == -1:
		PM.error_print("MÚSICA PERSONAL: No existe el bus 'Music'.")
		return ""

	var nombre_bus: String = "Radio_%s" % str(radio.get_instance_id())
	var sufijo: int = 1

	while AudioServer.get_bus_index(nombre_bus) != -1:
		nombre_bus = "Radio_%s_%s" % [str(radio.get_instance_id()), str(sufijo)]
		sufijo += 1

	var indice_bus: int = AudioServer.bus_count
	AudioServer.add_bus(indice_bus)
	AudioServer.set_bus_name(indice_bus, nombre_bus)
	AudioServer.set_bus_send(indice_bus, "Music")

	var efecto: AudioEffectPitchShift = AudioEffectPitchShift.new()
	AudioServer.add_bus_effect(indice_bus, efecto)

	buses_personales[radio] = nombre_bus
	efectos_pitch_personales[radio] = efecto

	PM.satisfactory_print(
		"MÚSICA PERSONAL: Bus creado: " + nombre_bus + " → Music"
	)
	return nombre_bus


func _retirar_bus_personal(radio: Node2D) -> void:
	var nombre_bus: String = str(buses_personales.get(radio, ""))

	efectos_pitch_personales.erase(radio)
	buses_personales.erase(radio)

	if nombre_bus.is_empty():
		return

	var indice_bus: int = AudioServer.get_bus_index(nombre_bus)
	if indice_bus != -1:
		AudioServer.remove_bus(indice_bus)
		PM.info_print("MÚSICA PERSONAL: Bus eliminado: " + nombre_bus)


func set_personal_pitch(
	radio: Node2D,
	nuevo_pitch: float
) -> void:
	if not efectos_pitch_personales.has(radio):
		return

	var efecto: AudioEffectPitchShift = efectos_pitch_personales[radio]
	if not is_instance_valid(efecto):
		return
	efecto.pitch_scale = clampf(nuevo_pitch, 0.5, 2.0)


func _actualizar_scroll_texto() -> void:
	var caracteres: int = efecto_aparecer.caracteres_procesados
	if caracteres <= 0:
		return

	var linea: int = RichText.get_character_line(caracteres - 1)
	var lineas_visibles: int = maxi(RichText.get_visible_line_count(), 1)

	var limite: int = ultima_linea_scroll + lineas_visibles - scroll_margen

	if linea < limite:
		return

	var barra: VScrollBar = RichText.get_v_scroll_bar()
	barra.modulate.a = 0.0
	barra.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var linea_objetivo: int = linea - scroll_margen
	var destino: float = RichText.get_line_offset(linea_objetivo)

	if scroll_tween and scroll_tween.is_running():
		scroll_tween.kill()

	scroll_tween = create_tween()
	scroll_tween.tween_property(
		barra,
		"value",
		destino,
		scroll_duracion
	).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)

	ultima_linea_scroll = linea_objetivo
