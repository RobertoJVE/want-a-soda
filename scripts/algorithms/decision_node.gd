class_name DecisionNode
extends RefCounted

var id: String
var pregunta: String
var condicion: String
var accion: String
var hijo_si: DecisionNode
var hijo_no: DecisionNode

func _init(nuevo_id: String, nueva_pregunta: String = "", nueva_condicion: String = "", nueva_accion: String = "") -> void:
	id = nuevo_id
	pregunta = nueva_pregunta
	condicion = nueva_condicion
	accion = nueva_accion
