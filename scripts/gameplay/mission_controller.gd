extends Node

signal vista_cambio(vista: Dictionary)

const MissionTreeScript = preload("res://scripts/algorithms/mission_tree.gd")

var arbol: MissionTree
var run_token: int
var progreso := {"bajas": 0, "centavos": 0, "mejoras": 0, "cigarros": 0}
var _hechos := {"bajas": {}, "centavos": {}, "mejoras": {}, "cigarros": {}}
var ultimo_resultado := "Comenzar turno"

func _ready() -> void:
	run_token = get_parent().get_instance_id()
	arbol = MissionTreeScript.crear_desde_definiciones(MissionTreeScript.DEFINICIONES)
	assert(arbol != null)
	arbol.actualizar_desde_progreso(progreso)
	var generador = get_parent().get_node_or_null("GeneradorEnemigos")
	if generador != null:
		generador.enemigo_creado.connect(conectar_enemigo)
	var jugador = get_parent().get_node_or_null("Jugador(Amado Neftali)")
	if jugador != null:
		jugador.mejora_confirmada.connect(_on_mejora_confirmada)
	_publicar()

func conectar_enemigo(enemigo: Node) -> void:
	enemigo.muerte_real.connect(_on_muerte_real)
	enemigo.moneda_creada.connect(conectar_moneda)

func conectar_moneda(moneda: Node) -> void:
	moneda.moneda_recogida.connect(_on_moneda_recogida)

func _on_muerte_real(id: int) -> void:
	registrar_hecho("bajas", id, run_token)

func _on_moneda_recogida(id: int) -> void:
	registrar_hecho("centavos", id, run_token)

func _on_mejora_confirmada(id: int) -> void:
	registrar_hecho("mejoras", id, run_token)

func registrar_hecho(tipo: String, id: int, token: int) -> Dictionary:
	if token != run_token:
		return {"ok": false, "code": "STALE_RUN"}
	if not _hechos.has(tipo):
		return {"ok": false, "code": "UNKNOWN_EVENT"}
	if _hechos[tipo].has(id):
		return {"ok": false, "code": "DUPLICATE_EVENT"}
	_hechos[tipo][id] = true
	progreso[tipo] += 1
	var nuevas := arbol.actualizar_desde_progreso(progreso)
	_aplicar_recompensas(nuevas)
	ultimo_resultado = "%s #%d → %s" % [tipo, id, ", ".join(nuevas) if not nuevas.is_empty() else "sin objetivo nuevo"]
	_publicar()
	return {"ok": true, "code": "OK", "completed_ids": nuevas}

func intentar_completar(id: String) -> Dictionary:
	var resultado := arbol.completar_mision(id, progreso)
	if resultado["ok"]:
		_aplicar_recompensas([id])
	ultimo_resultado = "%s: %s" % [id, resultado["code"]]
	_publicar()
	return resultado

# Efecto en la partida: cada misión completada entrega una gaseosa que cura a Amado.
# EstadoMundo.misiones guarda qué misión ya pagó, así no se premia dos veces.
func _aplicar_recompensas(ids: Array) -> int:
	var mundo = get_parent()
	var estado = mundo.estado if "estado" in mundo else null
	var jugador = mundo.get_node_or_null("Jugador(Amado Neftali)")
	var total := 0
	for id in ids:
		var nodo: MissionNode = arbol.indice.get(id)
		if nodo == null or nodo.recompensa <= 0:
			continue
		if estado != null and not estado.registrar_mision(id, nodo.recompensa):
			continue
		total += nodo.recompensa
	if total > 0 and jugador != null and jugador.has_method("curar"):
		var curado: int = jugador.curar(total)
		print("🥤 Misión completada: gaseosa de +%d de vida (curó %d)." % [total, curado])
	return total

func obtener_vista() -> Dictionary:
	return {"filas": arbol.preorden(), "postorden": arbol.postorden(), "altura": arbol.altura(), "hojas": arbol.contar_hojas(),
		"disponibles": arbol.misiones_disponibles(), "recompensa_total": arbol.recompensa_rama(arbol.raiz.id), "progreso": progreso.duplicate(true), "mensaje": ultimo_resultado}

func _publicar() -> void:
	vista_cambio.emit(obtener_vista())
