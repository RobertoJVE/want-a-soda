# Árboles en el prototipo jugable (trabajo local, 2026-11-10)

Base: `feature/playable-loop` en `12e6a06` antes de estos cambios locales. Godot 4.7.2 stable, Windows. No se creó `arboles.py`: René informó aprobación docente para la equivalencia Godot/GDScript. Este archivo no sustituye las diapositivas ni confirma el formato de Canvas.

## Demostración breve en Godot

1. Abre `project.godot` en Godot, pulsa **F5** para ejecutar `mundo.tscn`. Verás la calle, a Neftalí y el HUD de vida/XP/oleada.
2. Pulsa **F3** (el juego debe estar sin menú de mejora/derrota). Se abre a la derecha `ÁRBOLES · F3 · MODO DEMO`: ocho objetivos en preorden, con sangría, `✓` completado, `○` disponible, `×` bloqueado, altura 4 y dos hojas. Usa la **rueda del ratón sobre el panel** para llegar a los cuatro botones de decisión; **Cerrar demo** queda fijo abajo. El modo demo detiene spawns y armas automáticas mientras está abierto; al cerrarlo los reanuda.
3. Pulsa **Intentar misión bloqueada: derrotar 5**. En `Estado` aparece `BLOCKED`; ni contadores ni nodos cambian. Pulsa **Demo: derrotar bolito real**: usa la escena real del enemigo y su `recibir_dano`; ahora bajas=1, se completa `Derrotar 1` y se habilita `Derrotar 3`. La moneda creada aún no cuenta.
4. Un instante después, pulsa **Demo: recoger moneda real**. Llama al mismo callback de pickup que la colisión y otorga 1 XP; centavos=1, se completa `Recoger 1` y se habilita `Recoger 3`. Repetir baja/recogida hasta cinco permite llegar a `Elegir una mejora`; al quinto XP se abre el menú y se cierra automáticamente F3. Elegir una mejora real completa el octavo nodo. Undo cambia el build, no borra el logro.
5. Abre F3 de nuevo. Los cuatro botones **Decisión** preparan un Bolito real con datos controlados; su `_physics_process` evalúa el mismo árbol que utiliza el juego. Pulsa **lejos**, **15 HP**, **listo** y **cooldown**. El panel conserva los caminos observados para `acercarse`, `retroceder`, `atacar`, `esperar`; `atacar` indica si el contacto de 2 HP fue aceptado o bloqueado por la protección de 0.4 s del jugador. Un golpe pone cooldown individual de 1 s. El retroceso dura 0.35 s. Cierra con F3 o botón.
6. Fuera del modo demo, comprueba oleadas continuas, movimiento con flechas, Taser/escopeta automáticos, contacto, menú de XP, P para pausa y R para reinicio. La UI de F3 no completa misiones asignando flags directamente. La limpieza de enemigos al entrar/salir de demo no emite bajas ni monedas.

**Pendiente manual:** verificar visualmente en el editor que el panel es legible con la resolución de presentación, que las cuatro acciones y el desplazamiento se ven, que menú/derrota reciben clics, tres reinicios, pausa durante cooldown/retroceso, y una copia offline en otro equipo. No se han tomado capturas ni cronometrado la exposición. El modo demo es asistencia rotulada; no presentarlo como progresión natural.

## Trazabilidad a la rúbrica

| Requisito | Implementación real | Acción visible/prueba |
|---|---|---|
| Nodo, 8 misiones, un padre | `scripts/algorithms/mission_node.gd::agregar_hijo`; `mission_tree.gd::crear_desde_definiciones` | F3 dibuja el árbol vivo; runner prueba 8 nodos/7 enlaces y rechazos de datos inválidos |
| Preorden recursivo, altura, hojas | `mission_tree.gd::_preorden`, `_altura`, `_contar_hojas` | F3 muestra sangría, 4 aristas y 2 hojas |
| Disponibles y bloqueo | `mission_tree.gd::misiones_disponibles`, `completar_mision` | Botón bloqueado; señales reales completan y desbloquean |
| Progreso de gameplay | `mission_controller.gd::registrar_hecho`; señales `muerte_real`, `moneda_recogida`, `mejora_confirmada` | Baja, pickup y elección; token por run y deduplicación |
| 3 preguntas/4 hojas, decisión recursiva | `enemy_decision_tree.gd::decidir`, `_decidir_recursivo`; `decision_node.gd` | Cuatro botones preparan y muestran camino/hoja; el Bolito ejecuta la acción |
| Efecto de las hojas | `enemigo(gordo_bolito).gd::_physics_process` | Acercarse, retroceder, intento de golpe, esperar |
| Inorden/postorden | `enemy_decision_tree.gd::recorridos`, `_recorrer` | Runner verifica siete IDs en cada orden; convención sí=izquierda, no=derecha |

Complejidad para defensa: construir/validar con índice y recorrido O(n) esperado; `agregar_hijo` es O(1) amortizado por append **más** comprobación de ancestros O(h) en esta implementación; preorden, altura, hojas y disponibles O(n) tiempo/O(h) pila recursiva; registrar un hecho y actualizar todas las misiones O(n); `completar_mision` por ID O(1) esperado sin redibujado y O(n) con el panel; decidir O(h) tiempo/O(h) pila, aquí 1–3 preguntas. Un árbol degenerado tiene h=n−1 y decidir sería O(n). Preorden es DFS padre-primero; el inorden solo se define aquí para el árbol binario.

## Resultados automáticos de esta ejecución

Comandos desde la raíz del proyecto: `godot --headless --editor --path . --quit`, luego `godot --headless --path . --script <runner>`.

| Runner | Resultado observado |
|---|---:|
| `tests/trees/test_runner_trees.gd` | 40/40 verificaciones, exit 0 |
| `tests/algorithms/test_runner.gd` | 25/25, exit 0 |
| `tests/checkpoint2/test_runner_checkpoint2.gd` | 28/28, exit 0 |
| `tests/checkpoint2/test_xp_menu.gd` | 29/29, exit 0 |
| `tests/checkpoint2/test_wave_schedule.gd` | 14/14, exit 0 |
| `tests/playable/test_playable_loop.gd` | 31/31, exit 0 |
| `tests/playable/test_contact_passthrough.gd` | 10/10, exit 0 |
| `tests/playable/test_enemy_drift.gd` | 1/1, exit 0 |
| `godot --headless --path . --quit-after 120` | Escena inicia, exit 0 |

Estos son **178 checks automatizados**, no equivalen a los 32 criterios completos de la matriz del paquete: T17–T18, T25, T27, la legibilidad visual de T29, T31 y partes de T32 requieren más pruebas manuales o de integración. El proceso headless también emitió avisos de certificado raíz, escritura de log/configuración del entorno restringido y objetos vivos al salir; no causaron exit distinto de cero. No se ha exportado ni probado offline en otra computadora.
