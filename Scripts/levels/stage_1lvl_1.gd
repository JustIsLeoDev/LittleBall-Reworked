extends Node2D
func _ready() -> void:
	Global.actual_level = "Level01"
	Global.can_pause = true
	Global.can_quit = true
	Global.can_reset = true
	Global.level_text = "LVL1"
	Global.is_in_level = true
	if not Points.is_timer_running():
		Points._start_timer()
	if not Points.visible:
		Points._toggle_visible()
	#MusicManager.try_play_music_por_ruta("res://Music/littleball2.ogg")
	MusicManager.try_play_music_por_ruta(str(Global.datos_canciones[23][1]))
	DiscordManager.actualizar_presence(
	"LittleBall",
	"Nivel 1",
	"icon_main",
    "LittleBall"
)
