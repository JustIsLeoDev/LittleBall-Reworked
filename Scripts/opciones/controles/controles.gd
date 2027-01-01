
extends VBoxContainer

var binding_seleccionado: String = ""
var esperando_entrada: bool = false

@onready var jump_1: TextureButton = $VScrollBar/VBoxContainer/HBoxContainer/jump_1
@onready var jump_2: TextureButton = $VScrollBar/VBoxContainer/HBoxContainer/jump_2
@onready var jump_3: TextureButton = $VScrollBar/VBoxContainer/HBoxContainer/jump_3

@onready var dash_1: TextureButton = $VScrollBar/VBoxContainer/HBoxContainer2/dash_1
@onready var dash_2: TextureButton = $VScrollBar/VBoxContainer/HBoxContainer2/dash_2
@onready var dash_3: TextureButton = $VScrollBar/VBoxContainer/HBoxContainer2/dash_3

@onready var act_1: TextureButton = $"VScrollBar/VBoxContainer/HBoxContainer3/act_1"
@onready var act_2: TextureButton = $"VScrollBar/VBoxContainer/HBoxContainer3/act_2"
@onready var act_3: TextureButton = $VScrollBar/VBoxContainer/HBoxContainer3/act_3

@onready var Pause_1: TextureButton = $VScrollBar/VBoxContainer/HBoxContainer4/Pause_1
@onready var Pause_2: TextureButton = $VScrollBar/VBoxContainer/HBoxContainer4/Pause_2
@onready var Pause_3: TextureButton = $VScrollBar/VBoxContainer/HBoxContainer4/Pause_3


var botones_bindings: Dictionary = {
	"space_1": null,
	"space_2": null,
	"space_3": null,
	"dash_1": null,
	"dash_2": null,
	"dash_3": null,
	"reset_1": null,
	"reset_2": null,
	"reset_3": null,
	"heavy_1": null,
	"heavy_2": null,
	"heavy_3": null,
	"grapple_1": null,
	"grapple_2": null,
	"grapple_3": null,
	"act_1": null,
	"act_2": null,
	"act_3": null,
	"Pause_1": null,
	"Pause_2": null,
	"Pause_3": null
}


func _ready() -> void:
	botones_bindings["space_1"] = jump_1
	botones_bindings["space_2"] = jump_2
	botones_bindings["space_3"] = jump_3

	botones_bindings["dash_1"] = dash_1
	botones_bindings["dash_2"] = dash_2
	botones_bindings["dash_3"] = dash_3
	
	botones_bindings["act_1"] = act_1
	botones_bindings["act_2"] = act_2
	botones_bindings["act_3"] = act_3
	
	botones_bindings["Pause_1"] = Pause_1
	botones_bindings["Pause_2"] = Pause_2
	botones_bindings["Pause_3"] = Pause_3

	for nombre in botones_bindings:
		var boton: TextureButton = botones_bindings[nombre]

		if boton != null:
			boton.pressed.connect(_seleccionar_binding.bind(nombre))

			boton.visible = true
			boton.modulate = Color.WHITE
			boton.self_modulate = Color.WHITE
			boton.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST

			actualizar_icono(nombre)

	ControlManager.controlador_cambiado.connect(_al_cambiar_controlador)

	print("\n--- ICONOS DE CONTROLES ---")

	for nombre in botones_bindings:
		var evento = ControlManager.get(nombre)
		var boton = botones_bindings[nombre]

		print(
			nombre,
			" | Evento: ", evento,
			" | Botón: ", boton,
			" | Textura: ", boton.texture_normal if boton != null else "SIN BOTON"
		)


# --------------------------------------------------
# ICONOS
# --------------------------------------------------

func actualizar_icono(nombre: String) -> void:
	var boton: TextureButton = botones_bindings[nombre]

	if boton == null:
		return

	var evento: InputEvent = ControlManager.get(nombre)

	if evento == null:
		boton.texture_normal = Global.icono_tecla_generica
	else:
		boton.texture_normal = ControlManager.obtener_icono(evento)


func actualizar_todos_los_iconos() -> void:
	for nombre in botones_bindings:
		actualizar_icono(nombre)


func _al_cambiar_controlador(_nuevo_controlador) -> void:
	actualizar_todos_los_iconos()


# --------------------------------------------------
# SELECCIONAR BINDING
# --------------------------------------------------

func _seleccionar_binding(nombre: String) -> void:
	binding_seleccionado = nombre
	esperando_entrada = true

	print("Esperando entrada para: ", nombre)

func _input(event: InputEvent) -> void:
	if not esperando_entrada:
		return

	if event is InputEventKey:
		if not event.pressed or event.echo:
			return

	elif event is InputEventMouseButton:
		if not event.pressed:
			return

	elif event is InputEventJoypadButton:
		if not event.pressed:
			return

	elif event is InputEventJoypadMotion:
		if abs(event.axis_value) < ControlManager.UMBRAL_JOYSTICK:
			return

	else:
		return

	# Comprobar entradas duplicadas.
	var conflicto: String = ControlManager.buscar_conflicto(
		event,
		binding_seleccionado
	)

	if conflicto != "":
		PM.info_print(
			"Esta entrada ya está asignada a: " + conflicto
		)

		esperando_entrada = false
		binding_seleccionado = ""

		get_viewport().set_input_as_handled()
		return

	# Guardar la entrada.
	ControlManager.set(binding_seleccionado, event)

	# Dejar vacíos los otros dos espacios de la misma acción.
	var accion: String = binding_seleccionado.get_slice("_", 0)

	ControlManager.set(accion + "_1", event)
	ControlManager.set(accion + "_2", null)
	ControlManager.set(accion + "_3", null)

	ControlManager.aplicar_bindings()
	ControlManager.guardar_configuracion()

	actualizar_todos_los_iconos()

	esperando_entrada = false
	binding_seleccionado = ""

	get_viewport().set_input_as_handled()

func _on_restablecer_controles_pressed() -> void:
	esperando_entrada = false
	binding_seleccionado = ""

	ControlManager.restablecer_predeterminados()

	actualizar_todos_los_iconos()

	PM.info_print("Controles restablecidos.")
