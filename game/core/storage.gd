class_name Storage
extends RefCounted
## Lectura y escritura de JSON resistentes a cortes y archivos dañados.
## Se escribe aparte, la versión anterior pasa a ".bak" y al final se renombra.

## Devuelve el diccionario guardado; si está dañado, recurre a la copia anterior.
static func read(path: String, accepts: Callable) -> Dictionary:
	for candidate in [path, path + ".bak"]:
		if not FileAccess.file_exists(candidate):
			continue
		var json := JSON.new()
		if json.parse(FileAccess.get_file_as_string(candidate)) == OK and json.data is Dictionary \
				and accepts.call(json.data):
			return json.data
		# Se aparta en lugar de sobrescribirlo, para poder recuperarlo a mano.
		DirAccess.rename_absolute(candidate, candidate + ".dañado")
		push_warning("Archivo no válido, apartado como %s.dañado" % candidate)
	return {}

static func write(path: String, data: Dictionary) -> bool:
	var temp := path + ".tmp"
	var file := FileAccess.open(temp, FileAccess.WRITE)
	if file == null:
		push_error("No se puede escribir %s" % temp)
		return false
	file.store_string(JSON.stringify(data))
	file.flush()
	file.close()
	if FileAccess.file_exists(path):
		DirAccess.rename_absolute(path, path + ".bak")
	return DirAccess.rename_absolute(temp, path) == OK

static func remove(path: String) -> void:
	for suffix in ["", ".bak", ".tmp", ".dañado", ".bak.dañado"]:
		if FileAccess.file_exists(path + suffix):
			DirAccess.remove_absolute(path + suffix)
