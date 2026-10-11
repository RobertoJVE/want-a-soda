# Want a Soda? Amado y peligroso

Vertical slice jugable en Godot 4.7 para demostrar estructuras de datos y recursión en el Checkpoint 2.

## Abrir y ejecutar

Versión verificada: **Godot 4.7.2 stable**, renderer GL Compatibility.

1. En el Project Manager de Godot, pulsa **Import** y selecciona `project.godot`.
2. En el editor, pulsa **F5**. La escena principal configurada es `mundo.tscn`.

Controles:

- Flechas: mover a Amado.
- `1`: aplicar daño `+5` a las balas.
- `2`: reducir la recarga `0.25 s`.
- `Z`: deshacer la mejora más reciente (LIFO).
- `T`: disparar el Taser inmediatamente; también se activa cada `2.5 s`.
- `P`: pausar/reanudar. La cola, Taser, enemigos y disparos quedan pausados.
- `R`: reiniciar la escena. Cola e historial nacen limpios y reproducibles.

El panel superior muestra el orden programado/ejecutado de la cola, objetivos del Taser, build actual y tamaño del historial.

## Pruebas reproducibles

Desde la raíz del repositorio en PowerShell:

```powershell
godot --headless --editor --path . --quit
godot --headless --path . --script tests/algorithms/test_runner.gd
godot --headless --path . --script tests/checkpoint2/test_runner_checkpoint2.gd
godot --headless --path . --quit-after 360
```

La primera orden registra los `class_name` en la caché de importación local. El runner original cubre 25 assertions de `SpawnQueue` y `ActionHistoryStack`. El runner de Checkpoint 2 cubre 17 assertions de eventos reales, mejoras/Undo y Taser con 0, 1 y 3 objetivos.

## Correspondencia académica

- **Cola FIFO:** `WaveManager` encola W01–W05 y `dequeue()` despacha y genera cada enemigo en ese orden. `enqueue` y `dequeue` cuestan O(1) amortizado; crecer el buffer cuesta O(n).
- **Pila LIFO:** antes de cada mejora real se guarda una copia profunda del daño y la recarga. `peek` consulta y `pop` restaura el último build. Push/pop son O(1) amortizado, más O(b) por copiar el build.
- **Recursión:** `_encadenar_recursivo` aplica daño al objetivo actual y se llama con el vecino no visitado y `restantes - 1`. Los casos base son: límite alcanzado, objetivo nulo/liberado o ya visitado. Para E enemigos y K impactos (`K <= 3`), la búsqueda actual cuesta O(K·E) tiempo y O(K) espacio de pila/visitados.
- **Pausa/reinicio:** pausar congela el árbol sin vaciar estructuras; reanudar continúa el mismo orden. Reiniciar recrea la escena y, por decisión explícita, vacía cola e historial.

## Alcance y responsabilidades asumidas

René Serrano mantiene enemigos, oleadas e integración de gameplay. Para desbloquear la entrega con el equipo ausente se hicieron cambios pequeños adicionales en áreas compartidas:

- Gameplay/Guillermo: stats reales de bala/recarga en `jugador(amado_neftali).gd`, panel en `hud.tscn`, escena principal e integración en `mundo.tscn`.
- Algoritmos/Javier: consumo de las clases existentes Queue/Stack y nuevo Taser recursivo, sin cambiar las implementaciones originales.
- QA/documentación/Roberto: este README y el runner integrado. No se modificaron los paquetes ya entregados bajo `docs/checkpoints/`.

## Limitaciones conocidas

- La derrota todavía solo se informa por consola; no hay pantalla de Game Over.
- Las mejoras se activan con teclas de demostración y no mediante un menú de ofertas.
- Se reutiliza un solo tipo de enemigo y el arte existente.
- No se incluye ejecutable exportado ni plantillas de exportación.

Versión validada y demostrada: `5a58b3df68b80817463006067c00168945aeeebd`. Entrega incorporada a `main` mediante PR #15 en el merge `e88759d32962891d30fd9b7b890f628424ee057c`.
