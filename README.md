# Want a Soda? Amado y peligroso

Vertical slice jugable en Godot 4.7 para demostrar estructuras de datos y recursión en el Checkpoint 2.

## Abrir y ejecutar

Versión verificada: **Godot 4.7.2 stable**, renderer GL Compatibility.

1. En el Project Manager de Godot, pulsa **Import** y selecciona `project.godot`.
2. En el editor, pulsa **F5**. La escena principal configurada es `mundo.tscn`.

Controles:

- Flechas: mover a Amado.
- Derrota enemigos, recoge los centavos (1 XP cada uno) y, al subir de nivel, elige una de las tres mejoras del menú. Las ofertas cambian daño, recarga o velocidad reales.
- En el menú de nivel, **Deshacer mejora anterior** restaura el último cambio de build (LIFO); no devuelve XP ni niveles.
- `1`, `2` y `Z`: atajos de demostración para daño, recarga y Undo. Estos atajos todavía permiten probar mejoras sin gastar XP.
- `T`: disparar el Taser inmediatamente; también se activa cada `2.5 s`.
- `P`: pausar/reanudar. La cola, Taser, enemigos y disparos quedan pausados.
- Con el menú de nivel abierto, `P` no lo cierra: hay que completar las elecciones pendientes. `R` puede reiniciar la partida.
- `R`: reiniciar la escena. Cola e historial nacen limpios y reproducibles.

El panel superior muestra el orden programado/ejecutado de la cola, objetivos del Taser, build actual (incluida velocidad), tamaño del historial y estado de pausa. El XP sobrante se conserva, una ganancia puede subir varios niveles y el máximo es 20.

## Pruebas reproducibles

Desde la raíz del repositorio en PowerShell:

```powershell
godot --headless --editor --path . --quit
godot --headless --path . --script tests/algorithms/test_runner.gd
godot --headless --path . --script tests/checkpoint2/test_runner_checkpoint2.gd
godot --headless --path . --script tests/checkpoint2/test_xp_menu.gd
godot --headless --path . --script tests/checkpoint2/test_wave_schedule.gd
godot --headless --path . --quit-after 360
```

La primera orden registra los `class_name` en la caché de importación local. El runner original cubre 25 assertions de `SpawnQueue` y `ActionHistoryStack`. El runner de Checkpoint 2 cubre 17 assertions de eventos reales, mejoras/Undo y Taser con 0, 1 y 3 objetivos. El runner de XP/menú cubre 29 assertions: drop y pickup únicos, XP acumulado y sobrante, varias elecciones, pausa, mejoras reales, botón Undo, límite de recarga y nivel máximo.

## Correspondencia académica

- **Cola FIFO:** `WaveManager` programa W01–W05 por tiempo y secuencia. W02 y W03 empatan en tiempo y mantienen su orden; W03 muestra un aviso además de generar un enemigo. El reloj se detiene con la pausa. Un salto de tiempo genera como máximo cinco enemigos por frame y nunca supera 50 enemigos activos: lo pendiente queda al frente de la cola. El HUD muestra el siguiente evento y el último efecto. `enqueue` y `dequeue` cuestan O(1) amortizado; crecer el buffer cuesta O(n).
- **Pila LIFO:** antes de cada mejora real se guarda una copia profunda del daño, la recarga y la velocidad. `peek` consulta y `pop` restaura el último build. Push/pop son O(1) amortizado, más O(b) por copiar el build.
- **Recursión:** `_encadenar_recursivo` aplica daño al objetivo actual y se llama con el vecino no visitado y `restantes - 1`. Los casos base son: límite alcanzado, objetivo nulo/liberado o ya visitado. Para E enemigos y K impactos (inicia en 3; límite duro `K <= 8`), la búsqueda actual cuesta O(K·E) tiempo y O(K) espacio de pila/visitados.
- **Pausa/reinicio:** pausar congela el árbol sin vaciar estructuras; reanudar continúa el mismo orden. Reiniciar recrea la escena y, por decisión explícita, vacía cola e historial.

## Alcance y responsabilidades asumidas

René Serrano mantiene enemigos, oleadas e integración de gameplay. Para desbloquear la entrega con el equipo ausente se hicieron cambios pequeños adicionales en áreas compartidas:

- Gameplay/Guillermo: stats reales de bala/recarga/velocidad en `jugador(amado_neftali).gd`, menú visual basado en su rama `Guille`, panel en `hud.tscn`, escena principal e integración en `mundo.tscn`.
- XP/arquitectura/Carlos: ganancia acumulada de XP, varias elecciones pendientes, nivel máximo y conexión del menú con la pila del build.
- Algoritmos/Javier: consumo de las clases existentes Queue/Stack y nuevo Taser recursivo, sin cambiar las implementaciones originales.
- QA/documentación/Roberto: este README y el runner integrado. No se modificaron los paquetes ya entregados bajo `docs/checkpoints/`.

## Limitaciones conocidas

- La derrota todavía solo se informa por consola; no hay pantalla de Game Over.
- Los atajos `1`/`2`/`Z` siguen siendo una vía de demostración que no requiere XP. Falta decidir si se eliminan o se restringen a un modo de pruebas.
- El botón Undo del menú está disponible al subir de nivel; fuera de ese momento se usa el atajo `Z`.
- Se reutiliza un solo tipo de enemigo y el arte existente.
- No se incluye ejecutable exportado ni plantillas de exportación.

La primera entrega del Checkpoint 2 se incorporó a `main` mediante PR #15; este paquete integra el menú de nivel y XP encima de esa base.
