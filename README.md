# Want a Soda? Amado y peligroso

Juego completo en **Godot 4.7.2 stable** donde las estructuras de datos del curso hacen trabajo real dentro de la partida: listas, pilas, colas, recursión, ordenamiento y búsqueda, grafos (BFS/DFS), árboles y diccionarios.

**Versión entregada:** tag [`checkpoint-final`](https://github.com/RobertoJVE/want-a-soda/releases/tag/checkpoint-final).

## Integrantes y roles

| Integrante | Rol | Partes principales |
|---|---|---|
| Guillermo Córdova | Gameplay y contenido | Jugador y armas, menú principal, Tenchis, jefe Carlos Mario Vampiro, pantalla de victoria, marero; `Grafo` y `EstadoMundo` del Checkpoint 3 |
| René Serrano | Enemigos, oleadas e integración | Cola FIFO de oleadas, árbol de decisión del bolito, integración final (Game Over y ranking estabilizados) |
| Javier Guzmán | Algoritmos | Cola y pila base, Taser recursivo, ranking con QuickSort y búsqueda binaria |
| Carlos Valencia | Arquitectura y datos | XP y nivel máximo, pila del build (deshacer), estado de misiones, Happy Hour, música, menú de pausa, inventario |
| Roberto Villacorta | QA y pruebas | Panel F3 (preorden y postorden), runner de QA, arreglos de bugs, atajo B, documentación |

## Cómo ejecutar

El proyecto está hecho en **Godot (GDScript) en lugar de Python**, con la aprobación del docente. El equivalente a `python main.py` es abrir el proyecto en Godot y ejecutarlo.

1. Clonar el repositorio y entrar a la versión entregada:
   ```powershell
   git clone https://github.com/RobertoJVE/want-a-soda.git
   cd want-a-soda
   git checkout checkpoint-final
   ```
2. Descargar [Godot 4.7.2 stable](https://godotengine.org/download/archive/) (versión estándar, no .NET).
3. Ejecutar de una de estas dos formas:
   - **Sin abrir el editor:** `godot --path .` (en Windows, `Godot_v4.7.2-stable_win64.exe --path .`).
   - **Desde el editor:** en el Project Manager, **Import** → `project.godot`, y luego **F5**.

La escena principal es `menu_principal.tscn`:

- **JUGAR:** partida normal en `mundo.tscn`.
- **HAPPY HOUR:** partida de 60 segundos en `happy_hour.tscn`.
- **SALIR:** cierra el juego.

El juego arranca en pantalla completa; **F11** cambia a ventana.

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
| **B** | Atajo de demostración: activa la fase del jefe en partida normal, durante el juego y sin menús abiertos. Se usa una vez por partida. |
| **N** | Silenciar / activar la música (solo la música; el volumen general no cambia). |
| **F11** | Pantalla completa / ventana. El juego arranca en pantalla completa y recuerda la elección. |

**Game Over:** al llegar la vida a 0 aparece la pantalla de Game Over con **Reintentar (R)** y **SALIR**, que vuelve al menú principal.

**Happy Hour:** partida de 60 segundos más intensa. Amado empieza con el Taser equipado, las mejoras se eligen solas al subir de nivel y el puntaje suma bajas, monedas y cajas con multiplicador de racha. En la **pantalla final** se escribe el nombre para su ranking propio (**Enter** guarda, **Esc** no guarda); después **R** juega otra vez y **M** o **Esc** vuelven al menú principal. Durante la partida, Esc abre el menú de pausa; en la pantalla final P y F3 no hacen nada.

**Música:** el menú principal tiene su canción en loop; la partida normal y Happy Hour comparten otra canción que empieza en un punto al azar (Happy Hour la toca a ×1.25).

## Recorrido de una partida

1. **Moverse:** con las flechas, Amado avanza por la calle; el mapa se genera por tramos mientras camina.
2. **Recoger objetos:** la línea amarilla lleva al paquete de cigarros más cercano; los enemigos derrotados sueltan centavos (XP).
3. **Combatir:** las armas disparan solas; las oleadas llegan en orden desde la cola.
4. **Usar mejoras y deshacer:** al subir de nivel se elige un arma o un pasivo (se ven con **I**); **Deshacer mejora anterior** vuelve al build anterior.
5. **Completar misiones:** bajas, centavos, mejoras y cajas avanzan el árbol de misiones; **F3** lo muestra en vivo y cada misión completada cura vida.
6. **Llegar a un final:** al minuto 5 (o con **B**) aparece el jefe; al derrotarlo sale **GANASTE** y el puntaje entra al ranking (**K**). Si Amado muere, sale el Game Over.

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
| **Recursión** | Cadena eléctrica del Taser entre enemigos. El mapa también se genera con recursión: tres tramos alrededor de Amado. | `scripts/gameplay/taser_recursivo.gd` (`_encadenar_recursivo`), `scripts/gameplay/mapa_horizontal.gd` (`_crear_tramos_recursivo`) |
| **Árbol de decisión** | Cada bolito decide acercarse, retroceder, atacar o esperar. **F3** muestra la última decisión del bolito más cercano. | `scripts/algorithms/enemy_decision_tree.gd`, `enemigo(gordo_bolito).gd` |
| **Lista** | Armas y pasivos equipados (`armas_equipadas`, `pasivos_equipados`); el menú de nivel ofrece subirlos de nivel o agregar nuevos. **I** los muestra en la cuadrícula del inventario. | `jugador(amado_neftali).gd`, `scripts/ui/inventario_ui.gd` |
| **QuickSort y búsqueda binaria** | **K:** tabla del ranking ordenada por puntaje y buscador por puntaje (O(log n)) o por nombre. Happy Hour usa las mismas funciones para su ranking. | `visualizador_grafo_ranking.gd` (`quicksort_ranking`, `busqueda_binaria_puntaje`) |

## Cómo trabajan juntas

Una acción en el juego pasa por varias estructuras seguidas:

1. **Cola:** saca la siguiente oleada y aparece un bolito.
2. **Grafo:** las celdas a menos de 82 px del bolito quedan bloqueadas; BFS recalcula la ruta y DFS revisa si el paquete sigue alcanzable.
3. **Diccionario:** al recoger el paquete, `EstadoMundo` lo registra en O(1) y lo borra como objetivo activo.
4. **Árbol de misiones:** el hecho avanza las misiones de cigarros; cada 5 cajas Amado sube de nivel.
5. **Lista y pila:** la mejora elegida entra a `armas_equipadas` o `pasivos_equipados`, y antes se guarda el build en la pila para poder deshacerlo.
6. **Final:** la fase del jefe vacía la cola de oleadas; al terminar la partida, el puntaje entra al ranking, donde QuickSort lo ordena y la búsqueda binaria lo encuentra.

## Casos límite

Los menús de mejora, pausa e inventario se usan con botones y teclas, así que no aceptan texto libre. Las dos entradas de texto del juego (el buscador del ranking y el nombre de Happy Hour) validan cada caso. En todos los casos el juego avisa y sigue.

| Qué se intenta | Qué hace el juego |
|---|---|
| Buscar en el ranking (**K**) sin escribir nada | `⚠️ Caso límite: ingresa un puntaje numérico o nombre para buscar.` |
| Buscar el puntaje 0 o un número negativo | `⚠️ Caso límite: puntaje N inválido o fuera de rango (> 0).` |
| Buscar un puntaje o un nombre que no existe | `... no existe en el ranking.` |
| Nombre de Happy Hour vacío, de más de 12 caracteres, con símbolos o sin letras | `Escribe un nombre.`, `Máximo 12 caracteres.`, `Solo letras, números, espacios, - y _.` o `El nombre necesita al menos una letra.` |
| Puntaje de Happy Hour que no entra al top 50, o error al guardar | Lo dice en pantalla y no marca la partida como guardada. |
| Completar una misión que no existe, ya completada o bloqueada | `UNKNOWN_ID`, `ALREADY_COMPLETED` o `BLOCKED`; el árbol no cambia. En F3: **Intentar misión bloqueada**. |
| El mismo evento dos veces (una baja, una moneda) | `DUPLICATE_EVENT`: no se cuenta dos veces. |
| El paquete queda encerrado por bolitos | BFS no encuentra ruta y aparece `CAMINO BLOQUEADO, ELIMINA BOLITOS`; al eliminarlos, la ruta vuelve. |
| Deshacer sin mejoras guardadas | `Undo: historial vacío (sin cambios)`. |
| Elegir una opción inexistente o hacer doble clic al reabrirse el menú de nivel | No se aplica nada; con doble clic solo cuenta una elección. |
| P con el menú de nivel abierto, o F3, Esc e I sobre el Game Over o la victoria | No hacen nada: la elección o la pantalla final quedan como están. |
| Pasar del nivel 20 con paquetes de cigarros | El paquete se recoge, pero el nivel se queda en 20. |
| B otra vez, en Happy Hour, en pausa o sin jefes | No hace nada; sin jefes muestra `Jefes todavía no disponibles`. |
| R al morir, presionada varias veces | Reinicia una sola vez. |

## Complejidad de las operaciones

| Estructura | Operación | Código | Complejidad | Justificación |
|---|---|---|---|---|
| Grafo | BFS | `Grafo.bfs_ruta_mas_corta` | $O(V + E)$ | Cada zona entra una sola vez a la cola gracias al diccionario `visitados`, y la lista de vecinos de cada zona se recorre una vez. |
| Grafo | DFS | `Grafo.dfs_explorar` | $O(V + E)$ | Cada zona se marca en `visitados` una vez y solo se apilan vecinos no visitados. |
| Árbol de misiones | Preorden, postorden, altura, hojas | `MissionTree` | $O(n)$ tiempo, $O(h)$ pila | La recursión visita cada `MissionNode` una vez y baja como mucho la altura del árbol. |
| Árbol de misiones | Completar por ID | `MissionTree.completar_mision` | $O(1)$ esperado | Las misiones se buscan en un diccionario por ID. |
| Árbol de decisión | Decidir | `EnemyDecisionTree.decidir` | $O(h)$, de 1 a 3 preguntas | Baja por un solo camino de la raíz a una hoja. |
| Diccionario | Consulta, inserción, actualización | `EstadoMundo.consultar_zona`, `zonas[id] = ...`, `despejar_zona` | $O(1)$ promedio | `zonas` es un `Dictionary` (tabla hash): `.get()`, `has()` y la asignación por clave no recorren las demás zonas. |
| Diccionario | Filtros y resumen | `obtener_zonas_bloqueadas`, `filtrar_zonas_por_soda`, `resumen_estado` | $O(n)$ | Cada una recorre `zonas.keys()` una sola vez. |
| Pila | Push / pop | `ActionHistoryStack` | $O(1)$ amortizado + $O(b)$ | Se copia el build (tamaño $b$) al guardarlo y al restaurarlo; hasta 64 guardados. |
| Cola | Enqueue / dequeue | `SpawnQueue` | $O(1)$ amortizado | No mueve los demás elementos; solo crecer el buffer cuesta $O(n)$. |
| Recursión | Cadena del Taser | `_encadenar_recursivo` | $O(K \cdot E)$ tiempo, $O(K)$ espacio | Un salto por enemigo ($K \le 8$), buscando cada vez al vecino más cercano no visitado. |
| Recursión | Tramos del mapa | `_crear_tramos_recursivo` | $O(k)$, $k = 3$ | Una llamada por tramo alrededor de Amado. |
| Lista | Buscar / agregar | `armas_equipadas.has`, `append` | $O(n)$ / $O(1)$ amortizado | Con $n \le 5$, buscar es casi inmediato. |
| Ordenamiento | QuickSort | `quicksort_ranking` | $O(n \log n)$ promedio, $O(n^2)$ peor | Pivote del medio; reparte en mayores, iguales y menores en una pasada $O(n)$ y ordena recursivamente (de mayor a menor puntaje). Si los pivotes quedan siempre en un extremo, es $O(n^2)$. |
| Búsqueda | Búsqueda binaria | `busqueda_binaria_puntaje` | $O(\log n)$ | Sobre la lista ya ordenada, cada comparación descarta la mitad del rango. La búsqueda por nombre es lineal, $O(n)$. |

Las cotas de BFS/DFS suponen que revisar si una zona está bloqueada cuesta $O(1)$. En el código actual `zonas_bloqueadas` es un `Array` y `vecino in zonas_bloqueadas` lo recorre, y `cola.pop_front()` también es lineal; con la cuadrícula de `mundo.gd` ($E \approx 2V$) el costo real puede crecer más que $O(V + E)$. Guardar los bloqueos en un `Dictionary` y leer la cola con un índice en lugar de `pop_front()` dejaría la cota exacta.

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

Ejecuta los runners uno por uno. Todos deben terminar con código 0. Las pruebas usan una carpeta de datos temporal, así que no modifican el ranking guardado del jugador.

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

## Correspondencia académica — Checkpoint 2 (base integrada)

- **Cola FIFO:** `WaveManager` programa W01–W05 por tiempo y secuencia. W02 y W03 empatan en tiempo y mantienen su orden; W03 muestra un aviso además de generar un enemigo. El reloj se detiene con la pausa. Un salto de tiempo genera como máximo cinco enemigos por frame y nunca supera el tope de enemigos activos (20 al empezar, +10 por minuto, máximo 70): lo pendiente queda al frente de la cola. `enqueue` y `dequeue` cuestan $O(1)$ amortizado; crecer el buffer cuesta $O(n)$.
- **Pila LIFO:** antes de cada mejora real se guarda una copia profunda del build (`historial_build.push(obtener_build())`, límite de 64 snapshots). `peek()` consulta y `pop()` restaura el último build en $O(1)$ amortizado más $O(b)$ por copia.
- **Recursión:** `_encadenar_recursivo` aplica daño al objetivo actual y se llama con el vecino no visitado y `restantes - 1` (límite duro `K <= 8`, costo $O(K \cdot E)$ tiempo y $O(K)$ espacio), calculando profundidad real y marcando el objetivo más profundo.
- **Pausa/reinicio:** pausar congela el árbol sin vaciar estructuras; reanudar continúa el mismo orden. Reiniciar recrea la escena y vacía cola, historial y estado del mundo.

## Limitaciones conocidas

- El HUD muestra el último cambio del build en un aviso temporal, no una lista completa del historial.
- Deshacer restaura el build anterior, pero no devuelve la elección de mejora que se gastó.
- No se incluye ejecutable exportado ni plantillas de exportación.
