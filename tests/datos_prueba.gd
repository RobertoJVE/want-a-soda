extends SceneTree

var _directorio_prueba := ""

func aislar() -> void:
	# Una carpeta por corrida permite que los runners se ejecuten en paralelo.
	ProjectSettings.set_setting("application/config/use_custom_user_dir", true)
	ProjectSettings.set_setting("application/config/custom_user_dir_name",
		"Want a Soda QA/%d-%d" % [OS.get_process_id(), Time.get_ticks_usec()])
	var ruta := OS.get_user_data_dir()
	var resultado := DirAccess.make_dir_recursive_absolute(ruta)
	if resultado != OK:
		push_error("No se pudo crear el directorio de datos de la prueba: %s" % error_string(resultado))
		quit(1)
		return
	_directorio_prueba = ruta

func _finalize() -> void:
	if _directorio_prueba.is_empty():
		return
	for archivo in DirAccess.get_files_at(_directorio_prueba):
		DirAccess.remove_absolute(_directorio_prueba.path_join(archivo))
	var resultado := DirAccess.remove_absolute(_directorio_prueba)
	if resultado != OK:
		push_warning("No se pudo limpiar el directorio de datos de la prueba: %s" % error_string(resultado))
