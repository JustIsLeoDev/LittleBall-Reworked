
extends RichTextEffect
class_name FadeCharacter

var bbcode: String = "fadein"
var fade_out: bool = false

var velocidad: float = 5.0
var retraso_caracter: float = 0.035

# Ya no es static: cada instancia tiene sus propios tiempos.
var tiempos_caracteres: Dictionary = {}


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
		# Conserva el comportamiento original para MusicManager.
		var retraso: float = float(indice) * retraso_caracter

		progreso = clampf(
			(char_fx.elapsed_time - retraso) * velocidad,
			0.0,
			1.0
		)

	if fade_out:
		progreso = 1.0 - progreso

	char_fx.color.a *= progreso

	return true
