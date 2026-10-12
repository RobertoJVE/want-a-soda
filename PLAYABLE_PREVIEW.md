# Vista previa jugable (rama separada)

Esta rama es trabajo en progreso para convertir la demostración académica del Checkpoint 2 en un juego. **La entrega evaluable permanece en `main`**; no se sustituye ni se fusiona automáticamente con esta vista previa.

## Probar

Abrir `project.godot` con Godot 4.7.2 y ejecutar la escena principal con F5.

- Flechas: mover a Neftalí.
- Cuatro ilustraciones de colonia se repiten en orden horizontal; la cámara sigue al jugador. Barreras invisibles delimitan la calle arriba y abajo.
- Escopeta y Taser: disparan automáticamente cuando hay enemigos.
- Ambos necesitan un objetivo cercano para iniciar el disparo; el Taser conserva un radio para cada salto posterior.
- Enemigos derrotados sueltan monedas de XP. Al subir de nivel aparece el menú de mejora, que pausa el mundo hasta elegir.
- Neftalí puede atravesar a los enemigos, pero el contacto resta 2 de vida cada 0.4 s como máximo entre todos los enemigos; las barreras de la calle siguen sólidas.
- Los enemigos sí chocan entre ellos para no fusionarse en un único objetivo; Neftalí continúa atravesándolos.
- Cada bala de escopeta resuelve un solo impacto aunque reciba dos avisos de colisión durante el mismo fotograma.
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
godot --headless --path . --script tests/playable/test_contact_passthrough.gd
godot --headless --path . --script tests/playable/test_enemy_drift.gd
godot --headless --path . --script tests/algorithms/test_runner.gd
godot --headless --path . --script tests/checkpoint2/test_runner_checkpoint2.gd
godot --headless --path . --script tests/checkpoint2/test_xp_menu.gd
godot --headless --path . --script tests/checkpoint2/test_wave_schedule.gd
```

Resultado local: 31/31 pruebas jugables, 10/10 pruebas de contacto y colisiones, 1/1 prueba de estabilidad de 25 enemigos y 96/96 pruebas anteriores, **138/138** en total. Las pruebas comprueban la transición horizontal entre cuatro tramos, que D use la nueva ilustración, barreras, escala, oleadas, contacto con daño limitado, paso libre entre jugador y enemigos, separación entre enemigos, una sola víctima por bala, XP, límites de alcance y reinicio. René confirmó visualmente el mapa, las barreras y la separación entre enemigos. Sigue pendiente una revisión visual del flujo de derrota y reinicio.

## Siguientes pasos

1. Revisión visual del HUD, derrota y botón «Reintentar».
2. Revisar visualmente el encaje de las cuatro ilustraciones y la escala de los personajes. Estos son paneles completos, no un tileset de colisiones por objeto: por ahora solo los bordes superior e inferior tienen barreras. Las imágenes originales se conservan y cada panel se ajusta a 1600×893 en el juego. La generación de los tres tramos visibles usa recursión **acotada**; los tramos lejanos se descargan al desplazarse.
3. Definir reglas de progreso y coste/límite de Undo, mejoras propias de escopeta y Taser, más enemigos y balance.

Esta primera vista previa asume cambios acotados en archivos de jugador/HUD de Guillermo y controlador compartido, además de pruebas; no atribuye revisión a compañeros ausentes.
