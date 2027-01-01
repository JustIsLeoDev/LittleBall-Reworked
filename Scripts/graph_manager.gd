
extends Node

const TEXTURE_RESOURCES: Dictionary = {
	"Player": {
		"Low": preload("res://Textures/player/Low.png"),
		"Medium": preload("res://Textures/player/Medium.png"),
		"High": preload("res://Textures/player/High.png"),
	},
	"Outline": {
		"Low": preload("res://Textures/outline/Low.png"),
		"Medium": preload("res://Textures/outline/Medium.png"),
		"High": preload("res://Textures/outline/High.png"),
	}
}

@onready var Col_gamma: ColorRect = $CanvasLayer/Gamma
@onready var Col_brightness: ColorRect = $CanvasLayer/Brightness

var brightness: float = 1.0:
	set(value):
		brightness = value
		_apply_brightness()

var gamma: float = 1.0:
	set(value):
		gamma = value
		_apply_gamma()

var managed_textures: Dictionary = {}


func _ready() -> void:
	_apply_brightness()
	_apply_gamma()


func _apply_brightness() -> void:
	if not is_instance_valid(Col_brightness):
		return

	var mat: ShaderMaterial = Col_brightness.material as ShaderMaterial

	if mat != null:
		mat.set_shader_parameter("brightness", brightness)


func _apply_gamma() -> void:
	if not is_instance_valid(Col_gamma):
		return

	var mat: ShaderMaterial = Col_gamma.material as ShaderMaterial

	if mat != null:
		mat.set_shader_parameter("gamma", gamma)


func set_texture(sprite: Sprite2D, texture_name: String) -> Texture2D:
	if not is_instance_valid(sprite):
		push_error("GraphManager: Sprite inválido.")
		return null

	var new_texture: Texture2D = load_texture(texture_name)

	if new_texture == null:
		return null

	sprite.texture = new_texture
	_track_sprite(sprite, texture_name)

	return new_texture


func register_texture(sprite: Sprite2D, texture_name: String) -> void:
	set_texture(sprite, texture_name)


func load_texture(texture_name: String) -> Texture2D:
	if not TEXTURE_RESOURCES.has(texture_name):
		push_error("Textura no registrada: " + texture_name)
		return null

	var texture_set: Dictionary = TEXTURE_RESOURCES[texture_name]
	var quality: String = str(Global.texture_quality)

	if not texture_set.has(quality):
		push_error(
			"Calidad de textura no registrada: " + quality +
			" | Textura: " + texture_name
		)
		return null

	var result: Texture2D = texture_set[quality] as Texture2D

	if result == null:
		push_error("El recurso de textura es nulo: " + texture_name)
		return null

	return result


func update_managed_textures() -> void:
	var stale_keys: Array = []

	for key: Variant in managed_textures.keys():
		if not is_instance_valid(key):
			stale_keys.append(key)
			continue

		var sprite: Sprite2D = key as Sprite2D
		var texture_name: String = str(managed_textures[sprite])

		var new_texture: Texture2D = load_texture(texture_name)

		if new_texture != null:
			sprite.texture = new_texture

	for key: Variant in stale_keys:
		managed_textures.erase(key)


func _track_sprite(sprite: Sprite2D, texture_name: String) -> void:
	managed_textures[sprite] = texture_name

	if not sprite.is_in_group("Managed_textures"):
		sprite.add_to_group("Managed_textures")

	var cb: Callable = Callable(
		self,
		"_on_managed_sprite_exiting"
	).bind(sprite)

	if not sprite.tree_exiting.is_connected(cb):
		sprite.tree_exiting.connect(cb, CONNECT_ONE_SHOT)


func _on_managed_sprite_exiting(sprite: Sprite2D) -> void:
	managed_textures.erase(sprite)


func _on_texture_quality_changed() -> void:
	update_managed_textures()
	print("Cambió la calidad de texturas")


func _on_quality_changed() -> void:
	print("Cambió la calidad gráfica")
