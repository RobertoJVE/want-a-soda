extends SceneTree

const WorldScene = preload("res://mundo.tscn")

func _init() -> void:
	preload("res://tests/datos_prueba.gd").aislar()
	create_timer(30.0, true).timeout.connect(func():
		push_error("FAIL: timeout en prueba de separación")
		quit(1)
	)
	call_deferred("_run")

func _run() -> void:
	var mundo = WorldScene.instantiate()
	root.add_child(mundo)
	current_scene = mundo
	var jugador = mundo.get_node("Jugador(Amado Neftali)")
	jugador.vida = 100000
	jugador.vida_maxima = 100000
	jugador.get_node("TimerEscopeta").stop()
	mundo.get_node("TaserRecursivo/Timer").stop()
	var generador = mundo.get_node("GeneradorEnemigos")
	generador.set_process(false)
	var eventos: Array[Dictionary] = []
	for i in range(5):
		eventos.append({"id": "ESTRES-%d" % i, "sequence": i + 1, "time_s": 0.0, "type": "spawn", "count": 5, "angle": float(i) * TAU / 5.0})
	generador.programar_eventos(eventos)
	var limite: int = generador.obtener_max_enemigos_actual()
	for paso in range(5):
		generador.avanzar_tiempo(0.0)
	var frente: Dictionary = generador.obtener_frente()
	var orden: Array[String] = ["ESTRES-0", "ESTRES-1", "ESTRES-2", "ESTRES-3"]
	var cola_ok: bool = limite == 20 and get_nodes_in_group("enemigo").size() == limite \
		and generador.pendientes() == 1 and frente.get("id") == "ESTRES-4" \
		and frente.get("remaining") == 5 and generador.obtener_orden_ejecutado() == orden
	get_nodes_in_group("enemigo")[0].free()
	var parcial: int = generador.avanzar_tiempo(0.0)
	cola_ok = cola_ok and parcial == 1 and generador.obtener_frente().get("remaining") == 4 \
		and generador.obtener_orden_ejecutado() == orden
	for enemigo in get_nodes_in_group("enemigo").slice(0, 4):
		enemigo.free()
	var reanudados: int = generador.avanzar_tiempo(0.0)
	orden.append("ESTRES-4")
	cola_ok = cola_ok and reanudados == 4 and generador.pendientes() == 0 \
		and get_nodes_in_group("enemigo").size() == limite and generador.obtener_orden_ejecutado() == orden
	print("%s: FIFO conserva eventos al llegar al límite y reanuda al liberar espacio" % ["PASS" if cola_ok else "FAIL"])
	var maximo_global := 0.0
	var separacion_final := INF
	for segundo in range(6):
		for frame in range(60):
			await physics_frame
		var minimo := INF
		var maximo := 0.0
		var izquierda := INF
		var enemigos := get_nodes_in_group("enemigo")
		for enemigo in enemigos:
			var distancia: float = enemigo.global_position.distance_to(jugador.global_position)
			minimo = minf(minimo, distancia)
			maximo = maxf(maximo, distancia)
			izquierda = minf(izquierda, enemigo.global_position.x)
		maximo_global = maxf(maximo_global, maximo)
		if segundo == 5:
			for i in range(enemigos.size()):
				for j in range(i + 1, enemigos.size()):
					separacion_final = minf(separacion_final, enemigos[i].global_position.distance_to(enemigos[j].global_position))
		print("DRIFT segundo %d: min=%.1f max=%.1f left=%.1f player=%.1f enemies=%d" % [segundo + 1, minimo, maximo, izquierda, jugador.global_position.x, enemigos.size()])
	var pasa := maximo_global < 400.0 and separacion_final >= 48.0
	print("%s: enemigos cerca sin fusionarse (máximo %.1f, separación %.1f)" % ["PASS" if pasa else "FAIL", maximo_global, separacion_final])
	quit(0 if pasa and cola_ok else 1)
