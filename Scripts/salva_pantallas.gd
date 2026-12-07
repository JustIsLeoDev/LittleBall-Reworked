extends CanvasLayer

@onready var dvd: Control = $Control/DVD
@onready var maze: Control = $Control/MAZE
@onready var crashwin: Control = $Control/CRASHWIN
@onready var crashlin: Control = $Control/CRASHLIN
@onready var ball: Control = $Control/DVD/Ball

var maze_grid: Array = []
var mode: MODE = MODE.DVD

enum MODE {
	DVD,
	MAZE,
	CRASHWIN,
	CRASHLIN,
	NONE
}

var vel: Vector2 = Vector2(1, 0.67)
var spd: float = 180.0

var area_size: Vector2 = Vector2(640, 480)
var closing: bool = false


func _ready() -> void:
	$Timer.start()
	iniciar_salvapantallas()


func _process(delta: float) -> void:
	match mode:
		MODE.DVD:
			_process_dvd(delta)

		MODE.MAZE:
			_process_maze(delta)

		MODE.CRASHWIN:
			pass

		MODE.CRASHLIN:
			pass

		MODE.NONE:
			pass


func iniciar_salvapantallas() -> void:
	#var numero: int = randi_range(0, 3)
	var numero = 1

	dvd.hide()
	maze.hide()
	crashlin.hide()
	crashwin.hide()

	dvd.set_process(false)
	maze.set_process(false)
	crashwin.set_process(false)
	crashlin.set_process(false)

	match numero:
		0:
			dvd.show()
			mode = MODE.DVD

			var screen_size: Vector2 = get_viewport().get_visible_rect().size
			var offset: Vector2 = (screen_size - area_size) / 2.0
			ball.position = (offset + Vector2(randf_range(23.67,53.6),randf_range(23.67,53.6)) if randi_range(0,1) == 1 else Vector2(0,0))

		1:
			maze.show()
			mode = MODE.MAZE
			maze.activar()

		2:
			crashwin.show()
			mode = MODE.CRASHWIN

		3:
			crashlin.show()
			mode = MODE.CRASHLIN

		_:
			mode = MODE.NONE


func _process_dvd(delta: float) -> void:
	var screen_size: Vector2 = get_viewport().get_visible_rect().size
	var offset: Vector2 = (screen_size - area_size) / 2.0

	var min_x: float = offset.x
	var min_y: float = offset.y
	var max_x: float = offset.x + area_size.x - ball.size.x
	var max_y: float = offset.y + area_size.y - ball.size.y

	ball.position += vel * spd * delta

	if ball.position.x <= min_x or ball.position.x >= max_x:
		vel.x *= -1
		ball.position.x = clampf(ball.position.x, min_x, max_x)

	if ball.position.y <= min_y or ball.position.y >= max_y:
		vel.y *= -1
		ball.position.y = clampf(ball.position.y, min_y, max_y)


func _process_maze(delta: float) -> void:
	pass


func _on_timer_timeout() -> void:
	iniciar_salvapantallas()


func _input(event: InputEvent) -> void:
	if closing:
		return

	closing = true
	$Timer.stop()
	mode = MODE.NONE

	await get_tree().create_timer(2.0).timeout
	queue_free()
