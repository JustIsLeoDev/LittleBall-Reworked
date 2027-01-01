
extends VBoxContainer

signal quality_changed
signal texture_quality_changed

func _ready() -> void:
	$"..".grab_focus()

	quality_changed.connect(GraphManager._on_quality_changed)
	texture_quality_changed.connect(GraphManager._on_texture_quality_changed)

	load_config()

	quality_changed.emit()
	texture_quality_changed.emit()


func _on_preset_button_item_selected(index: int) -> void:
	match index:
		0:
			Global.quality = "Low"
		1:
			Global.quality = "Medium"
		2:
			Global.quality = "High"

	quality_changed.emit()
	save_config()


func _on_texture_quality_button_item_selected(index: int) -> void:
	match index:
		0:
			Global.texture_quality = "Low"
		1:
			Global.texture_quality = "Medium"
		2:
			Global.texture_quality = "High"

	texture_quality_changed.emit()
	save_config()


func _on_h_slider_value_changed(value: float) -> void:
	GraphManager.brightness = value
	save_config()


func _on_gamma_value_changed(value: float) -> void:
	GraphManager.gamma = value
	save_config()


func save_config() -> void:
	var config := ConfigFile.new()

	config.set_value("Graphics", "quality", Global.quality)
	config.set_value("Graphics", "texture_quality", Global.texture_quality)
	config.set_value("Graphics", "brightness", GraphManager.brightness)
	config.set_value("Graphics", "gamma", GraphManager.gamma)

	var error := config.save(Global.CONFIG_PATH)

	if error != OK:
		push_error("Error al guardar la configuración: " + str(error))


func load_config() -> void:
	var config := ConfigFile.new()
	config.load(Global.CONFIG_PATH)
	var error := config.load(Global.CONFIG_PATH)

	if error != OK:
		return

	Global.quality = config.get_value("Graphics", "quality", "High")
	Global.texture_quality = config.get_value("Graphics", "texture_quality", "High")

	GraphManager.brightness = config.get_value("Graphics", "brightness", 1.0)
	GraphManager.gamma = config.get_value("Graphics", "gamma", 1.0)
	$RichTextLabel3/HSlider.value = GraphManager.brightness
	$RichTextLabel4/HSlider.value = GraphManager.gamma
	var item
	match Global.texture_quality:
		"Low":
			item = 0
		"Medium":
			item = 1
		"High":
			item = 2
		_:
			item = 2
	$RichTextLabel2/OptionButton.select(item)
