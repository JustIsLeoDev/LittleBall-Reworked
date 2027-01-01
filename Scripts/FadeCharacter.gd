
extends RichTextEffect
class_name FadeCharacter

var bbcode: String = "fadein"
var fade_out: bool = false

var velocidad: float = 5.0
var retraso_caracter: float = 0.035

var tiempos_caracteres: Dictionary = {}
var caracteres_procesados: int = 0


func _process_custom_fx(char_fx: CharFXTransform) -> bool:
	var indice: int = char_fx.relative_index
	var progreso: float

	if tiempos_caracteres.has(indice):
		var tiempo_inicio: float = tiempos_caracteres[indice]
		var tiempo_actual: float = Time.get_ticks_msec() / 1000.0

		progreso = clampf(
			(tiempo_actual - tiempo_inicio) * velocidad,
			0.0,
			1.0
		)
	else:
		var retraso: float = float(indice) * retraso_caracter

		progreso = clampf(
			(char_fx.elapsed_time - retraso) * velocidad,
			0.0,
			1.0
		)

	if not fade_out and progreso > 0.0:
		caracteres_procesados = maxi(
			caracteres_procesados,
			indice + 1
		)

	if fade_out:
		progreso = 1.0 - progreso

	char_fx.color.a *= progreso

	return true
