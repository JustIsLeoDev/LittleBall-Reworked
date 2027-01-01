extends Node2D
@onready var texture_rect: TextureRect = $CanvasLayer/Control/TextureRect
var bpm
var cancion = Global.datos_canciones[36]
# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	Global.can_pause = true
	Global.can_quit = true
	bpm = cancion[3]
	MusicManager.stop_music()

	MusicManager.try_play_music_por_ruta(cancion[1],true)
	
	pass # Replace with function body.


func _process(_delta: float) -> void:
	var frecuencia: float = (bpm / 60.0) / 2
	texture_rect.rotation = sin(Time.get_ticks_msec() / 1000.0 * frecuencia * 2.0 * PI) * deg_to_rad(3)
