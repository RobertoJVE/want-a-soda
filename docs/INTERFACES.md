# Contratos públicos entre sistemas

**Versión de contrato: 1 · Dueño: Carlos.** Especificación previa al código. Las firmas son pseudofirmas tipadas, no scripts listos para pegar. Toda modificación requiere actualizar consumidores y casos de aceptación en el mismo PR o una migración compatible.

## Convenciones

Tiempo en segundos (`float` finito), distancia en píxeles (`float`), HP/daño/XP en enteros no negativos e IDs de catálogo en `StringName`. `run_id` es un `String` con formato `run-<seed>-<sesión>-<contador>`; los IDs monotónicos enteros corresponden a instancias como `enemy_instance_id` y `pickup_id`. `run_id` identifica una partida y acompaña eventos globales. Ninguna señal transfiere propiedad de un Node que va a liberarse.

`OpResult = {ok: bool, code: StringName, message: String, value: Variant}`. C02 lo representa con la clase `scripts/core/op_result.gd`; conserva esos cuatro campos. Códigos: `OK`, `INVALID_ARGUMENT`, `UNKNOWN_ID`, `CAPACITY_REACHED`, `ALREADY_OWNED`, `MAX_LEVEL`, `INVALID_STATE`, `STALE_OFFER`, `EMPTY`, `INVALID_DATA`, `IO_ERROR`. Fallar deja el estado igual. Las consultas no cambian datos. Los getters de inventario/estado devuelven copias de lectura.

## APIs de sistemas

| Sistema / dueño | Entradas y métodos públicos | Salidas / reglas |
|---|---|---|
| GameManager / Carlos | `finish_boot(catalog_valid)`, `start_run(config, seed)`, `complete_initialization()`, `request_pause()`, `resume()`, `request_menu()`, `restart_run(seed=-1)`, `queue_terminal(reason, source_run_id="")`, `begin_frame(delta_s)`, `close_frame()`, `advance_frame(delta_s)`, `notify_boss_spawned(kind, boss_instance_id, source_run_id="")`, `notify_boss_died(kind, boss_instance_id, source_run_id="")`, `notify_boss_despawned(kind, boss_instance_id, source_run_id="")`, `finalize_summary(summary)`, `get_run_view()` | Órdenes: OpResult; consulta: Dictionary copiado; `config` contiene `wave_id`, `map_id` y `balance_version`; BOOT solo abre MENU tras catálogo válido; cada frame se avanza una vez y se resuelve después de productores; `finalize_summary` valida RunSummary v1 completo y su contexto antes de emitir `run_finished` una vez; un fallo permite reintentar; la vista contiene run_id/lifecycle/encounter/tiempo/resultado |
| DataCatalog / Carlos | `load_and_validate()`, `get_weapon(id)`, `get_passive(id)`, `get_enemy(id)`, `list_items_sorted()` | OpResult o definición opcional; IDs ausentes no crean objetos; carga inválida impide empezar |
| HealthComponent / Guillermo | `apply_damage(amount, source_id)`, `heal(amount)`, `set_max_health(max)` | Daño aplicado/curación efectiva; una muerte; clamps `0..max`; muerto ignora daño/curación |
| Player adaptador / Guillermo | `recibir_dano(amount)`, `ganar_xp(amount)` | Delegan temporalmente a Health/XP sin variables duplicadas |
| InventorySystem / Carlos | `reset()`, `try_add(item_id)`, `try_upgrade(item_id)`, `try_replace(old_id,new_id)`, `snapshot()`, `restore(snapshot)` | OpResult; categorías se resuelven por catálogo; empieza con shotgun L1; replace solo debug/herramienta |
| XPSystem / Carlos | `reset()`, `add_xp(amount)`, `xp_required_for_level(level)`, `get_view()` | OpResult.value contiene niveles ganados; XP sobrante se conserva, máximo20; contador de elecciones ganadas monotónico |
| LevelUpSystem / Carlos | `open_next_offer()`, `choose(offer_id, candidate_id)`, `get_pending_count()` | Oferta inmutable 1–3 opciones o fallback; una confirmación por oferta; elección fallida mantiene oferta |
| StatsResolver / Carlos | `resolve(base_stats, inventory_snapshot, catalog)` | PlayerStats derivados y perfiles por arma; función sin modificar entradas |
| WeaponController / Guillermo | `sync_build(snapshot, resolved_stats)`, `stop_attacks()` | Crea/actualiza/desactiva ejecutores por ID; no modifica inventario; no duplica armas al sincronizar |
| Enemy / René | `configure(definition, enemy_instance_id, run_id)`, `take_damage(amount, source_id)`, `despawn(reason)` | Guard de muerto antes de notificar; despawn administrativo no da XP |
| EnemyRegistry / René | `register(id, enemy)`, `unregister(id)`, `query_targets(origin, radius)` | Lista de TargetView válidos; se limpia antes de usar referencias liberadas |
| EnemySpawner / René | `try_spawn(enemy_id, pattern, run_id)` | OpResult con ID; valida espacio/mapa/cupo; no consume cola por su cuenta |
| WaveManager / René | `start(wave_definition)`, `tick(elapsed_s)`, `stop()`, `get_queue_view()` | Encola en orden; despacha solicitudes; proceso limitado por frame; inicio repetido no duplica eventos |
| SpawnQueue / Javier | `enqueue(event)`, `peek()`, `dequeue()`, `is_empty()`, `size()`, `clear()` | peek/dequeue vacíos devuelven null; FIFO; no decide tiempo ni prioridad |
| ActionHistoryStack / Javier | `push(snapshot)`, `pop()`, `peek()`, `is_empty()`, `clear()` | pop vacío null; copia profunda al registrar estado; política de memoria en blueprint |
| RecursiveTaser / Javier | `chain(start_id, max_targets, query_next, apply_hit)` | Lista ordenada de IDs impactados; visited por descarga, depth limitada; objetivo inválido no crashea |
| Search / Javier | `linear_by_id(items,id)`, `binary_by_id(sorted_items,id)` | Índice o -1; binaria requiere orden ascendente por ID; no usa orden visible traducido |
| Sorting / Javier | `insertion_sort(items,compare)`, `merge_sort(items,compare)` | Nueva lista; comparación distancia, luego ID; devuelve también contadores en modo medición |
| MapGraph / Javier | `load(zones,edges)`, `neighbors(zone_id)` | Grafo validado; sin aristas a IDs inexistentes; listas en orden estable |
| GraphSearch / Javier | `bfs_path(graph,start,goal)`, `dfs_reachable(graph,start)` | BFS ruta inclusiva o []; DFS conjunto/orden visitado; inválidos devuelven resultado explícito |
| WorldState / Carlos | `reset(map_id)`, `set_flag(key,value)`, `visit_zone(id)`, `snapshot()` | Esquema cerrado de claves; eventos al cambiar, no si ya tenía valor |
| MissionSystem / Carlos | `reset(tree)`, `consume_event(event)`, `get_active_missions()` | Activa hijos al completar padre; evento repetido no duplica progreso/recompensa |
| ProfileStore / Carlos | `load_profile()`, `save_profile(profile)`, `append_summary(summary)` | OpResult; versiones/validación/backup; no bloquea jugar si guardado falla |
| HUD/UI / Guillermo | `render(view)`, `show_offer(offer)` | Emite intención de usuario; no contiene fórmula XP ni cálculo de daño |

## EventBus y flujos

**Fachada de C02:** los consumidores usan GameManager, nunca su `_run_state`. En las pseudofirmas anteriores, `catalog_valid:bool`, `config/summary:Dictionary`, `seed/boss_instance_id:int`, `reason/kind:StringName`, `source_run_id:String` y `delta_s:float`. `get_run_view() -> Dictionary`; las demás órdenes devuelven `OpResult`. `kind` admite `miniboss` y `final_boss`; el coordinador traduce el ID de catálogo `boss_cio` a `final_boss` (no son el mismo identificador). Los productores globales suministran el run_id capturado al crear el evento; el valor vacío solo es un atajo local para la partida actual.

RunState es el colaborador interno de GameManager descrito en DD-023. Comparte las órdenes de lifecycle y notificaciones de jefe, pero no es otra API de consumo. Sus operaciones adicionales son `advance(delta_s:float) -> OpResult`, `resolve_frame() -> OpResult`, `mark_summary_ready() -> OpResult`, `get_boss_elapsed_s() -> float` y `get_summary_context() -> Dictionary`. `begin_frame`/`close_frame`/`advance_frame` y `finalize_summary` pertenecen a la fachada. Ambos constructores reciben `clock:RefCounted=null, catalog_ready:bool=false`; ese booleano lo inyecta el coordinador tras validar catálogo o un doble de prueba. RunState emite `state_changed`, que GameManager adapta a `run_state_changed`; también reemite `encounter_changed` y `terminal_resolved`. Esta última es una señal local de coordinación, no una señal adicional obligatoria del EventBus.

Señales propuestas, con tipos conceptuales:

```gdscript
signal run_started(run_id: String)
signal pickup_collected(run_id: String, pickup_id: int, pickup_kind: StringName)
signal zone_entered(run_id: String, zone_id: StringName)
signal enemy_died(run_id: String, enemy_id: int, definition_id: StringName, position: Vector2, xp_reward: int)
signal xp_changed(run_id: String, level: int, current_xp: int, next_required: int)
signal levels_gained(run_id: String, levels: Array[int])
signal inventory_changed(run_id: String, revision: int, snapshot: Dictionary)
signal health_changed(run_id: String, current_hp: int, max_hp: int)
signal player_died(run_id: String)
signal encounter_changed(run_id: String, encounter: int)
signal boss_spawned(run_id: String, enemy_id: int, definition_id: StringName)
signal boss_died(run_id: String, enemy_id: int, definition_id: StringName)
signal run_state_changed(run_id: String, lifecycle: int)
signal world_flag_changed(run_id: String, key: StringName, value: Variant)
signal mission_completed(run_id: String, mission_id: StringName)
signal run_finished(run_id: String, result: StringName, summary: Dictionary)
```

| Hecho | Emisor | Consumidor autorizado | Evitar |
|---|---|---|---|
| enemy_died | Enemy, una vez | PickupSpawner para drop; WorldState/MissionSystem y métricas | Sumar XP directamente y volver a sumarla al recoger |
| xp_changed / levels_gained | XPSystem | HUD / LevelUpSystem | UI modificando el nivel |
| inventory_changed | InventorySystem | GameRun coordina StatsResolver → WeaponController/Health → HUD | Cada arma leyendo/modificando la misma Resource |
| player_died | HealthComponent | GameManager para resolución terminal | Reiniciar escena dentro del callback de colisión |
| boss_spawned / boss_died | EnemySpawner / Enemy | GameManager, WorldState, HUD | Duplicar un spawn, reiniciar el plazo del CIO o dejar que una muerte tardía cambie el encuentro activo |
| mission_completed | MissionSystem | UI/ProfileStore; MissionSystem ordena recompensa a un único servicio | Dos listeners entregando la misma curación |
| run_finished | GameManager | Summary, ProfileStore, métricas | Guardar el mismo resultado desde UI y GameManager |

PickupSpawner pertenece a René y puede ser parte de su servicio de drops, sin un singleton nuevo. `Enemy.take_damage` recibe daño ya calculado; los ataques del enemigo pasan daño bruto a HealthComponent del jugador, que aplica la armadura. No aplicar armadura en ambos extremos.

`run_started` lo emite GameManager una vez tras RUN_INIT; `pickup_collected` lo emite el pickup después de consumo válido y lleva ID único; `zone_entered` lo emite el trigger de zona al cambiar de región. MissionSystem consume estos hechos. WorldState consume zone_entered y muertes de jefes. MissionSystem consulta flags actualizados al activar una misión; el coordinador establece ese orden. No deducir recolección de monedas a partir de puntos XP.

## Flujo completo y orden

```mermaid
sequenceDiagram
 participant E as Enemy
 participant P as Pickup
 participant X as XPSystem
 participant L as LevelUpSystem
 participant I as Inventory
 participant U as UI
 E->>E: Guard muerto y retirar del registro
 E-->>P: enemy_died crea moneda
 P->>P: Guard consumida
 P->>X: add_xp(valor)
 X->>X: Restar todos los umbrales
 X-->>L: levels_gained
 L-->>U: Pausar y ofrecer opciones
 U->>L: choose(offer_id, candidate_id)
 L->>I: Validar y aplicar una operación
 I-->>U: inventory_changed
 L->>L: Consumir una elección, siguiente o reanudar
```

GameManager recoge los eventos ya emitidos en el frame y resuelve como máximo un terminal al cerrarlo; muerte del jugador > plazo del CIO > victoria del CIO. Si hay terminal, descarta aperturas de menú pendientes. Un spawn/muerte de jefe lleva `run_id` e ID de instancia; se ignoran eventos de otra partida y un spawn repetido no reinicia el plazo. No se emite `inventory_changed` antes de terminar validación. La revisión del inventario aumenta una vez por commit exitoso; una oferta registra la revisión con que fue generada. Si cambia antes de confirmar, se rechaza `STALE_OFFER` y se regenera sin consumir elección.

**Fases de C02:** en el árbol, GameManager avanza el reloj al inicio de `_process` (prioridad -1000) y programa el cierre mediante SceneTreeTimer de 0 s con conexión diferida, después de los callbacks directos de nodos y del lote de timers/tweens. Los hechos terminales se entregan directamente a `queue_terminal` (no usar CONNECT_DEFERRED para esos hechos). La señal local `GameManager.frame_closed(run_id, terminal_was_resolved)` se emite después de resolver y no se reenvía al EventBus: el coordinador descarta aperturas de mejoras si hubo terminal y solo las permite si el run_id sigue activo y el lifecycle sigue RUNNING. No mezclar el tick automático con `advance_frame`/`close_frame` manuales. Fuera del árbol, o con `_process` desactivado por el coordinador, usar `begin_frame(delta)` → todos los productores → `close_frame()`. `advance_frame(delta)` conserva el atajo de pruebas para eventos ya encolados. Reiniciar o volver al menú invalida cualquier cierre programado de la partida anterior.

**Salida administrativa del mini jefe:** antes de registrar el CIO, el coordinador retira la instancia anterior y llama `notify_boss_despawned(miniboss, instance_id, run_id)`. Solo cierra ese encuentro: no emite muerte, no concede XP/bajas ni completa misión de matar. El aviso repetido es ignorado; no puede cancelar FINAL_BOSS. El reloj del CIO se inicializa antes de emitir `encounter_changed`.

**Resumen:** `RunSummaryValidator` comprueba los campos obligatorios, tipos/rangos, build 5+5 sin IDs repetidos y payload primitivo de DATA_SCHEMA v1; seed, versión, duración y resultado deben coincidir con el contexto terminal. No sintetiza métricas faltantes. C03/C10 deben validar adicionalmente pertenencia/categoría y max_level concreto de los IDs del catálogo. Solo después de una validación satisfactoria se entra a SUMMARY y se publica una copia de `run_finished`. La finalización se marca antes de notificar SUMMARY: un listener que inicia otra partida no pierde el guard de esa nueva partida. `terminal_resolved` y `run_started` conservan el run_id de su transición, aunque un listener de lifecycle reinicie o vuelva a MENU durante la notificación; los receptores filtran hechos cuyo run_id ya no está activo.

**Pruebas C02:** el runner central `tests/algorithms/test_runner.gd` conserva las suites de Javier, invoca `C02RunStateTest.run_all() -> Array` y espera la suite asíncrona `c02_frame_order_test.gd:run_all(tree:SceneTree) -> Array` para productores de nodos/timers. Comando: `godot --headless --path . --script tests/algorithms/test_runner.gd`. Las suites cubren prioridades en ambos órdenes y las seis permutaciones de tres terminales, timeout real frente a muerte del CIO, victoria válida, emisión única, resumen inválido/reintento y callbacks que cambian de run. Estado al preparar estos ajustes: escrito: sí / ejecutado: PENDIENTE; la revisión estática no certifica runtime.

## Transacción de build y Undo

`choose`: validar lifecycle/oferta → construir snapshot candidato → validar catálogo/capacidad/niveles → preparar snapshot anterior → commit de inventario con snapshot anterior registrado en pila → consumir oferta → publicar cambio confirmado. GameRun recibe el cambio, recalcula stats y sincroniza salud/armas/HUD en ese orden. La implementación agrupa commit/historial y difiere la notificación hasta cerrar la operación para que un fallo de validación no deje entradas en la pila. StatsResolver es una función pura invocada por GameRun, sin otro listener que aplique los efectos por segunda vez. Callbacks solo ven el estado final.

`restore` valida run_id e invariantes, crea nueva revisión (no vuelve a una revisión antigua), recalcula pasivos y sincroniza armas por ID. Undo debug revierte únicamente build, no devuelve la elección consumida ni retrocede XP, HP, enemigos o reloj. Cooldowns se reinician a su periodo completo y HP se limita al nuevo máximo; no se cura por restaurar un pasivo. Se vacía la pila en nueva partida. La UI explica el alcance.

## Propiedad de archivos y dobles de prueba

| Persona | Puede crear/editar como owner | Requiere revisión del owner ajeno |
|---|---|---|
| Carlos | core, data/schema, systems, arquitectura/contratos | project.godot, player, armas visuales |
| Guillermo | escenas/UI, player, combat, project.godot | waves, algoritmos, Inventory/XP |
| René | waves, Enemy, pickups, escenas de enemigos/jefes | Player, core, algoritmos |
| Javier | algorithms, pruebas de estructuras y benchmarks | escenas, estados de gameplay |
| Roberto | datos de contenido, docs, casos/fixtures y registros de prueba | esquemas, servicios de runtime |

Antes de integrar, preparar FakeEnemy con ID/posición/HP; FakeCatalog con tres armas y tres pasivos; FakeClock controlable; UI de botones sin arte; eventos de oleada pequeños. Son herramientas de desarrollo, no sistemas alternativos de producción.
