class_name EnemyDecisionTree
extends RefCounted

const DecisionNodeScript = preload("res://scripts/algorithms/decision_node.gd")
var raiz: DecisionNode

func _init() -> void:
	raiz = DecisionNodeScript.new("contacto", "¿Está a distancia de contacto?", "en_contacto")
	var poca_vida = DecisionNodeScript.new("vida_baja", "¿Tiene la mitad de vida o menos?", "poca_vida")
	var cooldown = DecisionNodeScript.new("cooldown_listo", "¿Terminó el cooldown de ataque?", "cooldown_listo")
	raiz.hijo_no = DecisionNodeScript.new("acercarse", "", "", "acercarse")
	raiz.hijo_si = poca_vida
	poca_vida.hijo_si = DecisionNodeScript.new("retroceder", "", "", "retroceder")
	poca_vida.hijo_no = cooldown
	cooldown.hijo_si = DecisionNodeScript.new("atacar", "", "", "atacar")
	cooldown.hijo_no = DecisionNodeScript.new("esperar", "", "", "esperar")

func decidir(nodo: DecisionNode, situacion: Dictionary) -> Dictionary:
	var camino: Array[String] = []
	var respuestas: Array[bool] = []
	var accion := _decidir_recursivo(nodo, situacion, camino, respuestas)
	return {"action_id": accion, "path_ids": camino, "answers": respuestas, "question_count": respuestas.size()}

func _decidir_recursivo(nodo: DecisionNode, situacion: Dictionary, camino: Array[String], respuestas: Array[bool]) -> String:
	camino.append(nodo.id)
	if nodo.accion != "":
		return nodo.accion
	var respuesta := false
	match nodo.condicion:
		"en_contacto": respuesta = bool(situacion.get("en_contacto", false))
		"poca_vida": respuesta = float(situacion.get("vida", 0)) <= float(situacion.get("vida_maxima", 0)) * 0.5
		"cooldown_listo": respuesta = float(situacion.get("cooldown", 0)) <= 0.0
	respuestas.append(respuesta)
	return _decidir_recursivo(nodo.hijo_si if respuesta else nodo.hijo_no, situacion, camino, respuestas)

func recorridos() -> Dictionary:
	var pre: Array[String] = []
	var ino: Array[String] = []
	var post: Array[String] = []
	_recorrer(raiz, pre, ino, post)
	return {"preorden": pre, "inorden": ino, "postorden": post}

func _recorrer(nodo: DecisionNode, pre: Array[String], ino: Array[String], post: Array[String]) -> void:
	pre.append(nodo.id)
	if nodo.hijo_si != null:
		_recorrer(nodo.hijo_si, pre, ino, post)
	ino.append(nodo.id)
	if nodo.hijo_no != null:
		_recorrer(nodo.hijo_no, pre, ino, post)
	post.append(nodo.id)
