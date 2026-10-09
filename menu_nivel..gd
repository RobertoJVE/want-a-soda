extends CanvasLayer

# --- 1. BASE DE DATOS DE ARMAS Y PASIVAS ---
var armas_agresivas = [
	{"nombre": "Machete", "desc": "Un corvo afilado que corta a los enemigos."},
	{"nombre": "Taser", "desc": "Dispara rayos eléctricos al enemigo más cercano."},
	{"nombre": "Garrafón de agua", "desc": "Lanza un garrafón de agua en direcciones aleatorias."},
	{"nombre": "Molotov", "desc": "Lanza un envase que explota y deja fuego en el suelo."},
	{"nombre": "capirucho", "desc": "Dispara un capirucho que gira al rededor de Amado Neftali."},
	{"nombre": "Perro Aguacatero", "desc": "Un fiel chucho que muerde a los enemigos cercanos."}
]

var armas_pasivas = [
	{"nombre": "Botas Timberland", "desc": "Aumenta tu velocidad de movimiento en un 20%."},
	{"nombre": "Bufanda del Fas", "desc": "Aumenta tu vida máxima en 50 puntos."},
	{"nombre": "Raptor", "desc": "Aumenta tu velocidad de disparo en un 15%."},
	{"nombre": "Guantes de ladrón", "desc": "Atrae las monedas desde más lejos."},
	{"nombre": "Chaleco antibalas", "desc": "Reduce el daño que recibes en un 10%."},
	{"nombre": "Radio emitiendo Rancheras", "desc": "Regeneras 1 punto de vida cada 5 segundos."},
	{"nombre": "Frederick", "desc": "No hace nada."}
]

# --- VARIABLES PARA EL CHECKPOINT DE LA U ---
var opciones_actuales = [] # Guarda las 3 opciones que salieron en pantalla
var historial_mejoras = [] # ¡ESTA ES TU PILA (STACK)! (Usaremos append y pop_back)

func _ready():
	# Por defecto lo ocultamos para que no estorbe al jugar
	hide() 

# --- 2. LÓGICA DE SELECCIÓN ALEATORIA ---
func generar_opciones():
	var opciones_elegidas = []
	
	# Clonamos las listas para no borrar las originales al sacar opciones al azar
	var agresivas_disponibles = armas_agresivas.duplicate()
	var pasivas_disponibles = armas_pasivas.duplicate()
	
	agresivas_disponibles.shuffle() # Desordena la lista al azar
	pasivas_disponibles.shuffle()   # Desordena la lista al azar
	
	# Decidimos al azar: 0 = (2 Agresivas, 1 Pasiva), 1 = (1 Agresiva, 2 Pasivas)
	var tipo_combo = randi() % 2 
	
	if tipo_combo == 0:
		# 2 Agresivas y 1 Pasiva
		opciones_elegidas.append(agresivas_disponibles[0])
		opciones_elegidas.append(agresivas_disponibles[1])
		opciones_elegidas.append(pasivas_disponibles[0])
	else:
		# 1 Agresiva y 2 Pasivas
		opciones_elegidas.append(agresivas_disponibles[0])
		opciones_elegidas.append(pasivas_disponibles[0])
		opciones_elegidas.append(pasivas_disponibles[1])
		
	# Desordenamos el resultado final para que la pasiva no quede siempre en el mismo lugar
	opciones_elegidas.shuffle()
	
	print("Las 3 opciones para este nivel son: ", opciones_elegidas)
	
	# Guardamos las opciones para saber qué eligió el jugador al darle clic
	opciones_actuales = opciones_elegidas.duplicate()
	
	# Llamamos a la función que escribirá los textos en los botones
	actualizar_textos_de_botones(opciones_elegidas)


func actualizar_textos_de_botones(opciones):
	# Escribimos los datos de la primera opción aleatoria en el Botón 1
	$VBoxContainer/Boton1/HBoxContainer/VBoxContainer/Titulo.text = opciones[0]["nombre"]
	$VBoxContainer/Boton1/HBoxContainer/VBoxContainer/Desc.text = opciones[0]["desc"]
	
	# Escribimos los datos de la segunda opción en el Botón 2
	$VBoxContainer/Boton2/HBoxContainer/VBoxContainer/Titulo.text = opciones[1]["nombre"]
	$VBoxContainer/Boton2/HBoxContainer/VBoxContainer/Desc.text = opciones[1]["desc"]
	
	# Escribimos los datos de la tercera opción en el Botón 3
	$VBoxContainer/Boton3/HBoxContainer/VBoxContainer/Titulo.text = opciones[2]["nombre"]
	$VBoxContainer/Boton3/HBoxContainer/VBoxContainer/Desc.text = opciones[2]["desc"]


# --- 3. FUNCIONES DE LOS BOTONES ---

func _on_boton_1_pressed() -> void:
	seleccionar_mejora(0)

func _on_boton_2_pressed() -> void:
	seleccionar_mejora(1)

func _on_boton_3_pressed() -> void:
	seleccionar_mejora(2)

func seleccionar_mejora(indice):
	var mejora_elegida = opciones_actuales[indice]
	
	# 1. Agregamos a la Pila (PUSH)
	historial_mejoras.append(mejora_elegida)
	
	print("¡Elegiste: ", mejora_elegida["nombre"], "!")
	print("Historial de la Pila: ", historial_mejoras)
	
	# 2. Reanudamos el juego y ocultamos el menú
	get_tree().paused = false
	hide()


# --- BOTÓN DE DESHACER (POP DE LA PILA) ---
func _on_button_pressed() -> void:
	if historial_mejoras.size() > 0:
		# Sacamos el último elemento de la pila (POP)
		var mejora_borrada = historial_mejoras.pop_back()
		print("¡Deshiciste la mejora: ", mejora_borrada["nombre"], "!")
		print("Historial actual: ", historial_mejoras)
	else:
		print("El historial está vacío. ¡No hay nada que deshacer!")
