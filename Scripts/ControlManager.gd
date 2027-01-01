
extends Node

signal controlador_cambiado(nuevo_controlador)
signal mando_generico_detectado
signal asignaciones_cambiadas

var archivo_config := ConfigFile.new()
const RUTA_CONFIG := Global.CONFIG_PATH

var space_1: InputEvent
var space_2: InputEvent
var space_3: InputEvent

var dash_1: InputEvent
var dash_2: InputEvent
var dash_3: InputEvent

var reset_1: InputEvent
var reset_2: InputEvent
var reset_3: InputEvent

var heavy_1: InputEvent
var heavy_2: InputEvent
var heavy_3: InputEvent

var grapple_1: InputEvent
var grapple_2: InputEvent
var grapple_3: InputEvent

var left_1: InputEvent
var left_2: InputEvent
var left_3: InputEvent

var right_1: InputEvent
var right_2: InputEvent
var right_3: InputEvent

var act_1: InputEvent
var act_2: InputEvent
var act_3: InputEvent

var grapple_aim_left_1: InputEvent
var grapple_aim_left_2: InputEvent
var grapple_aim_left_3: InputEvent

var grapple_aim_right_1: InputEvent
var grapple_aim_right_2: InputEvent
var grapple_aim_right_3: InputEvent

var grapple_aim_up_1: InputEvent
var grapple_aim_up_2: InputEvent
var grapple_aim_up_3: InputEvent

var grapple_aim_down_1: InputEvent
var grapple_aim_down_2: InputEvent
var grapple_aim_down_3: InputEvent

var Reiniciar_1: InputEvent
var Reiniciar_2: InputEvent
var Reiniciar_3: InputEvent

var Pause_1:InputEvent
var Pause_2:InputEvent
var Pause_3:InputEvent

var bindings_predeterminados: Dictionary = {}

enum controladores { XBOX, PS, PC, TOUCH }

var controlador_actual := controladores.PC
var ultimo_mando_generico: int = -1

const UMBRAL_JOYSTICK: float = 0.25
const UMBRAL_RATON: float = 3.0

const ACCIONES: Array[String] = [
	"space",
	"dash",
	"reset",
	"heavy",
	"grapple",
	"left",
	"right",
	"act",
	"grapple_aim_left",
	"grapple_aim_right",
	"grapple_aim_up",
	"grapple_aim_down",
	"Reiniciar",
	"Pause"
]


func _ready() -> void:
	inicializar_bindings_predeterminados()
	cargar_configuracion()
	aplicar_bindings()

	var mandos := Input.get_connected_joypads()

	if not mandos.is_empty():
		detectar_mando(mandos[0])


# --------------------------------------------------
# INICIALIZAR CONTROLES PREDETERMINADOS
# --------------------------------------------------

func inicializar_bindings_predeterminados() -> void:
	bindings_predeterminados.clear()

	for accion in ACCIONES:
		if not InputMap.has_action(accion):
			continue

		var eventos := InputMap.action_get_events(accion)
		var eventos_copia: Array[InputEvent] = []

		for evento in eventos:
			eventos_copia.append(evento.duplicate())

		bindings_predeterminados[accion] = eventos_copia


# --------------------------------------------------
# CARGAR CONFIGURACIÓN
# --------------------------------------------------

func cargar_configuracion() -> void:
	var error := archivo_config.load(RUTA_CONFIG)

	if error != OK:
		PM.info_print("No se encontró config.cfg. Se usarán controles predeterminados.")

		for accion in ACCIONES:
			if not bindings_predeterminados.has(accion):
				continue

			var eventos: Array = bindings_predeterminados[accion]

			for i in range(1, 4):
				var evento: InputEvent = null

				if eventos.size() >= i:
					evento = eventos[i - 1].duplicate()

				set(accion + "_" + str(i), evento)

		guardar_configuracion()
		return

	for accion in ACCIONES:
		for i in range(1, 4):
			var clave := accion + "_" + str(i)

			if archivo_config.has_section_key("controls", clave):
				var evento = str_to_var(
					archivo_config.get_value("controls", clave)
				)

				if evento is InputEvent:
					set(clave, evento)
				else:
					set(clave, null)
			else:
				set(clave, null)


# --------------------------------------------------
# GUARDAR CONFIGURACIÓN
# --------------------------------------------------

func guardar_configuracion() -> void:
	for accion in ACCIONES:
		for i in range(1, 4):
			var clave := accion + "_" + str(i)
			var evento: InputEvent = get(clave)

			if evento != null:
				archivo_config.set_value(
					"controls",
					clave,
					var_to_str(evento)
				)
			else:
				archivo_config.erase_section_key("controls", clave)

	var error := archivo_config.save(RUTA_CONFIG)

	if error != OK:
		push_error("No se pudo guardar la configuración de controles.")


# --------------------------------------------------
# APLICAR CONTROLES
# --------------------------------------------------

func aplicar_bindings() -> void:
	for accion in ACCIONES:
		if not InputMap.has_action(accion):
			continue

		InputMap.action_erase_events(accion)

		for i in range(1, 4):
			var evento: InputEvent = get(accion + "_" + str(i))

			if evento != null:
				InputMap.action_add_event(accion, evento)

	asignaciones_cambiadas.emit()


# --------------------------------------------------
# BUSCAR CONFLICTOS
# --------------------------------------------------

func buscar_conflicto(evento: InputEvent, binding_actual: String) -> String:
	var accion_actual := binding_actual.get_slice("_", 0)

	for accion in ACCIONES:
		if accion == accion_actual:
			continue

		for i in range(1, 4):
			var evento_existente: InputEvent = get(
				accion + "_" + str(i)
			)

			if evento_existente == null:
				continue

			if evento.is_match(evento_existente):
				return accion

	return ""


# --------------------------------------------------
# RESTABLECER PREDETERMINADOS
# --------------------------------------------------

func restablecer_predeterminados() -> void:
	for accion in bindings_predeterminados:
		var eventos: Array = bindings_predeterminados[accion]

		for i in range(1, 4):
			var evento: InputEvent = null

			if eventos.size() >= i:
				evento = eventos[i - 1].duplicate()

			set(accion + "_" + str(i), evento)

	aplicar_bindings()
	guardar_configuracion()

	PM.info_print("Controles restablecidos a sus valores predeterminados.")


# --------------------------------------------------
# DETECTAR CONTROLADOR
# --------------------------------------------------

func _input(event: InputEvent) -> void:
	if event is InputEventKey:
		if event.pressed and not event.echo:
			cambiar_controlador(controladores.PC)

	elif event is InputEventMouseButton:
		if event.pressed:
			cambiar_controlador(controladores.PC)

	elif event is InputEventMouseMotion:
		if event.relative.length() >= UMBRAL_RATON:
			cambiar_controlador(controladores.PC)

	elif event is InputEventJoypadButton:
		if event.pressed:
			detectar_mando(event.device)

	elif event is InputEventJoypadMotion:
		if abs(event.axis_value) > UMBRAL_JOYSTICK:
			detectar_mando(event.device)


func detectar_mando(device_id: int) -> void:
	var nombre := Input.get_joy_name(device_id).to_lower()

	if "xbox" in nombre:
		ultimo_mando_generico = -1
		cambiar_controlador(controladores.XBOX)

	elif "playstation" in nombre or "dualshock" in nombre or "dualsense" in nombre:
		ultimo_mando_generico = -1
		cambiar_controlador(controladores.PS)

	else:
		cambiar_controlador(controladores.XBOX)

		if ultimo_mando_generico != device_id:
			ultimo_mando_generico = device_id
			mando_generico_detectado.emit()


func cambiar_controlador(nuevo: controladores) -> void:
	if controlador_actual == nuevo:
		return

	controlador_actual = nuevo
	controlador_cambiado.emit(nuevo)

	var nombre := ""

	match nuevo:
		controladores.XBOX:
			nombre = "Xbox"
		controladores.PS:
			nombre = "PlayStation"
		controladores.PC:
			nombre = "PC"
		controladores.TOUCH:
			nombre = "Touch"

	PM.info_print("Plataforma detectada: " + nombre)


# --------------------------------------------------
# ICONOS DE TECLADO, RATÓN Y MANDO
# --------------------------------------------------

func obtener_icono(evento: InputEvent) -> Texture2D:
	if evento == null:
		return Global.icono_tecla_generica

	if evento is InputEventKey:
		var tecla: int = evento.physical_keycode if evento.physical_keycode != 0 else evento.keycode

		var iconos_teclado: Dictionary = {
			KEY_A: Global.icono_a,
			KEY_B: Global.icono_b,
			KEY_C: Global.icono_c,
			KEY_D: Global.icono_d,
			KEY_E: Global.icono_e,
			KEY_F: Global.icono_f,
			KEY_G: Global.icono_g,
			KEY_H: Global.icono_h,
			KEY_I: Global.icono_i,
			KEY_J: Global.icono_j,
			KEY_K: Global.icono_k,
			KEY_L: Global.icono_l,
			KEY_M: Global.icono_m,
			KEY_N: Global.icono_n,
			KEY_O: Global.icono_o,
			KEY_P: Global.icono_p,
			KEY_Q: Global.icono_q,
			KEY_R: Global.icono_r,
			KEY_S: Global.icono_s,
			KEY_T: Global.icono_t,
			KEY_U: Global.icono_u,
			KEY_V: Global.icono_v,
			KEY_W: Global.icono_w,
			KEY_X: Global.icono_x,
			KEY_Y: Global.icono_y,
			KEY_Z: Global.icono_z,

			KEY_0: Global.icono_0,
			KEY_1: Global.icono_1,
			KEY_2: Global.icono_2,
			KEY_3: Global.icono_3,
			KEY_4: Global.icono_4,
			KEY_5: Global.icono_5,
			KEY_6: Global.icono_6,
			KEY_7: Global.icono_7,
			KEY_8: Global.icono_8,
			KEY_9: Global.icono_9,

			KEY_SPACE: Global.icono_space,
			KEY_ENTER: Global.icono_enter,
			KEY_KP_ENTER: Global.icono_kp_enter,
			KEY_ESCAPE: Global.icono_escape,
			KEY_SHIFT: Global.icono_shift,
			KEY_CTRL: Global.icono_ctrl,
			KEY_ALT: Global.icono_alt,
			KEY_TAB: Global.icono_tab,
			KEY_BACKSPACE: Global.icono_backspace,
			KEY_DELETE: Global.icono_delete,
			KEY_INSERT: Global.icono_insert,
			KEY_HOME: Global.icono_home,
			KEY_END: Global.icono_end,
			KEY_PAGEUP: Global.icono_page_up,
			KEY_PAGEDOWN: Global.icono_page_down,
			KEY_CAPSLOCK: Global.icono_caps_lock,
			KEY_NUMLOCK: Global.icono_num_lock,
			KEY_SCROLLLOCK: Global.icono_scroll_lock,
			KEY_PRINT: Global.icono_print_screen,
			KEY_PAUSE: Global.icono_pause,
			KEY_MENU: Global.icono_menu,

			KEY_UP: Global.icono_flecha_arriba,
			KEY_DOWN: Global.icono_flecha_abajo,
			KEY_LEFT: Global.icono_flecha_izquierda,
			KEY_RIGHT: Global.icono_flecha_derecha,

			KEY_F1: Global.icono_f1,
			KEY_F2: Global.icono_f2,
			KEY_F3: Global.icono_f3,
			KEY_F4: Global.icono_f4,
			KEY_F5: Global.icono_f5,
			KEY_F6: Global.icono_f6,
			KEY_F7: Global.icono_f7,
			KEY_F8: Global.icono_f8,
			KEY_F9: Global.icono_f9,
			KEY_F10: Global.icono_f10,
			KEY_F11: Global.icono_f11,
			KEY_F12: Global.icono_f12,

			KEY_MINUS: Global.icono_minus,
			KEY_EQUAL: Global.icono_equal,
			KEY_BRACKETLEFT: Global.icono_bracket_left,
			KEY_BRACKETRIGHT: Global.icono_bracket_right,
			KEY_BACKSLASH: Global.icono_backslash,
			KEY_SEMICOLON: Global.icono_semicolon,
			KEY_APOSTROPHE: Global.icono_apostrophe,
			KEY_COMMA: Global.icono_comma,
			KEY_PERIOD: Global.icono_period,
			KEY_SLASH: Global.icono_slash,

			KEY_KP_0: Global.icono_kp_0,
			KEY_KP_1: Global.icono_kp_1,
			KEY_KP_2: Global.icono_kp_2,
			KEY_KP_3: Global.icono_kp_3,
			KEY_KP_4: Global.icono_kp_4,
			KEY_KP_5: Global.icono_kp_5,
			KEY_KP_6: Global.icono_kp_6,
			KEY_KP_7: Global.icono_kp_7,
			KEY_KP_8: Global.icono_kp_8,
			KEY_KP_9: Global.icono_kp_9,
			KEY_KP_ADD: Global.icono_kp_add,
			KEY_KP_SUBTRACT: Global.icono_kp_subtract,
			KEY_KP_MULTIPLY: Global.icono_kp_multiply,
			KEY_KP_DIVIDE: Global.icono_kp_divide,
			KEY_KP_PERIOD: Global.icono_kp_decimal
		}

		return iconos_teclado.get(tecla, Global.icono_tecla_generica)

	if evento is InputEventMouseButton:
		match evento.button_index:
			MOUSE_BUTTON_LEFT:
				return Global.icono_raton_izquierdo
			MOUSE_BUTTON_RIGHT:
				return Global.icono_raton_derecho
			MOUSE_BUTTON_MIDDLE:
				return Global.icono_raton_medio
			MOUSE_BUTTON_XBUTTON1:
				return Global.icono_raton_x1
			MOUSE_BUTTON_XBUTTON2:
				return Global.icono_raton_x2
			MOUSE_BUTTON_WHEEL_UP:
				return Global.icono_rueda_arriba
			MOUSE_BUTTON_WHEEL_DOWN:
				return Global.icono_rueda_abajo

		return Global.icono_raton_generico

	if evento is InputEventJoypadButton:
		return obtener_icono_mando(evento.button_index)

	if evento is InputEventJoypadMotion:
		return obtener_icono_stick(evento.axis, evento.axis_value)

	return Global.icono_tecla_generica


# --------------------------------------------------
# ICONOS DE BOTONES DEL MANDO
# --------------------------------------------------

func obtener_icono_mando(boton: JoyButton) -> Texture2D:
	match controlador_actual:
		controladores.XBOX:
			match boton:
				JOY_BUTTON_A: return Global.icono_xbox_a
				JOY_BUTTON_B: return Global.icono_xbox_b
				JOY_BUTTON_X: return Global.icono_xbox_x
				JOY_BUTTON_Y: return Global.icono_xbox_y
				JOY_BUTTON_LEFT_SHOULDER: return Global.icono_xbox_lb
				JOY_BUTTON_RIGHT_SHOULDER: return Global.icono_xbox_rb
				JOY_BUTTON_LEFT_STICK: return Global.icono_xbox_ls
				JOY_BUTTON_RIGHT_STICK: return Global.icono_xbox_rs
				JOY_BUTTON_START: return Global.icono_xbox_start
				JOY_BUTTON_BACK: return Global.icono_xbox_back
				JOY_BUTTON_DPAD_UP: return Global.icono_xbox_dpad_arriba
				JOY_BUTTON_DPAD_DOWN: return Global.icono_xbox_dpad_abajo
				JOY_BUTTON_DPAD_LEFT: return Global.icono_xbox_dpad_izquierda
				JOY_BUTTON_DPAD_RIGHT: return Global.icono_xbox_dpad_derecha

			return Global.icono_xbox_generico

		controladores.PS:
			match boton:
				JOY_BUTTON_A: return Global.icono_ps_cruz
				JOY_BUTTON_B: return Global.icono_ps_circulo
				JOY_BUTTON_X: return Global.icono_ps_cuadrado
				JOY_BUTTON_Y: return Global.icono_ps_triangulo
				JOY_BUTTON_LEFT_SHOULDER: return Global.icono_ps_l1
				JOY_BUTTON_RIGHT_SHOULDER: return Global.icono_ps_r1
				JOY_BUTTON_LEFT_STICK: return Global.icono_ps_l3
				JOY_BUTTON_RIGHT_STICK: return Global.icono_ps_r3
				JOY_BUTTON_START: return Global.icono_ps_options
				JOY_BUTTON_BACK: return Global.icono_ps_share
				JOY_BUTTON_DPAD_UP: return Global.icono_ps_dpad_arriba
				JOY_BUTTON_DPAD_DOWN: return Global.icono_ps_dpad_abajo
				JOY_BUTTON_DPAD_LEFT: return Global.icono_ps_dpad_izquierda
				JOY_BUTTON_DPAD_RIGHT: return Global.icono_ps_dpad_derecha

			return Global.icono_ps_generico

	return Global.icono_tecla_generica


# --------------------------------------------------
# ICONOS DE STICKS Y GATILLOS
# --------------------------------------------------

func obtener_icono_stick(eje: JoyAxis, valor: float) -> Texture2D:
	if abs(valor) < UMBRAL_JOYSTICK:
		return Global.icono_tecla_generica

	var xbox := controlador_actual == controladores.XBOX

	match eje:
		JOY_AXIS_LEFT_X:
			if xbox:
				return Global.icono_xbox_stick_izquierdo_izquierda if valor < 0 else Global.icono_xbox_stick_izquierdo_derecha
			else:
				return Global.icono_ps_stick_izquierdo_izquierda if valor < 0 else Global.icono_ps_stick_izquierdo_derecha

		JOY_AXIS_LEFT_Y:
			if xbox:
				return Global.icono_xbox_stick_izquierdo_arriba if valor < 0 else Global.icono_xbox_stick_izquierdo_abajo
			else:
				return Global.icono_ps_stick_izquierdo_arriba if valor < 0 else Global.icono_ps_stick_izquierdo_abajo

		JOY_AXIS_RIGHT_X:
			if xbox:
				return Global.icono_xbox_stick_derecho_izquierda if valor < 0 else Global.icono_xbox_stick_derecho_derecha
			else:
				return Global.icono_ps_stick_derecho_izquierda if valor < 0 else Global.icono_ps_stick_derecho_derecha

		JOY_AXIS_RIGHT_Y:
			if xbox:
				return Global.icono_xbox_stick_derecho_arriba if valor < 0 else Global.icono_xbox_stick_derecho_abajo
			else:
				return Global.icono_ps_stick_derecho_arriba if valor < 0 else Global.icono_ps_stick_derecho_abajo

		JOY_AXIS_TRIGGER_LEFT:
			return Global.icono_xbox_lt if xbox else Global.icono_ps_l2

		JOY_AXIS_TRIGGER_RIGHT:
			return Global.icono_xbox_rt if xbox else Global.icono_ps_r2

	return Global.icono_tecla_generica


func actualizar_texto_controles(
	texto: RichTextLabel,
	accion: String,
	mensaje: String = "Presiona ",
	final: String = " para reiniciar."
) -> void:

	texto.clear()
	texto.add_text(mensaje)

	for i in range(1, 4):
		var evento: InputEvent = get(accion + "_" + str(i))

		if evento == null:
			continue

		var icono: Texture2D = obtener_icono(evento)

		if icono != null:
			texto.add_image(icono, 24, 24)

		if i < 3:
			var siguiente: bool = false

			for j in range(i + 1, 4):
				if get(accion + "_" + str(j)) != null:
					siguiente = true
					break

			if siguiente:
				texto.add_text(", ")

	texto.add_text(final)
