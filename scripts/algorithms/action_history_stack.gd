class_name ActionHistoryStack
extends RefCounted

## Especificación J01: Pila de historiales (Snapshots)
## Responsable: Javier Guzmán
## Uso: Almacenar estados del inventario para la función Undo académico.
## Límite: 64 snapshots máximo.

var _data: Array = []

## Agrega un snapshot haciendo una copia profunda del estado.
## Complejidad: O(1) amortizado para el push, O(n) por la copia del build.
## Si excede los 64 elementos, elimina el más antiguo (coste O(H) documentado).
func push(snapshot: Dictionary) -> void:
	pass

## Extrae y devuelve el snapshot más reciente (LIFO).
## Complejidad: O(1). Devuelve un diccionario vacío si no hay historial.
func pop() -> Dictionary:
	return {}

## Devuelve el snapshot más reciente sin extraerlo.
## Complejidad: O(1). Devuelve un diccionario vacío si no hay historial.
func peek() -> Dictionary:
	return {}

## Retorna true si el historial está vacío (deshabilita botón Undo).
## Complejidad: O(1)
func is_empty() -> bool:
	return true

## Vacía el historial completamente (ej. al reiniciar partida).
## Complejidad: O(1)
func clear() -> void:
	pass
