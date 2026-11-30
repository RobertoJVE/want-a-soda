# Want a Soda? Amado y peligroso

Vertical slice jugable en **Godot 4.7.2 stable** que integra estructuras de datos lineales, recursión, grafos (BFS/DFS), diccionarios de estado en tiempo real y árboles jerárquicos dentro de la jugabilidad.

## Integrantes del grupo:

-Rene Serrano.\
-Carlos Valencia.\
-Roberto Villacorta.\
-Guillermo Córdova.\
-Javier Guzmán.

## Abrir y ejecutar

Versión verificada: **Godot 4.7.2 stable**, renderer GL Compatibility.

1. En el Project Manager de Godot, pulsa **Import** y selecciona `project.godot`.
2. En el editor, pulsa **F5**. La escena principal configurada es `mundo.tscn`.

Controles y mecánicas:

- **Flechas / WASD:** mover a Amado Neftalí (disparo automático de escopeta al enemigo más cercano).
- **Ruta táctica y paquetes de cigarros (Checkpoint 3):** una línea guía amarilla calculada con **BFS** traza la ruta más corta hacia el siguiente paquete de cigarros rodeando los vehículos/obstrucciones de la calle y a los *Gordo Bolitos*. Si los enemigos encierran el objetivo, **DFS** activa la alerta `CAMINO BLOQUEADO, ELIMINA BOLITOS`. Recoger **5 paquetes** otorga una subida de nivel automática.
- **XP y mejoras:** derrota enemigos, recoge los centavos (1 XP cada uno) y, al subir de nivel, elige una de las tres mejoras del menú (`MenuNivel`). Las ofertas cambian daño, recarga o velocidad reales.
- **Deshacer (LIFO):** en el menú de nivel, **Deshacer mejora anterior** restaura el último cambio de build y sincroniza `EstadoMundo`; no devuelve XP ni niveles.
- **`F3`:** abrir/cerrar el panel de inspección del **Árbol de Misiones** (recorridos Preorden/Postorden, altura y conteo de hojas).
- **`1`, `2` y `Z`:** atajos de demostración para daño, recarga y Undo.
- **`T`:** disparar el Taser inmediatamente; también se activa cada `2.5 s`.
- **`P`:** pausar/reanudar. La cola, Taser, enemigos y disparos quedan pausados. Con el menú de nivel abierto, `P` no lo cierra: hay que completar las elecciones pendientes.
- **`R`:** reiniciar la escena. Cola, historial y estado del mundo nacen limpios y reproducibles.

El panel superior muestra el orden programado/ejecutado de la cola, objetivos del Taser, build actual (incluida velocidad), tamaño del historial y estado de pausa. El XP sobrante se conserva, una ganancia puede subir varios niveles y el máximo es 20.

## Pruebas reproducibles

Desde la raíz del repositorio en PowerShell:

```powershell
godot --headless --editor --path . --quit
godot --headless --path . --script tests/algorithms/test_runner.gd
godot --headless --path . --script tests/checkpoint2/test_runner_checkpoint2.gd
godot --headless --path . --script tests/checkpoint2/test_xp_menu.gd
godot --headless --path . --script tests/checkpoint2/test_wave_schedule.gd
godot --headless --path . --script tests/checkpoint3/test_runner_checkpoint3.gd
godot --headless --path . --quit-after 360
```

La primera orden registra los `class_name` en la caché de importación local. Los runners de Checkpoint 2 cubren **25**, **28**, **29** y **14** assertions (96 en total), y `test_runner_checkpoint3.gd` verifica de forma automatizada el **Grafo (BFS/DFS)**, el **Diccionario (`EstadoMundo`)**, el **Árbol de Misiones (Preorden/Postorden)** y la **integración con la Pila LIFO**. Resultados previos de Checkpoint 2: [evidencia de ejecución](docs/evidence/checkpoint2_validation_2026-10-11.md).

## Correspondencia académica — Checkpoint 3

- **Grafos genéricos (`res://grafo.gd`) — BFS y DFS:** grafo no dirigido implementado con lista de adyacencia (`adyacencia: Dictionary`), desacoplado de un mapa único para construir una cuadrícula táctica dinámica alrededor de Amado Neftalí:
  - **BFS (`bfs_ruta_mas_corta`):** calcula en $O(V + E)$ la ruta óptima en pasos hacia el paquete de cigarros evitando las colisiones físicas de los tramos del mapa (`tramo_a.tscn`–`tramo_d.tscn`), las obstrucciones generadas en la calle y el radio de evasión de los enemigos.
  - **DFS (`dfs_explorar`):** recorre en $O(V + E)$ los nodos transitables desde la posición del jugador para detectar si los enemigos aislaron el objetivo y activar la alerta táctil en pantalla.
- **Diccionarios en el juego (`res://estado_mundo.gd`):** almacena en tiempo real el estado cambiante del mundo usando claves únicas (`"col_row"` para celdas tácticas, `"Paquete_Cigarros"` para objetivos y `"build"` para estadísticas activas de Amado). Implementa consultas seguras con `.get()`, inserción y actualización directa en $O(1)$ promedio, además de funciones propias para filtrar zonas bloqueadas/objetivo y resumir el estado del mapa.
- **Árboles y recorridos (`res://scripts/algorithms/mission_tree.gd`):** árbol general (`MissionNode` con referencias padre/hijos) que estructura las misiones principales y submisiones (combate, supervivencia y recolección de cigarros). Implementa recorridos **Preorden** (visualización jerárquica en el HUD con `F3`), **Postorden** (evaluación acumulada desde las hojas hacia la raíz), cálculo recursivo de **altura** y **conteo de hojas**.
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

Las cotas de BFS/DFS suponen que revisar si una zona está bloqueada cuesta $O(1)$. En el código actual `zonas_bloqueadas` es un `Array` y `vecino in zonas_bloqueadas` lo recorre, y `cola.pop_front()` también es lineal; con la cuadrícula de `mundo.gd` ($E \approx 2V$) el costo real puede crecer más que $O(V + E)$. Guardar los bloqueos en un `Dictionary` y leer la cola con un índice en lugar de `pop_front()` dejaría la cota exacta.

## Correspondencia académica — Checkpoint 2 (base integrada)

- **Cola FIFO:** `WaveManager` programa W01–W05 por tiempo y secuencia. W02 y W03 empatan en tiempo y mantienen su orden; W03 muestra un aviso además de generar un enemigo. El reloj se detiene con la pausa. Un salto de tiempo genera como máximo cinco enemigos por frame y nunca supera 50 enemigos activos: lo pendiente queda al frente de la cola. `enqueue` y `dequeue` cuestan $O(1)$ amortizado; crecer el buffer cuesta $O(n)$.
- **Pila LIFO:** antes de cada mejora real se guarda una copia profunda del daño, la recarga y la velocidad (`historial_build.push(obtener_build())`, límite de 64 snapshots). `peek()` consulta y `pop()` restaura el último build en $O(1)$ amortizado más $O(b)$ por copia.
- **Recursión:** `_encadenar_recursivo` aplica daño al objetivo actual y se llama con el vecino no visitado y `restantes - 1` (límite duro `K <= 8`, costo $O(K \cdot E)$ tiempo y $O(K)$ espacio), calculando profundidad real y marcando el objetivo más profundo.
- **Pausa/reinicio:** pausar congela el árbol sin vaciar estructuras; reanudar continúa el mismo orden. Reiniciar recrea la escena y vacía cola, historial y estado del mundo.

## Alcance y responsabilidades asumidas

- **Gameplay, integración Checkpoint 3 y colisiones / Guillermo:** stats reales de bala/recarga/velocidad en `jugador(amado_neftali).gd`, menú visual y escena principal (`mundo.tscn`), implementación de `Grafo` (BFS/DFS) y `EstadoMundo`, integración con `MissionTree` y `MenuNivel` (bonus cada 5 cigarros y sincronización de Undo), hitboxes en `tramo_a.tscn`–`tramo_d.tscn`, obstrucciones aleatorias en `MapaHorizontal` y pruebas de Checkpoint 3.
- **XP/arquitectura / Carlos:** ganancia acumulada de XP, varias elecciones pendientes, nivel máximo y conexión del menú con la pila del build.
- **Algoritmos / Javier:** clases Queue/Stack, Taser recursivo con límite duro de ocho y pruebas integradas; se añadió `snapshot()` a Queue para consultar eventos sin consumirlos.
- **Enemigos, oleadas y documentación base / René Serrano y Roberto:** enemigos, oleadas FIFO, planificación, evidencia de Checkpoint 2 y base de documentación.

## Limitaciones conocidas

- La derrota todavía solo se informa por consola; no hay pantalla de Game Over.
- Los atajos `1`/`2`/`Z` siguen siendo una vía de demostración que no requiere XP.
- El HUD muestra el tamaño del historial y el último cambio, no una lista completa de acciones.
- No se incluye ejecutable exportado ni plantillas de exportación.
