extends Area2D

@export var camera: Camera2D
# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	pass # Replace with function body.


# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	pass


func _on_body_entered(body: Node2D) -> void:
	if body.is_in_group("Player"):
		var player1: Player = body
		player1.dash_locked = true
		player1.jump_locked = true
		$StaticBody2D/CollisionShape2D.disabled = false
		$StaticBody2D/CollisionShape2D2.disabled = false
		#$StaticBody2D/CollisionShape2D3.disabled = true
		$StaticBody2D/CollisionShape2D3.queue_free()
		Global.dificulty = "masoquista"
		if camera:
			camera.mode = camera.MODE.FOLLOWY
	pass # Replace with function body.
