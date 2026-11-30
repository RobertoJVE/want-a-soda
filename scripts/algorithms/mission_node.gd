class_name MissionNode
extends RefCounted

var id: String
var nombre: String
var tipo: String
var umbral: int
var recompensa: int = 0 # Vida que entrega la gaseosa al completar la misión.
var padre: MissionNode
var hijos: Array[MissionNode] = []
var completada := false

func _init(nuevo_id: String, nuevo_nombre: String, nuevo_tipo: String = "", nuevo_umbral: int = 0, nueva_recompensa: int = 0) -> void:
	id = nuevo_id
	nombre = nuevo_nombre
	tipo = nuevo_tipo
	umbral = nuevo_umbral
	recompensa = nueva_recompensa

func agregar_hijo(hijo: MissionNode) -> bool:
	if hijo == null or hijo == self or hijo.padre != null or hijos.has(hijo):
		return false
	var ancestro: MissionNode = self
	while ancestro != null:
		if ancestro == hijo:
			return false
		ancestro = ancestro.padre
	hijo.padre = self
	hijos.append(hijo)
	return true
