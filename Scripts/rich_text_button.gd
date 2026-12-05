class_name RichButton
extends Button

var rich_text: RichTextLabel
var _bbcode: String = ""


func _ready() -> void:
	custom_minimum_size.y = 50

	rich_text = RichTextLabel.new()
	rich_text.name = "RichTextLabel"
	rich_text.bbcode_enabled = true
	rich_text.fit_content = true
	rich_text.scroll_active = false
	rich_text.autowrap_mode = TextServer.AUTOWRAP_OFF
	rich_text.mouse_filter = Control.MOUSE_FILTER_IGNORE

	rich_text.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	rich_text.offset_left = 10
	rich_text.offset_right = -10

	rich_text.vertical_alignment = VERTICAL_ALIGNMENT_CENTER

	add_child(rich_text)

	rich_text.text = _bbcode


func set_bbcode(value: String) -> void:
	_bbcode = value

	if is_instance_valid(rich_text):
		rich_text.text = value
		_actualizar_ancho()


func _actualizar_ancho() -> void:
	var ancho: float = rich_text.get_content_width()
	custom_minimum_size.x = ancho + 30.0
