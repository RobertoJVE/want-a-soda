# Árboles en el juego (panel F3)

Guía para mostrar los árboles en la partida normal. Godot 4.7.2 stable. No se creó `arboles.py`: René informó aprobación docente para la equivalencia Godot/GDScript. Este archivo no sustituye las diapositivas.

El juego tiene dos árboles:

- **Árbol de misiones** (árbol general): 11 misiones, raíz `Comenzar turno`, altura 4 y 3 hojas. Avanza con hechos reales de la partida: bajas, centavos, mejoras elegidas y cajas de cigarros.
- **Árbol de decisión del enemigo** (árbol binario): 3 preguntas y 4 hojas. Cada bolito lo evalúa en su `_physics_process` para decidir qué hacer.

## Demostración en Godot

1. Abre `project.godot` en Godot y pulsa **F5**. En el menú principal elige **JUGAR**: verás la calle, a Amado y el HUD de vida, XP y oleada.
2. Pulsa **F3** (sin el menú de nivel ni el Game Over abiertos). Se abre a la derecha `ÁRBOLES · F3 · PAUSA` y el juego **queda en pausa**: los enemigos siguen en su sitio y la línea de abajo dice `PAUSA — F3 cerrar árboles | R reiniciar`. Usa la **rueda del ratón sobre el panel** para desplazarte.
3. Lee el panel de arriba hacia abajo:
   - **Preorden** del árbol de misiones, con sangría por nivel y su estado: `✓` completada, `○` disponible, `×` bloqueada. Encabezado con `11 objetivos | altura 4 | hojas 3`.
   - **Progreso por rama (postorden):** cuántas misiones van completadas en cada rama, calculado desde las hojas hacia la raíz.
   - **Estado:** contadores reales (bajas, monedas, mejoras), el resultado del último evento y la **última decisión del bolito más cercano** (preguntas con SÍ/NO y la acción elegida: acercarse, retroceder, atacar o esperar).
4. Al inicio de la partida, pulsa **Intentar misión bloqueada: derrotar 5**. En `Estado` aparece `derrotar_5_bolitos: BLOCKED`, y ni los contadores ni el árbol cambian: una misión solo se completa cuando su padre ya está completado.
5. Cierra con **F3** o con **Cerrar (F3)**; la partida sigue donde estaba. Juega: derrota bolitos, recoge centavos y cajas de cigarros, y elige una mejora. Vuelve a abrir F3 y verás los `✓` nuevos y las misiones que pasaron de `×` a `○`. Completar una misión entrega una gaseosa que cura vida.
6. Con un bolito cerca, abre F3 otra vez para ver la decisión que tomó en ese momento.

F3 no completa misiones ni cambia contadores asignando datos directamente: todo el progreso viene de las señales reales del juego (`muerte_real`, `moneda_recogida`, `mejora_confirmada` y el registro de cigarros).

**Pendiente manual:** verificar en el equipo de la presentación que el panel se lee bien en esa resolución y que la rueda del ratón llega al final del panel.

## Trazabilidad a la rúbrica

| Requisito | Implementación real | Acción visible / prueba |
|---|---|---|
| Nodo, 11 misiones, un padre | `scripts/algorithms/mission_node.gd::agregar_hijo`; `mission_tree.gd::crear_desde_definiciones` | F3 dibuja el árbol vivo; el runner de árboles prueba 11 nodos, 10 enlaces y rechaza datos inválidos (ID duplicado, dos raíces, padre ausente, ciclo) |
| Preorden recursivo, altura, hojas | `mission_tree.gd::_preorden`, `_altura`, `_contar_hojas` | F3 muestra sangría, altura 4 y 3 hojas |
| Postorden | `mission_tree.gd::_postorden` | F3 muestra "Progreso por rama (postorden)" |
| Disponibles y bloqueo | `mission_tree.gd::misiones_disponibles`, `completar_mision` | Botón "Intentar misión bloqueada" → `BLOCKED`; las señales reales completan y desbloquean |
| Progreso de gameplay | `mission_controller.gd::registrar_hecho`; señales `muerte_real`, `moneda_recogida`, `mejora_confirmada` | Baja, recogida y elección reales; token por partida y sin contar dos veces el mismo hecho |
| 3 preguntas / 4 hojas, decisión recursiva | `enemy_decision_tree.gd::decidir`, `_decidir_recursivo`; `decision_node.gd` | F3 muestra el camino y la hoja del bolito más cercano |
| Efecto de las hojas | `enemigo(gordo_bolito).gd::_physics_process` | El bolito se acerca, retrocede, intenta golpear o espera |
| Inorden / postorden del árbol de decisión | `enemy_decision_tree.gd::recorridos`, `_recorrer` | El runner verifica los siete IDs en cada orden; convención sí = izquierda, no = derecha |

Complejidad para la defensa: construir y validar con índice y recorrido es O(n) esperado; `agregar_hijo` es O(1) amortizado por append **más** la comprobación de ancestros O(h) en esta implementación; preorden, postorden, altura, hojas y disponibles son O(n) en tiempo y O(h) en pila recursiva; registrar un hecho y actualizar todas las misiones es O(n); `completar_mision` por ID es O(1) esperado sin redibujado y O(n) con el panel; decidir es O(h) en tiempo y pila, aquí de 1 a 3 preguntas. Un árbol degenerado tiene h = n − 1 y decidir sería O(n). Preorden es un DFS padre-primero; el inorden solo se define aquí para el árbol binario.

## Pruebas automáticas

Las pruebas de los árboles están en `tests/trees/test_runner_trees.gd`; la lista completa de runners y el comando para correrlos están en el [README](README.md#pruebas-reproducibles). Todos deben terminar con código 0.
