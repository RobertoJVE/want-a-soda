# Evidencia de ejecución — Checkpoint 2

Código jugable tomado de `main` (`369e189`), sin cambios en escenas ni mecánicas al preparar este paquete. Verificado con Godot 4.7.2 stable, renderer GL Compatibility. La escena principal es `mundo.tscn`.

## Pruebas reproducibles

Desde la carpeta que contiene `project.godot`:

```powershell
godot --headless --editor --path . --quit
godot --headless --path . --script tests/algorithms/test_runner.gd
godot --headless --path . --script tests/checkpoint2/test_runner_checkpoint2.gd
godot --headless --path . --script tests/checkpoint2/test_xp_menu.gd
godot --headless --path . --script tests/checkpoint2/test_wave_schedule.gd
godot --headless --path . --quit-after 360
```

| Verificación | Resultado |
|---|---:|
| Importación del proyecto | Exit 0 |
| Pila y cola aisladas | 25/25 |
| Integración de oleadas, Undo y Taser | 28/28 |
| XP y menú de mejoras | 29/29 |
| Programación FIFO de oleadas | 14/14 |
| Apertura de la escena principal | Exit 0 |

**Total: 96/96 pruebas.** La cola ejecuta W01 → W02 → W03 → W04 → W05 y conserva el orden de los eventos que coinciden en tiempo. Las pruebas cubren cola e historial vacíos, dos mejoras reales y su Undo en orden LIFO, pausa, límite de spawns, Taser con 0, 1, 3 y 8 objetivos, profundidad real y objetivo final.

## Capturas de la partida

| Evidencia | Qué muestra |
|---|---|
| [FIFO, Taser y pausa](checkpoint2_fifo_taser_pause.png) | Oleadas programadas y ejecutadas en orden, cadena del Taser y estado de pausa. |
| [Menú por XP](checkpoint2_xp_upgrade_menu.png) | Subida de nivel, tres mejoras disponibles y botón de Undo. |
| [Mejora de daño](checkpoint2_damage_upgrade.png) | Daño aumentado e historial con una entrada. |
| [Undo del daño](checkpoint2_damage_undo.png) | Daño restaurado e historial vacío. |
| [Profundidad recursiva](checkpoint2_recursion_depth.png) | Profundidad 3 y marca visual en el último objetivo. |

Las capturas enseñan una mejora y su Undo. El orden LIFO de dos mejoras y los casos límite se comprueban con los runners incluidos. El docente aprobó demostrar pila, cola y recursividad en Godot mediante estas mecánicas; el alcance exacto y sus límites están descritos en el [README principal](../../README.md).
