extends Node2D


# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	Global.actual_level = "OG 1"
	Global.can_pause = true
	Global.can_reset = true
	Global.can_quit = true
	Global.level_text = "Littleball"
	Global.is_in_level = true
	if not Points.is_timer_running():
		Points._start_timer()
	if not Points.visible:
		Points._toggle_visible()
	#MusicManager.try_play_music_por_ruta("res://Music/littleball2.ogg")
	MusicManager.try_play_music_por_ruta(str(Global.datos_canciones[13][1]))
	DiscordManager.actualizar_presence(
	"LittleBall",
	"Nivel OG",
	"icon_main",
    "LittleBall"
)
	pass # Replace with function body.


# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	pass
