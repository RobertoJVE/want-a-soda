# Vista previa jugable (rama separada)

Esta rama es trabajo en progreso para convertir la demostración académica del Checkpoint 2 en un juego. **La entrega evaluable permanece en `main`**; no se sustituye ni se fusiona automáticamente con esta vista previa.

## Probar

Abrir `project.godot` con Godot 4.7.2 y ejecutar la escena principal con F5.

- Flechas: mover a Neftalí.
- Escopeta y Taser: disparan automáticamente cuando hay enemigos.
- Ambos necesitan un objetivo cercano para iniciar el disparo; el Taser conserva un radio para cada salto posterior.
- Enemigos derrotados sueltan monedas de XP. Al subir de nivel aparece el menú de mejora, que pausa el mundo hasta elegir.
- Al vaciarse la cola FIFO y caer todos los enemigos, empieza otra oleada; la cantidad por evento aumenta gradualmente hasta un máximo de cinco.
- P: pausar/reanudar. R: reiniciar la escena.
- Al llegar la vida a cero: el jugador deja de moverse y atacar, la partida se pausa y aparece «Reintentar».

Los atajos gratuitos `1`, `2` y `Z`, y el disparo manual `T`, están desactivados en esta rama. El botón de Undo sigue disponible **solo** dentro del menú de nivel; su regla final de coste o límite aún no está decidida.

## Diferencias frente al checkpoint

El panel de depuración del Checkpoint 2 continúa en la escena para compatibilidad con pruebas, pero está oculto durante el juego. El HUD visible muestra nivel, XP, vida y número de oleada. La recursión del Taser, cola de oleadas y pila de historial siguen ejecutándose. El reinicio limpia la partida al recargar `mundo.tscn`.

## Verificación

```powershell
godot --headless --editor --path . --quit
godot --headless --path . --script tests/playable/test_playable_loop.gd
godot --headless --path . --script tests/playable/test_enemy_drift.gd
godot --headless --path . --script tests/algorithms/test_runner.gd
godot --headless --path . --script tests/checkpoint2/test_runner_checkpoint2.gd
godot --headless --path . --script tests/checkpoint2/test_xp_menu.gd
godot --headless --path . --script tests/checkpoint2/test_wave_schedule.gd
```

Resultado local: 24/24 pruebas jugables, 1/1 prueba de estabilidad de 25 enemigos y 96/96 pruebas anteriores, **121/121** en total. Las pruebas nuevas comprueban la posición de aparición hasta la oleada 9, separación entre enemigos de un mismo evento, su distancia tras seis segundos, contacto que causa daño, límites de alcance y reinicio. Sigue pendiente repetir la revisión visual de las oleadas, el flujo de derrota y el botón «Reintentar».

## Siguientes pasos

1. Revisión visual del HUD, derrota y botón «Reintentar».
2. Reemplazar el fondo vacío por tiles, tras recibir arte revisado. Un mapa sin fin debe generar cada bloque con recursión **acotada** y reciclar bloques de manera iterativa para no desbordar la pila.
3. Definir reglas de progreso y coste/límite de Undo, mejoras propias de escopeta y Taser, más enemigos y balance.

Esta primera vista previa asume cambios acotados en archivos de jugador/HUD de Guillermo y controlador compartido, además de pruebas; no atribuye revisión a compañeros ausentes.
