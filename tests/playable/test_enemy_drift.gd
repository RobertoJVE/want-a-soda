extends SceneTree

const WorldScene = preload("res://mundo.tscn")

func _init() -> void:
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
	while generador.pendientes() > 0:
		generador.despachar_siguiente_evento()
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
	quit(0 if pasa else 1)
