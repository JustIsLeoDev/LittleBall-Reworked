extends Node2D


# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	Global.can_pause = true
	Global.can_quit = false
	Global.actual_level = "Menu"
	Global.level_text = ""
	Global.is_in_level = false
	DiscordManager.actualizar_presence(
	"LittleBall",
	"Selector de modo",
	"icon_main",
    "LittleBall"
)
	if Global.state_event_OG1 != 0:
		$CanvasLayer/Control.visible = false


func _on_area_2d_2_body_entered(body: Node2D) -> void:
	if body.is_in_group("Player"):
		Transition.change_scene("res://web_view.tscn")
	pass # Replace with function body.
