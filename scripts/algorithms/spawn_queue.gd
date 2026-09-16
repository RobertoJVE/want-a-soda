class_name SpawnQueue
extends RefCounted

## Especificación J01: Cola circular dinámica
## Responsable: Javier Guzmán
## Uso: Manejo FIFO de eventos de oleada (WaveManager).

var _buffer: Array = []
var _head: int = 0
var _count: int = 0

## Agrega un evento al final de la cola.
## Complejidad: O(1) amortizado. Si se llena, duplica capacidad O(n).
func enqueue(event: Variant) -> void:
	pass

## Devuelve el evento en el frente de la cola sin sacarlo.
## Complejidad: O(1). Devuelve null si está vacía.
func peek() -> Variant:
	return null

## Saca y devuelve el evento en el frente de la cola (wraparound).
## Complejidad: O(1). Devuelve null si está vacía. No usa pop_front() porque desplazaría elementos.
func dequeue() -> Variant:
	return null

## Retorna true si no hay elementos en la cola.
## Complejidad: O(1)
func is_empty() -> bool:
	return true

## Retorna la cantidad actual de elementos.
## Complejidad: O(1)
func size() -> int:
	return 0

## Limpia la cola, liberando referencias y reseteando índices.
## Complejidad: O(1)
func clear() -> void:
	pass
