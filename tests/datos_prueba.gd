extends RefCounted

static func aislar() -> void:
	# Cada runner conserva la persistencia real sin leer ni escribir partidas del jugador.
	ProjectSettings.set_setting("application/config/use_custom_user_dir", true)
	ProjectSettings.set_setting("application/config/custom_user_dir_name",
		"Want a Soda QA/%d-%d" % [OS.get_process_id(), Time.get_ticks_usec()])
	var resultado := DirAccess.make_dir_recursive_absolute(OS.get_user_data_dir())
	if resultado != OK:
		push_error("No se pudo crear el directorio de datos de la prueba: %s" % error_string(resultado))
