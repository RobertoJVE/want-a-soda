# Want a Soda? Amado y peligroso

Vertical slice jugable en **Godot 4.7.2 stable** que integra estructuras de datos lineales, recursión, grafos (BFS/DFS), diccionarios de estado en tiempo real, árboles, ordenamiento y búsqueda dentro de la jugabilidad.

## Integrantes del grupo:

-Rene Serrano.\
-Carlos Valencia.\
-Roberto Villacorta.\
-Guillermo Córdova.\
-Javier Guzmán.

## Abrir y ejecutar

Versión verificada: **Godot 4.7.2 stable**, renderer GL Compatibility.

1. En el Project Manager de Godot, pulsa **Import** y selecciona `project.godot`.
2. En el editor, pulsa **F5**. La escena principal configurada es `menu_principal.tscn`, con tres opciones:
   - **JUGAR:** partida normal en `mundo.tscn`.
   - **HAPPY HOUR:** partida de 60 segundos en `happy_hour.tscn` (ver más abajo).
   - **SALIR:** cierra el juego.

## Controles

| Tecla | Acción |
|---|---|
| **Flechas** | Mover a Amado Neftalí. La escopeta y las armas equipadas disparan solas al enemigo más cercano. |
| **P** | Pausar / reanudar. Con el menú de nivel abierto o con el Game Over, P no reanuda: hay que elegir la mejora o reiniciar. |
| **R** | Reiniciar la partida. La cola, el historial y el estado del mundo nacen limpios. |
| **F3** | Abrir / cerrar el panel de árboles. **Pausa** el juego mientras está abierto; no borra enemigos. También se cierra con su botón. |
| **K** | Abrir / cerrar el ranking (QuickSort y búsqueda binaria). Pausa el juego. No se abre sobre el menú de nivel, el panel F3 ni el Game Over. |
| **Esc** | Abrir / cerrar el **menú de pausa**: continuar, reiniciar y salir al menú principal (los dos piden confirmación), volumen de música y general, pantalla completa y la guía de controles. Pausa todo, también el reloj de Happy Hour. No se abre sobre el menú de nivel, el Game Over, la victoria, el panel F3 ni el ranking. |
| **I** | Abrir / cerrar el **inventario**: escopeta, armas (N/5) y pasivos (N/5) que Amado tiene en ese momento, con ícono y nivel. Pausa el juego; I o Esc lo cierran. |
| **B** | Atajo de demostración: activa la fase del jefe en partida normal, durante el juego y sin menús abiertos. |
| **N** | Silenciar / activar la música (solo la música; el volumen general no cambia). |
| **F11** | Pantalla completa / ventana. El juego arranca en pantalla completa y recuerda la elección. |

**Game Over:** al llegar la vida a 0 aparece la pantalla de Game Over con **Reintentar (R)** y **SALIR**, que vuelve al menú principal.

**Happy Hour:** partida de 60 segundos más intensa. Amado empieza con el Taser equipado, las mejoras se eligen solas al subir de nivel y el puntaje suma bajas, monedas y cajas con multiplicador de racha. En la **pantalla final** se escribe el nombre para su ranking propio (**Enter** guarda, **Esc** no guarda); después **R** juega otra vez y **M** o **Esc** vuelven al menú principal. Durante la partida, Esc abre el menú de pausa; en la pantalla final P y F3 no hacen nada.

**Música:** el menú principal tiene su canción en loop; la partida normal y Happy Hour comparten otra canción que empieza en un punto al azar (Happy Hour la toca a ×1.25).

## Mecánicas

- **Ruta táctica y paquetes de cigarros:** una línea guía amarilla calculada con **BFS** traza la ruta más corta hacia el siguiente paquete de cigarros rodeando los vehículos de la calle y a los enemigos. Si los enemigos encierran el objetivo, **DFS** activa la alerta `CAMINO BLOQUEADO, ELIMINA BOLITOS`. Cada **5 paquetes** Amado sube un nivel (sin pasar del nivel máximo, 20).
- **XP y mejoras:** los enemigos derrotados sueltan centavos (1 XP cada uno). Al subir de nivel se abre el menú de nivel con **3 opciones al azar** de un catálogo de 17: 6 armas nuevas (máximo 5 equipadas, nivel máximo 8), 9 pasivos (máximo 5, nivel máximo 5) y 2 mejoras de escopeta. El XP sobrante se conserva y una ganancia puede subir varios niveles; cada nivel deja una elección pendiente.
- **Deshacer (LIFO):** en el menú de nivel, **Deshacer mejora anterior** restaura el último build y lo avisa en pantalla (`Undo LIFO: build anterior restaurado` o `Undo: historial vacío (sin cambios)`). No devuelve XP ni niveles.
- **Taser recursivo:** es un arma que se obtiene en el menú de nivel. Ya equipado, se dispara solo y salta de enemigo en enemigo de forma recursiva (`2 + nivel` objetivos, máximo 8). La animación eléctrica recorre cada salto y un anillo marca al último objetivo.
- **Oleadas:** la cola FIFO programa las primeras oleadas (W01–W05) y después genera oleadas continuas. El tope de enemigos activos empieza en 20 y sube 10 por minuto, hasta 70.
- **Misiones:** el árbol de misiones avanza con bajas, centavos, mejoras y cajas de cigarros reales; completar una misión cura vida (la gaseosa).

En pantalla se ven la barra de XP, el nivel, la vida, la oleada, la línea de controles (abajo), el resumen **ESTADO DEL MUNDO** y los avisos temporales.

## Dónde se ve cada estructura en el juego

| Estructura | Dónde se ve | Código |
|---|---|---|
| **Grafo — BFS** | Línea amarilla hacia el paquete de cigarros. La cuadrícula (celdas de 55 px) se reconstruye cada 0.08 s. | `grafo.gd` (`bfs_ruta_mas_corta`), `mundo.gd` (`_actualizar_ruta_tactica`) |
| **Grafo — DFS** | Alerta `CAMINO BLOQUEADO, ELIMINA BOLITOS` cuando el paquete queda encerrado. | `grafo.gd` (`dfs_explorar`) |
| **Diccionario** | Resumen **ESTADO DEL MUNDO** abajo: cajas recogidas, objetivo activo, celdas bloqueadas, misiones premiadas. | `estado_mundo.gd` (`EstadoMundo`) |
| **Árbol de misiones** | **F3:** misiones en preorden con `✓` completada, `○` disponible y `×` bloqueada; altura, hojas y "Progreso por rama (postorden)". | `scripts/algorithms/mission_tree.gd`, `scripts/ui/tree_demo_panel.gd` |
| **Pila LIFO** | **Deshacer mejora anterior** en el menú de nivel y su aviso `Undo LIFO`. Guarda hasta 64 builds. | `scripts/algorithms/action_history_stack.gd` |
| **Cola FIFO** | Oleadas W01–W05 en orden de tiempo y secuencia, y luego oleadas continuas; aviso "¡Cuidado, ahí viene la Tenchis!". | `scripts/algorithms/spawn_queue.gd`, `generador_enemigos.gd` |
| **Recursión** | Cadena eléctrica del Taser entre enemigos. | `scripts/gameplay/taser_recursivo.gd` (`_encadenar_recursivo`) |
| **Árbol de decisión** | Cada bolito decide acercarse, retroceder, atacar o esperar. **F3** muestra la última decisión del bolito más cercano. | `scripts/algorithms/enemy_decision_tree.gd`, `enemigo(gordo_bolito).gd` |
| **Lista** | Armas y pasivos equipados (`armas_equipadas`, `pasivos_equipados`); el menú de nivel ofrece subirlos de nivel o agregar nuevos. **I** los muestra en la cuadrícula del inventario. | `jugador(amado_neftali).gd`, `scripts/ui/inventario_ui.gd` |
| **QuickSort y búsqueda binaria** | **K:** tabla del ranking ordenada por puntaje y buscador por puntaje (O(log n)) o por nombre. | `visualizador_grafo_ranking.gd` (`quicksort_ranking`, `busqueda_binaria_puntaje`) |

## Jefes y victoria

En partida normal, al minuto **5:00** se detienen las oleadas y aparece **Carlos Mario Vampiro**, con su propia barra de vida y un ataque de cerveza parabólica. El atajo **B** inicia la misma fase para la demostración. Happy Hour tiene su propio final y no activa al jefe.

Al derrotarlo aparece **GANASTE**, se registra el puntaje en el ranking normal y puedes **reiniciar (R)**, volver al **menú principal** o **salir** del juego.

## Pruebas reproducibles

Desde la raíz del repositorio, con `godot` como el ejecutable de Godot 4.7.2 stable (en Windows, `Godot_v4.7.2-stable_win64_console.exe`):

```powershell
# 1. Registrar los class_name en la caché de importación (una vez, o tras cambiar scripts)
godot --headless --editor --path . --quit

# 2. Correr cada runner
godot --headless --path . --script <runner>
```

Ejecuta los runners uno por uno. Todos deben terminar con código 0.

| Carpeta | Runners |
|---|---|
| `tests/algorithms` | `test_runner.gd`, `test_action_history_stack.gd`, `test_spawn_queue.gd`, `test_ranking.gd` |
| `tests/checkpoint2` | `test_runner_checkpoint2.gd`, `test_xp_menu.gd`, `test_wave_schedule.gd` |
| `tests/checkpoint3` | `test_runner_checkpoint3.gd` |
| `tests/trees` | `test_runner_trees.gd` |
| `tests/playable` | `test_playable_loop.gd`, `test_contact_passthrough.gd`, `test_enemy_drift.gd`, `test_stage2.gd`, `test_demo_ranking_taser.gd`, `test_boss_delivery.gd`, `test_projectile_scene_exit.gd` |
| `tests/happy_hour` | `test_happy_hour_racha_taser.gd`, `test_ranking_happy_hour.gd` |
| `tests/audio` | `test_musica.gd` |
| `tests/ui` | `test_menu_pausa.gd`, `test_inventario.gd` |
| `tests/qa` | `test_runner_qa.gd` |

Por ejemplo: `godot --headless --path . --script tests/qa/test_runner_qa.gd`. Resultados previos de Checkpoint 2: [evidencia de ejecución](docs/evidence/checkpoint2_validation_2026-10-11.md).

## Correspondencia académica — Checkpoint 3

- **Grafos genéricos (`res://grafo.gd`) — BFS y DFS:** grafo no dirigido implementado con lista de adyacencia (`adyacencia: Dictionary`), desacoplado de un mapa único para construir una cuadrícula táctica dinámica alrededor de Amado Neftalí:
  - **BFS (`bfs_ruta_mas_corta`):** calcula en $O(V + E)$ la ruta óptima en pasos hacia el paquete de cigarros evitando las colisiones físicas de los tramos del mapa (`tramo_a.tscn`–`tramo_d.tscn`), las obstrucciones generadas en la calle y el radio de evasión de los enemigos.
  - **DFS (`dfs_explorar`):** recorre en $O(V + E)$ los nodos transitables desde la posición del jugador para detectar si los enemigos aislaron el objetivo y activar la alerta en pantalla.
- **Diccionarios en el juego (`res://estado_mundo.gd`):** almacena en tiempo real el estado cambiante del mundo usando claves únicas (`"col_row"` para celdas tácticas, `"Paquete_Cigarros_N"` para objetivos y `"build"` para estadísticas activas de Amado). Implementa consultas seguras con `.get()`, inserción y actualización directa en $O(1)$ promedio, además de funciones propias para filtrar zonas bloqueadas/objetivo y resumir el estado del mapa.
- **Árboles y recorridos (`res://scripts/algorithms/mission_tree.gd`):** árbol general (`MissionNode` con referencias padre/hijos) que estructura las misiones principales y submisiones (combate, recolección de centavos y de cigarros). Implementa recorridos **Preorden** (visualización jerárquica en el panel `F3`), **Postorden** (progreso acumulado de cada rama, desde las hojas hacia la raíz), cálculo recursivo de **altura** y **conteo de hojas**.
- **Integración entre estructuras:** el **Grafo (BFS/DFS)** guía la navegación hacia los cigarros $\rightarrow$ el **Diccionario (`EstadoMundo`)** registra en $O(1)$ el despeje de la zona $\rightarrow$ el **Controlador de Misiones** actualiza el **Árbol de Misiones** y, cada 5 paquetes, dispara la subida de nivel abriendo **`MenuNivel`** $\rightarrow$ al aplicar o deshacer mejoras, la **Pila LIFO (`ActionHistoryStack`)** sincroniza tanto las estadísticas físicas del jugador como `EstadoMundo.jugador["build"]`.
- **Escenario modular y colisiones físicas:** `MapaHorizontal` genera tramos infinitos (`tramo_a.tscn`–`tramo_d.tscn`) con hitboxes invisibles sobre los vehículos del entorno y obstrucciones dinámicas con sprite y colisión física que alimentan en tiempo real al grafo táctico.

### Mapa de zonas de la colonia (grafo)

Grafo no dirigido de `docs/data_examples/graph.fixture.json` (6 zonas, 6 aristas). `tests/checkpoint3/test_runner_checkpoint3.gd` lo carga en `Grafo` y verifica que BFS elige `entrada → tienda → plaza → salva_cola` y que, con `tienda` bloqueada, se desvía por `parqueo → callejon`.

```mermaid
graph LR
    entrada --- parqueo
    entrada --- tienda
    parqueo --- callejon
    tienda --- plaza
    callejon --- plaza
    plaza --- salva_cola
```

En el juego se usa la misma clase `Grafo`, pero con otro mapa: `mundo.gd` (`_actualizar_ruta_tactica`) reconstruye cada 0.08 s una cuadrícula de celdas de 55 px (ids `"col_row"`) conectadas con sus vecinas horizontales y verticales. Las celdas fuera de la calle, sobre un vehículo o a menos de 82 px de un enemigo van a la lista de bloqueadas; DFS revisa si el paquete sigue alcanzable y BFS devuelve la ruta que se dibuja como la línea amarilla (`Line2D`).

### Árbol de misiones

Árbol general construido desde `DEFINICIONES` en `scripts/algorithms/mission_tree.gd`: 11 misiones, raíz `comenzar_turno`, altura 4 y 3 hojas. Cada misión se puede completar solo cuando su padre ya está completado.

```mermaid
graph TD
    comenzar_turno["Comenzar turno"]
    comenzar_turno --> derrotar_1_bolito["Derrotar 1 bolito"]
    derrotar_1_bolito --> derrotar_3_bolitos["Derrotar 3 bolitos"]
    derrotar_3_bolitos --> derrotar_5_bolitos["Derrotar 5 bolitos"]
    comenzar_turno --> recoger_1_centavo["Recoger 1 centavo"]
    recoger_1_centavo --> recoger_3_centavos["Recoger 3 centavos"]
    recoger_3_centavos --> recoger_5_centavos["Recoger 5 centavos"]
    recoger_5_centavos --> elegir_mejora["Elegir una mejora"]
    comenzar_turno --> recoger_1_cigarro["Recoger 1 caja de cigarros"]
    recoger_1_cigarro --> recoger_3_cigarros["Recoger 3 cajas de cigarros"]
    recoger_3_cigarros --> recoger_5_cigarros["Subir nivel (5 cajas de cigarros)"]
```

### Complejidad de las operaciones

| Operación | Código | Complejidad | Justificación |
|---|---|---|---|
| BFS | `Grafo.bfs_ruta_mas_corta` | $O(V + E)$ | Cada zona entra una sola vez a la cola gracias al diccionario `visitados`, y la lista de vecinos de cada zona se recorre una vez. |
| DFS | `Grafo.dfs_explorar` | $O(V + E)$ | Cada zona se marca en `visitados` una vez y solo se apilan vecinos no visitados, así que el total de inserciones en la pila está acotado por las aristas. |
| Preorden / postorden | `MissionTree.preorden`, `postorden` | $O(n)$ | La recursión visita cada `MissionNode` una vez y agrega una fila por nodo; `altura` y `contar_hojas` siguen el mismo patrón. |
| Consulta, inserción y actualización | `EstadoMundo.consultar_zona`, `zonas[id] = ...`, `despejar_zona` | $O(1)$ promedio | `zonas` es un `Dictionary` (tabla hash): `.get()`, `has()` y la asignación por clave no recorren las demás zonas. |
| Filtros y resumen | `obtener_zonas_bloqueadas`, `filtrar_zonas_por_soda`, `resumen_estado` | $O(n)$ | Cada una recorre `zonas.keys()` una sola vez. |
| QuickSort | `quicksort_ranking` | $O(n \log n)$ promedio | Toma como pivote el elemento del medio, reparte la lista en mayores, iguales y menores en una pasada $O(n)$ y ordena recursivamente mayores y menores (de mayor a menor puntaje). Si los pivotes quedan siempre en un extremo, es $O(n^2)$. |
| Búsqueda binaria | `busqueda_binaria_puntaje` | $O(\log n)$ | Sobre la lista ya ordenada de mayor a menor, cada comparación descarta la mitad del rango restante. |

Las cotas de BFS/DFS suponen que revisar si una zona está bloqueada cuesta $O(1)$. En el código actual `zonas_bloqueadas` es un `Array` y `vecino in zonas_bloqueadas` lo recorre, y `cola.pop_front()` también es lineal; con la cuadrícula de `mundo.gd` ($E \approx 2V$) el costo real puede crecer más que $O(V + E)$. Guardar los bloqueos en un `Dictionary` y leer la cola con un índice en lugar de `pop_front()` dejaría la cota exacta.

## Correspondencia académica — Checkpoint 2 (base integrada)

- **Cola FIFO:** `WaveManager` programa W01–W05 por tiempo y secuencia. W02 y W03 empatan en tiempo y mantienen su orden; W03 muestra un aviso además de generar un enemigo. El reloj se detiene con la pausa. Un salto de tiempo genera como máximo cinco enemigos por frame y nunca supera el tope de enemigos activos (20 al empezar, +10 por minuto, máximo 70): lo pendiente queda al frente de la cola. `enqueue` y `dequeue` cuestan $O(1)$ amortizado; crecer el buffer cuesta $O(n)$.
- **Pila LIFO:** antes de cada mejora real se guarda una copia profunda del build (`historial_build.push(obtener_build())`, límite de 64 snapshots). `peek()` consulta y `pop()` restaura el último build en $O(1)$ amortizado más $O(b)$ por copia.
- **Recursión:** `_encadenar_recursivo` aplica daño al objetivo actual y se llama con el vecino no visitado y `restantes - 1` (límite duro `K <= 8`, costo $O(K \cdot E)$ tiempo y $O(K)$ espacio), calculando profundidad real y marcando el objetivo más profundo.
- **Pausa/reinicio:** pausar congela el árbol sin vaciar estructuras; reanudar continúa el mismo orden. Reiniciar recrea la escena y vacía cola, historial y estado del mundo.

## Alcance y responsabilidades asumidas

- **Gameplay, integración Checkpoint 3 y colisiones / Guillermo:** stats reales de bala/recarga/velocidad en `jugador(amado_neftali).gd`, menú visual y escena principal (`mundo.tscn`), implementación de `Grafo` (BFS/DFS) y `EstadoMundo`, integración con `MissionTree` y `MenuNivel` (bonus cada 5 cigarros y sincronización de Undo), hitboxes en `tramo_a.tscn`–`tramo_d.tscn`, obstrucciones aleatorias en `MapaHorizontal` y pruebas de Checkpoint 3.
- **XP/arquitectura / Carlos:** ganancia acumulada de XP, varias elecciones pendientes, nivel máximo y conexión del menú con la pila del build.
- **Algoritmos / Javier:** clases Queue/Stack, Taser recursivo con límite duro de ocho y pruebas integradas; se añadió `snapshot()` a Queue para consultar eventos sin consumirlos.
- **Enemigos, oleadas y documentación base / René Serrano y Roberto:** enemigos, oleadas FIFO, planificación, evidencia de Checkpoint 2 y base de documentación.

## Limitaciones conocidas

- El HUD muestra el último cambio del build en un aviso temporal, no una lista completa del historial.
- No se incluye ejecutable exportado ni plantillas de exportación.
