extends Node
var datos_canciones: Array[Array] = [ # [titulo_key, ruta_audio, album, bpm, rotable]
	["s0", "res://Music/Bolita.ogg", "", 185.0, true],
	["s1", "res://Music/Genesis.ogg", "", 60.0, true],
	["s2", "res://Music/Hero motiv.ogg", "", 60.0, true],
	["s3", "res://Music/LittleBall stage 6.ogg", "", 165.0, true],
	["s4", "res://Music/S13.ogg", "", 185.0, true],
	["s5", "res://Music/S13(S20).ogg", "", 185.0, true],
	["s6", "res://Music/S3_1.ogg", "", 165.0, true],
	["s7", "res://Music/S67.ogg", "", 185.0, true],
	["s8", "res://Music/Stage 5.ogg", "", 185.0, true],
	["s9", "res://Music/Stage 5 reverb.ogg", "", 185.0, true],
	["s10", "res://Music/Sya me canse de ahcer canciones para la bolita.ogg", "", 185.0, true],
	["s11", "res://Music/Tone1.ogg", "", 175.0, true],
	["s12", "res://Music/bolita 2.ogg", "", 185.0, true],
	["s13", "res://Music/cancion jefe final bolita meme canela miedo.ogg", "", 185.0, true],
	["s14", "res://Music/jkhglig.ogg", "", 185.0, true],
	["s15", "res://Music/littleball.ogg", "", 185.0, true],
	["s16", "res://Music/littleball2.ogg", "", 185.0, true],
	["s17", "res://Music/no que no.ogg", "", 165.0, true],
	["s18", "res://Music/pe causa.ogg", "", 10000.0, true],
	["s19", "res://Music/pongase pilas mijo.ogg", "", 120.0, true],
	["s20", "res://Music/s11.ogg", "", 185.0, true],
	["s21", "res://Music/s112.ogg", "", 185.0, true],
	["s22", "res://Music/s1222.ogg", "", 165.0, true],
	["s23", "res://Music/silent.ogg", "", 185.0, true],
	["s24", "res://Music/stage 7.ogg", "", 185.0, true],
	["s25", "res://Music/genesis2.ogg", "", 64, true],
	["s26", "res://Music/s431.ogg", "", 185, true],
	["s27", "res://Music/Littleball 1.ogg", "", 185, true],
	["s28", "res://Music/menu213.mp3", "", 185, true],
	["s29", "res://Music/menu anemoia.mp3", "", 70, true],
	["s30", "res://Music/menu littleball.ogg", "", 185, true],
	["s31", "res://Music/idk12.ogg", "", 185, true],
	["s32", "res://Music/liril bal dos.mp3", "", 185, true],
	["s33", "res://Music/concepto final.ogg", "", 185, true],
	["s34", "res://Music/Ball history.ogg", "", 185, true],
	["s35", "res://Music/Uwa so amen.ogg", "res://Music/Albums/Undertale_Soundtrack_2015.svg", 170, false, Vector2(1.5, 1.5)],
	["s36", "res://Music/death theme.ogg", "", 100, true],
]

var canciones_excluidas: Array[int] = [
	1, 2, 8, 14, 17, 18, 21, 23, 25, 29, 32,35,36
]

var datos_canciones_seleccionables: Array[Array] = []

var can_f4 = true
var indice_lan: int = 0
var levels: Array[String] = []
var level_stats: Dictionary = {}

var actual_level: String = ""

var music_bypass: bool = false

var levels_path: String = ""
const CONFIG_PATH: String = "user://config.cfg"

var actual_player = 0

func save_levels() -> void:
	var data: Dictionary = {
		"levels": levels,
		"level_stats": level_stats
	}

	var file: FileAccess = FileAccess.open(levels_path, FileAccess.WRITE)

	if file:
		file.store_string(JSON.stringify(data, "\t"))
		file.close()


func load_levels() -> void:
	if not FileAccess.file_exists(levels_path):
		save_levels()
		return

	var file: FileAccess = FileAccess.open(levels_path, FileAccess.READ)

	if file:
		var parsed: Variant = JSON.parse_string(file.get_as_text())
		file.close()

		if parsed is Dictionary:
			levels.assign(parsed.get("levels", []))
			level_stats = parsed.get("level_stats", {})


func finish_level(points: int, time: float) -> bool:
	if actual_level.is_empty():
		return false

	if not levels.has(actual_level):
		levels.append(actual_level)

	var new_stats: Dictionary = {
		"points": points,
		"time": time
	}

	if compare_level_stats(points, time):
		level_stats[actual_level] = new_stats
		save_levels()
		return true

	return false


func compare_level_stats(new_points: int, new_time: float) -> bool:
	if not level_stats.has(actual_level):
		return true

	var old_stats: Dictionary = level_stats[actual_level]
	var old_points: int = int(old_stats.get("points", 0))
	var old_time: float = float(old_stats.get("time", INF))

	if new_points > old_points:
		return true

	if new_points < old_points:
		return false

	return new_time < old_time


var Target_level = null
var stageact: int = 0
var muertes: int = 0
var debug: bool = true#OS.is_debug_build()#true
var version: String = "1.0.0"
var is_online: bool = false
var can_reset: bool = true
var can_pause: bool = true
var can_quit: bool = true
var pause: bool = false
var nickson: String = "JustIsLeonardoIsr"


func _ready() -> void:
	for i: int in range(datos_canciones.size()):
		if not i in canciones_excluidas:
			datos_canciones_seleccionables.append(datos_canciones[i])
	load_levels()
	load_config()
	player_sprite_texture = GraphManager.load_texture("Player")
	player_outline_texture = GraphManager.load_texture("Outline")

func language_item_sel(_index: int) -> void:
	indice_lan = _index

	match _index:
		0:
			set_language("es")
			PM.info_print("Idioma español")

		1:
			set_language("en")
			PM.info_print("Idioma inglés")


func set_language(nuevo_idioma: String) -> void:
	if nuevo_idioma != "es" and nuevo_idioma != "en":
		return

	TranslationServer.set_locale(nuevo_idioma)

	var config: ConfigFile = ConfigFile.new()
	var error_carga: Error = config.load(CONFIG_PATH)

	if error_carga != OK and error_carga != ERR_FILE_NOT_FOUND:
		PM.error_print("No se pudo cargar la configuración.")
		return

	config.set_value("general", "idioma", nuevo_idioma)
	config.set_value("general", "indice_lan", indice_lan)

	var error_guardado: Error = config.save(CONFIG_PATH)

	if error_guardado != OK:
		PM.error_print("No se pudo guardar el idioma.")


func load_config() -> void:
	var config: ConfigFile = ConfigFile.new()
	var error_carga: Error = config.load(CONFIG_PATH)

	if error_carga == OK:
		var idioma_guardado: String = config.get_value(
			"general",
			"idioma",
			"es"
		)

		indice_lan = int(config.get_value("general", "indice_lan", 0))

		if indice_lan < 0 or indice_lan > 1:
			indice_lan = 0

		if idioma_guardado == "es" or idioma_guardado == "en":
			TranslationServer.set_locale(idioma_guardado)
		else:
			TranslationServer.set_locale("es")
			indice_lan = 0
	else:
		TranslationServer.set_locale("es")
		indice_lan = 0

@export var player_sprite_texture: Texture2D #= GraphManager.set_texture("Player")#preload("res://Sprites/145_sin_titulo_0000-06-39_20261022191242.png")#preload("res://Sprites/Skin.webp") #preload("res://Sprites/145_sin_titulo_0000-06-39_20261022191242.png")
@export var player_outline_texture: Texture2D #= #GraphManager.set_texture("Outline")#preload("res://Sprites/Bola.png")
@export var player_sprite_rotation: float = 0.0

@export_group("Squash & Stretch")
@export var player_squash_stretch_enabled: bool = true
@export var player_fall_scale: Vector2 = Vector2(0.88, 1.12)
@export var player_jump_scale: Vector2 = Vector2(0.82, 1.18)
@export var player_jump_squash_scale: Vector2 = Vector2(1.25, 0.75)
@export var player_dash_scale: Vector2 = Vector2(1.30, 0.70)
@export var player_landing_scale: Vector2 = Vector2(1.35, 0.65)

@export_group("Squash & Stretch - Velocidades")
@export var player_squash_speed: float = 5.0
@export var player_jump_stretch_speed: float = 4.0
@export var player_jump_squash_speed: float = 8.0
@export var player_landing_recovery_speed: float = 2.0
@export var player_dash_squash_speed: float = 8.0

@export_group("Squash & Stretch - Duración")
@export var player_jump_squash_duration: float = 0.12
@export var player_landing_duration: float = 0.35
@export var player_landing_velocity_scale: float = 0.0005
@export var player_max_landing_squash: float = 1.5

@export_group("Trail")
@export var player_rainbow_trail: bool = true
@export var player_rainbow_speed: float = 0.5
@export var player_target_scale: float = 64.0
@export var player_trail_enabled: bool = true
var is_in_level = false

@export_enum("Masoquista", "Fácil", "Normal", "Difícil") var dificulty: String = "facil"

@export_group("Trail - Configuración")
@export var player_trail_type: int = 1
@export var player_trail_style: int = 0
var level_text
@export var player_trail_length: int = 20
@export var player_trail_spacing: float = 20.0
@export_range(0.0, 1.0) var player_trail_min_alpha: float = 0.0
@export var player_trail_min_scale: float = 0.35
@export var player_trail_width: float = 12.0
@export var player_trail_color: Color = Color(0.0, 1.0, 0.2)
@export var player_trail_texture: Texture2D = null
@export var player_trail_round_caps: bool = true


var leo_checked_room = "res://Scenes/LeoChecked.tscn"








func get_levels_path() -> String:
	var appdata: String = OS.get_environment("LOCALAPPDATA")
	var folder: String = appdata.path_join("LittleBall/logs")

	if not DirAccess.dir_exists_absolute(folder):
		DirAccess.make_dir_recursive_absolute(folder)

	return folder.path_join("levels.json")



var state_event_OG1 = 0
@export_group("Iconos de controles")

# ============================================================
# PC - TECLADO
# ============================================================

@export_subgroup("PC - Teclas alfanuméricas")

# Letras
@export var icono_a: Texture2D
@export var icono_b: Texture2D
@export var icono_c: Texture2D
@export var icono_d: Texture2D
@export var icono_e: Texture2D
@export var icono_f: Texture2D
@export var icono_g: Texture2D
@export var icono_h: Texture2D
@export var icono_i: Texture2D
@export var icono_j: Texture2D
@export var icono_k: Texture2D
@export var icono_l: Texture2D
@export var icono_m: Texture2D
@export var icono_n: Texture2D
@export var icono_o: Texture2D
@export var icono_p: Texture2D
@export var icono_q: Texture2D
@export var icono_r: Texture2D
@export var icono_s: Texture2D
@export var icono_t: Texture2D
@export var icono_u: Texture2D
@export var icono_v: Texture2D
@export var icono_w: Texture2D
@export var icono_x: Texture2D
@export var icono_y: Texture2D
@export var icono_z: Texture2D

# Números superiores
@export var icono_0: Texture2D
@export var icono_1: Texture2D
@export var icono_2: Texture2D
@export var icono_3: Texture2D
@export var icono_4: Texture2D
@export var icono_5: Texture2D
@export var icono_6: Texture2D
@export var icono_7: Texture2D
@export var icono_8: Texture2D
@export var icono_9: Texture2D

@export_subgroup("PC - Teclas especiales")

@export var icono_tecla_generica: Texture2D
@export var icono_space: Texture2D
@export var icono_enter: Texture2D
@export var icono_escape: Texture2D
@export var icono_shift: Texture2D
@export var icono_ctrl: Texture2D
@export var icono_alt: Texture2D
@export var icono_tab: Texture2D
@export var icono_backspace: Texture2D
@export var icono_delete: Texture2D
@export var icono_insert: Texture2D
@export var icono_home: Texture2D
@export var icono_end: Texture2D
@export var icono_page_up: Texture2D
@export var icono_page_down: Texture2D
@export var icono_caps_lock: Texture2D
@export var icono_num_lock: Texture2D
@export var icono_scroll_lock: Texture2D
@export var icono_print_screen: Texture2D
@export var icono_pause: Texture2D
@export var icono_menu: Texture2D

@export_subgroup("PC - Flechas")

@export var icono_flecha_arriba: Texture2D
@export var icono_flecha_abajo: Texture2D
@export var icono_flecha_izquierda: Texture2D
@export var icono_flecha_derecha: Texture2D

@export_subgroup("PC - Teclas de función")

@export var icono_f1: Texture2D
@export var icono_f2: Texture2D
@export var icono_f3: Texture2D
@export var icono_f4: Texture2D
@export var icono_f5: Texture2D
@export var icono_f6: Texture2D
@export var icono_f7: Texture2D
@export var icono_f8: Texture2D
@export var icono_f9: Texture2D
@export var icono_f10: Texture2D
@export var icono_f11: Texture2D
@export var icono_f12: Texture2D

@export_subgroup("PC - Símbolos")

@export var icono_grave: Texture2D
@export var icono_minus: Texture2D
@export var icono_equal: Texture2D
@export var icono_bracket_left: Texture2D
@export var icono_bracket_right: Texture2D
@export var icono_backslash: Texture2D
@export var icono_semicolon: Texture2D
@export var icono_apostrophe: Texture2D
@export var icono_comma: Texture2D
@export var icono_period: Texture2D
@export var icono_slash: Texture2D

@export_subgroup("PC - Teclado numérico")

@export var icono_kp_0: Texture2D
@export var icono_kp_1: Texture2D
@export var icono_kp_2: Texture2D
@export var icono_kp_3: Texture2D
@export var icono_kp_4: Texture2D
@export var icono_kp_5: Texture2D
@export var icono_kp_6: Texture2D
@export var icono_kp_7: Texture2D
@export var icono_kp_8: Texture2D
@export var icono_kp_9: Texture2D
@export var icono_kp_add: Texture2D
@export var icono_kp_subtract: Texture2D
@export var icono_kp_multiply: Texture2D
@export var icono_kp_divide: Texture2D
@export var icono_kp_decimal: Texture2D
@export var icono_kp_enter: Texture2D

@export_subgroup("PC - Modificadores adicionales")

@export var icono_meta: Texture2D
@export var icono_super: Texture2D
@export var icono_hyper: Texture2D

# ============================================================
# PC - RATÓN
# ============================================================

@export_subgroup("PC - Ratón")

@export var icono_raton_generico: Texture2D
@export var icono_raton_izquierdo: Texture2D
@export var icono_raton_derecho: Texture2D
@export var icono_raton_medio: Texture2D
@export var icono_raton_x1: Texture2D
@export var icono_raton_x2: Texture2D
@export var icono_rueda_arriba: Texture2D
@export var icono_rueda_abajo: Texture2D

# ============================================================
# XBOX
# ============================================================

@export_subgroup("Xbox - Botones")

@export var icono_xbox_a: Texture2D
@export var icono_xbox_b: Texture2D
@export var icono_xbox_x: Texture2D
@export var icono_xbox_y: Texture2D
@export var icono_xbox_lb: Texture2D
@export var icono_xbox_rb: Texture2D
@export var icono_xbox_lt: Texture2D
@export var icono_xbox_rt: Texture2D
@export var icono_xbox_ls: Texture2D
@export var icono_xbox_rs: Texture2D
@export var icono_xbox_start: Texture2D
@export var icono_xbox_back: Texture2D
@export var icono_xbox_generico: Texture2D

@export_subgroup("Xbox - Cruceta")

@export var icono_xbox_dpad_arriba: Texture2D
@export var icono_xbox_dpad_abajo: Texture2D
@export var icono_xbox_dpad_izquierda: Texture2D
@export var icono_xbox_dpad_derecha: Texture2D

@export_subgroup("Xbox - Sticks")

@export var icono_xbox_stick_izquierdo_arriba: Texture2D
@export var icono_xbox_stick_izquierdo_abajo: Texture2D
@export var icono_xbox_stick_izquierdo_izquierda: Texture2D
@export var icono_xbox_stick_izquierdo_derecha: Texture2D
@export var icono_xbox_stick_derecho_arriba: Texture2D
@export var icono_xbox_stick_derecho_abajo: Texture2D
@export var icono_xbox_stick_derecho_izquierda: Texture2D
@export var icono_xbox_stick_derecho_derecha: Texture2D

# ============================================================
# PLAYSTATION
# ============================================================

@export_subgroup("PlayStation - Botones")

@export var icono_ps_cruz: Texture2D
@export var icono_ps_circulo: Texture2D
@export var icono_ps_cuadrado: Texture2D
@export var icono_ps_triangulo: Texture2D
@export var icono_ps_l1: Texture2D
@export var icono_ps_r1: Texture2D
@export var icono_ps_l2: Texture2D
@export var icono_ps_r2: Texture2D
@export var icono_ps_l3: Texture2D
@export var icono_ps_r3: Texture2D
@export var icono_ps_options: Texture2D
@export var icono_ps_share: Texture2D
@export var icono_ps_touchpad: Texture2D
@export var icono_ps_generico: Texture2D

@export_subgroup("PlayStation - Cruceta")

@export var icono_ps_dpad_arriba: Texture2D
@export var icono_ps_dpad_abajo: Texture2D
@export var icono_ps_dpad_izquierda: Texture2D
@export var icono_ps_dpad_derecha: Texture2D

@export_subgroup("PlayStation - Sticks")

@export var icono_ps_stick_izquierdo_arriba: Texture2D
@export var icono_ps_stick_izquierdo_abajo: Texture2D
@export var icono_ps_stick_izquierdo_izquierda: Texture2D
@export var icono_ps_stick_izquierdo_derecha: Texture2D
@export var icono_ps_stick_derecho_arriba: Texture2D
@export var icono_ps_stick_derecho_abajo: Texture2D
@export var icono_ps_stick_derecho_izquierda: Texture2D
@export var icono_ps_stick_derecho_derecha: Texture2D
var quality = "High"
var texture_quality= "High"
