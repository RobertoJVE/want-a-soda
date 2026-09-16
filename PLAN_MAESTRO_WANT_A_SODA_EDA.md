# Plan maestro del proyecto final — **Want a Soda? Amado y peligroso**
## Estructura de Datos y Algoritmos Computacionales · CS2001
### Equipo: Guillermo Córdova · Javier Guzmán · René Serrano · Carlos Valencia · Roberto Villacorta

**Versión:** 1.0  
**Fecha base del plan:** 15 de septiembre de 2026  
**Objetivo:** convertir el concepto ya entregado en el Checkpoint 1 en un juego 2D jugable, inspirado en el loop de supervivencia por oleadas de *Vampire Survivors*, construido en Godot y diseñado para demostrar explícitamente las estructuras de datos y algoritmos exigidos por la materia.

---

# 0. Resumen ejecutivo

El proyecto no debe tratarse como “cinco personas programando el mismo juego”, sino como **cinco dueños de subsistemas que se integran mediante contratos claros**.

La prioridad técnica es construir primero una **vertical slice** completamente jugable: una partida de principio a fin, aunque tenga pocos enemigos, pocas armas y un solo mapa. Una vez que ese loop sea estable, se agregan contenido, estructuras de datos del curso y pulido.

El orden de prioridad recomendado es:

1. **Preservar el avance existente en Godot.**
2. **Definir la arquitectura antes de generar grandes cantidades de código con IA.**
3. **Separar el proyecto en subsistemas con un único responsable principal.**
4. **Cerrar el Checkpoint 2 sin crear mecánicas artificiales solo para “meter” pilas, colas y recursividad.**
5. **Integrar los contenidos posteriores del syllabus de forma progresiva: ordenamiento, búsqueda, grafos, BFS/DFS, árboles, diccionarios y experimentación.**
6. **Mantener el juego jugable en todo momento.**
7. **Usar IA como acelerador de implementación y revisión, no como sustituto del entendimiento técnico.**

La división principal propuesta es:

| Persona | Rol principal | Responsabilidad central |
|---|---|---|
| **Guillermo Córdova** | Godot / Gameplay & Engine Lead | Escenas, jugador, animaciones, colisiones, integración visual, ejecución del combate |
| **René Serrano** | Enemy & Wave Systems / Gameplay Integration | Enemigos, spawns, oleadas, jefes, integración de cola de eventos |
| **Carlos Valencia** | Architecture, Data & Integration Lead | Arquitectura, inventario, XP, estados, integración general, criterios técnicos y defensa |
| **Javier Guzmán** | Algorithms & Gameplay Systems Lead | Pilas, colas, recursividad, búsqueda, ordenamiento, grafos, BFS/DFS y módulos algorítmicos |
| **Roberto Villacorta** | Product, QA, Game Data & Evidence Lead | Superestructura inicial asistida por IA, documentación, balance, pruebas, evidencias y métricas |

**Regla de oro:** un sistema puede tener colaboradores, pero **solo una persona es responsable de que ese sistema termine funcionando e integrado**.

---

# 1. Base del plan: qué exige realmente la materia

Este plan parte de dos documentos principales:

- **Syllabus de Estructura de Datos y Algoritmos Computacionales (CS2001).**
- **Checkpoint 1 — “Want a Soda? Amado y peligroso”.**

El Checkpoint 1 ya define la identidad del juego, la lógica preliminar, el inventario, el sistema de experiencia, enemigos, objetos y pseudocódigo. El syllabus muestra que el proyecto debe evolucionar durante el semestre incorporando estructuras de datos y algoritmos concretos.

## 1.1. Lo que ya está definido en Checkpoint 1

El juego tiene actualmente estos elementos conceptuales:

- Protagonista: **Amado Neftalí**, vigilante privado.
- Ambientación: colonia salvadoreña de noche.
- Inspiración temática: meme “¿Querés gaseosa?”.
- Loop general: sobrevivir, derrotar enemigos, obtener experiencia y subir de nivel.
- Enemigos:
  - básicos;
  - medianos;
  - mini jefes;
  - jefe final.
- Jefe final: **CIO de Salva Cola**.
- Arma inicial obligatoria: **Escopeta**.
- Experiencia representada visualmente por monedas.
- Inventario:
  - máximo 5 armas;
  - máximo 5 pasivos;
  - máximo 10 elementos totales.
- Ítem de mundo para curación: **Regia Chola**.
- Armas candidatas:
  - Escopeta;
  - Taser;
  - Garrafón de Agua;
  - Caña Rica;
  - Machete;
  - posibles extras: Resortera, Capirucho.
- Pasivos candidatos:
  - Rancheras / Corridos Tumbados;
  - Botas de vigilante Timberland;
  - Chaleco antibalas;
  - Bufanda del Fas;
  - Raptor;
  - posibles extras: Placa de vigilante, Caña Rica sabor naranja, billete de $2, libreta de invitados.

El Checkpoint 1 también contiene una implementación funcional de inventario usando listas, con validación por categorías y operaciones como agregar, usar, soltar, reemplazar, buscar y contar.

## 1.2. Lo que exige progresivamente el syllabus

La evolución del proyecto es aproximadamente:

| Semana | Tema | Producto relacionado con el juego |
|---|---|---|
| 1 | PBLO, pensamiento algorítmico | Concepto y problema |
| 2 | Abstracción, pseudocódigo, diagramas | Mecánicas principales |
| 3 | Listas y estructuras lineales | Inventario y entidades |
| 4 | Complejidad | Tabla inicial de análisis |
| 5 | Pilas | Historial / retroceso |
| 6 | Colas | Turnos / eventos pendientes |
| 7 | Recursividad | Algoritmo recursivo aplicado |
| 8 | Visita técnica | Bitácora |
| 9 | Ordenamiento | Ranking y comparación |
| 10 | Semana Key | Sin clases |
| 11 | Búsqueda | Módulo de búsqueda |
| 12 | Grafos | Mapa como grafo |
| 13 | BFS / DFS | Recorridos integrados |
| 14 | Árboles | Árbol de misiones/desbloqueos |
| 15 | Hash / diccionarios | Estados del mundo |
| 16 | Experimentación | Métricas de rendimiento |
| 17 | Integración final | Juego + código + métricas + defensa |

## 1.3. Checkpoints formales

Según el syllabus:

### Checkpoint 1 — ya realizado
**Concepto, diagramas de flujo, pseudocódigo e inventario funcional con listas.**

### Checkpoint 2
**Pilas, colas y recursividad integradas al juego.**

Está ubicado en la semana del **5 al 9 de octubre de 2026**.

### Checkpoint 3
**Mapa como grafo con BFS/DFS, árbol de misiones y diccionario de estados funcionando.**

Está ubicado en la semana del **16 al 20 de noviembre de 2026**.

### Proyecto final
**Juego funcional, código, métricas y defensa técnica.**

Está ubicado en la semana del **30 de noviembre al 4 de diciembre de 2026**.

## 1.4. Peso acumulado del proyecto

Los componentes directamente vinculados al proyecto representan:

- Checkpoint 1: **10%**
- Checkpoint 2: **5%**
- Checkpoint 3: **5%**
- Presentación final: **15%**

Total directamente asociado a estas entregas: **35% de la materia**.

Por esa razón no conviene tratar cada checkpoint como una tarea aislada. Cada uno debe quedar incorporado al repositorio final y servir como base del siguiente.

---

# 2. Decisión de producto: qué juego vamos a construir realmente

El proyecto debe ser una **adaptación académica controlada del loop de supervivencia por oleadas**, no una réplica completa de todas las funciones de *Vampire Survivors*.

La meta debe formularse así:

> Construir un juego 2D top-down en Godot donde Amado Neftalí sobreviva una partida cronometrada mientras oleadas de enemigos se acercan, el personaje ataca de forma automática o semiautomática, obtiene experiencia, sube de nivel, adquiere armas y pasivos, enfrenta mini jefes y termina con el CIO de Salva Cola como jefe final.

## 2.1. Core loop

El loop mínimo es:

```text
INICIAR PARTIDA
    ↓
Mover a Amado
    ↓
Spawn de enemigos
    ↓
Enemigos persiguen al jugador
    ↓
Armas atacan
    ↓
Enemigo muere
    ↓
Drop de XP
    ↓
Jugador recoge XP
    ↓
¿Subió de nivel?
 ┌───────────────┐
 Sí              No
 ↓               │
Pausa            │
Mostrar mejoras  │
Elegir mejora    │
Actualizar build │
 └──────→ volver al combate
    ↓
¿Llegó evento de mini jefe / jefe?
    ↓
Combate especial
    ↓
Victoria o derrota
```

## 2.2. Estados de la partida

El juego debe manejar un estado explícito:

```text
BOOT
MENU
RUN_INIT
PLAYING
LEVEL_UP
PAUSED
MINI_BOSS
FINAL_BOSS
VICTORY
DEFEAT
RUN_SUMMARY
```

No conviene manejar esto con múltiples booleanos desconectados como:

```gdscript
is_playing
is_leveling
is_boss
is_dead
```

Es preferible una sola variable de estado o una máquina de estados.

---

# 3. Correcciones conceptuales que deben hacerse antes de seguir

El Checkpoint 1 es una base preliminar y contiene diferencias normales entre el concepto y el pseudocódigo. Antes de programar más conviene cerrar estas decisiones.

## 3.1. Nivel del jugador ≠ número de enemigos derrotados

En el pseudocódigo preliminar, el nivel aumenta después de derrotar un enemigo.

Eso contradice el sistema de XP definido en el mismo Checkpoint.

La versión final debe usar:

```text
enemigo muere
→ entrega XP
→ XP se acumula
→ solo si XP >= XP requerida:
      nivel += 1
```

## 3.2. Resolver límite de nivel

En el documento aparecen dos referencias:

- progresión descrita hasta nivel 20;
- pseudocódigo con `nivel <= 25`.

Antes del Checkpoint 2 el equipo debe fijar un único máximo.

### Recomendación MVP
**Nivel máximo 20.**

No porque 25 sea técnicamente incorrecto, sino porque el documento narrativo ya describe la progresión hasta 20 y es suficiente para una partida corta.

## 3.3. Resolver duración

El concepto menciona sobrevivir **5 minutos por nivel**, pero para un survival corto universitario es más manejable interpretar la partida como una **ronda/mapa de aproximadamente 5 minutos**.

Si literalmente fueran 5 minutos por nivel y 20 niveles, una partida podría extenderse demasiado.

### Recomendación
Para el MVP:

- duración de una partida: **5 minutos**;
- mini jefe: alrededor de minuto 2:30–3:00;
- jefe final: minuto 5:00;
- el nivel del personaje cambia mediante XP dentro de esa misma partida.

Si el profesor confirmó otra interpretación, esa confirmación tiene prioridad.

## 3.4. No construir cuatro mapas todavía

El pseudocódigo menciona:

- Colonia;
- Parqueo;
- Fábrica de Salva Cola;
- Oficina del CIO.

Eso puede mantenerse como visión del producto, pero **el MVP debe cerrar primero un solo mapa completo**.

Orden recomendado:

1. Colonia — MVP completo.
2. Parqueo — si el núcleo ya está estable.
3. Fábrica — stretch.
4. Oficina del CIO — stretch o arena de jefe.

---

# 4. Alcance MVP, versión objetivo y stretch goals

## 4.1. MVP obligatorio

El MVP debe incluir:

- 1 mapa completamente jugable;
- 1 personaje;
- movimiento;
- animaciones básicas;
- colisiones;
- cámara;
- vida;
- daño;
- al menos 2 tipos de enemigos;
- sistema de spawn;
- oleadas;
- XP;
- level up;
- menú de selección de mejora;
- inventario 5 armas / 5 pasivos;
- escopeta inicial;
- al menos 3 armas funcionales;
- al menos 3 pasivos funcionales;
- mini jefe;
- jefe final;
- pausa;
- derrota;
- victoria;
- reinicio;
- HUD;
- estructuras de datos del checkpoint correspondiente;
- código ordenado en GitHub.

## 4.2. Versión objetivo final

Una vez cerrado el MVP:

- 4 tipos de enemigos;
- 5 armas;
- 5 pasivos;
- Regia Chola;
- múltiples patrones de oleadas;
- balance progresivo;
- efectos de impacto;
- sonidos;
- música;
- pantalla de resumen;
- mapa/progresión con grafos;
- árbol de desbloqueos;
- métricas de rendimiento;
- evidencias de complejidad.

## 4.3. Stretch goals

Solo si todo lo anterior funciona:

- más mapas;
- evoluciones de armas;
- nuevos bosses;
- pantalla de selección de mapa;
- logros;
- leaderboard;
- efectos visuales avanzados;
- más variedad de pickups;
- múltiples personajes.

**Nada de esta lista debe bloquear un checkpoint.**

---

# 5. Arquitectura técnica propuesta en Godot

## 5.1. Principio general

Cada escena debe tener una responsabilidad.

No crear una única escena `Main.tscn` con toda la lógica.

Tampoco crear un único script de miles de líneas.

## 5.2. Estructura sugerida del repositorio

```text
want-a-soda/
│
├── project.godot
├── README.md
│
├── assets/
│   ├── sprites/
│   │   ├── player/
│   │   ├── enemies/
│   │   ├── bosses/
│   │   ├── weapons/
│   │   ├── pickups/
│   │   └── environment/
│   ├── audio/
│   ├── fonts/
│   └── ui/
│
├── scenes/
│   ├── main/
│   │   ├── main_menu.tscn
│   │   ├── game.tscn
│   │   └── run_summary.tscn
│   ├── player/
│   │   └── player.tscn
│   ├── enemies/
│   │   ├── enemy_basic.tscn
│   │   ├── enemy_medium.tscn
│   │   └── enemy_miniboss.tscn
│   ├── bosses/
│   │   └── boss_cio.tscn
│   ├── weapons/
│   │   ├── shotgun_projectile.tscn
│   │   ├── taser_effect.tscn
│   │   └── machete_hitbox.tscn
│   ├── pickups/
│   │   ├── xp_coin.tscn
│   │   └── regia_chola.tscn
│   ├── ui/
│   │   ├── hud.tscn
│   │   ├── level_up_menu.tscn
│   │   ├── pause_menu.tscn
│   │   └── boss_bar.tscn
│   └── maps/
│       └── colonia.tscn
│
├── scripts/
│   ├── core/
│   │   ├── game_manager.gd
│   │   ├── event_bus.gd
│   │   ├── run_state.gd
│   │   └── constants.gd
│   │
│   ├── player/
│   │   ├── player_controller.gd
│   │   ├── player_stats.gd
│   │   └── player_health.gd
│   │
│   ├── enemies/
│   │   ├── enemy_base.gd
│   │   ├── enemy_ai.gd
│   │   └── enemy_stats.gd
│   │
│   ├── combat/
│   │   ├── weapon_base.gd
│   │   ├── shotgun.gd
│   │   ├── taser.gd
│   │   ├── machete.gd
│   │   └── damage_system.gd
│   │
│   ├── systems/
│   │   ├── inventory_system.gd
│   │   ├── xp_system.gd
│   │   ├── level_up_system.gd
│   │   ├── wave_manager.gd
│   │   ├── spawn_queue.gd
│   │   ├── action_history_stack.gd
│   │   ├── recursive_taser.gd
│   │   ├── ranking_sort.gd
│   │   ├── search_system.gd
│   │   ├── map_graph.gd
│   │   ├── graph_search.gd
│   │   ├── unlock_tree.gd
│   │   └── world_state.gd
│   │
│   └── ui/
│       ├── hud_controller.gd
│       └── level_up_controller.gd
│
├── data/
│   ├── weapons/
│   ├── passives/
│   ├── enemies/
│   ├── waves/
│   └── maps/
│
├── tests/
│   ├── manual/
│   ├── algorithm/
│   └── performance/
│
├── docs/
│   ├── architecture/
│   ├── checkpoints/
│   ├── diagrams/
│   ├── evidence/
│   └── metrics/
│
└── academic_reference/
    ├── checkpoint1_python/
    └── complexity_tables/
```

## 5.3. Qué NO hacer

Evitar:

```text
main.gd
player.gd
enemy.gd
utils.gd
cosas.gd
nuevo_script_final.gd
nuevo_script_final_2.gd
```

La estructura de carpetas debe representar responsabilidades, no el orden en que fueron creados los archivos.

---

# 6. Arquitectura de comunicación: señales antes que dependencias directas

Godot permite usar signals.

Ejemplo conceptual:

```text
Enemy
  └─ emite enemy_died(xp_value, position)

XP System
  └─ escucha enemy_died
  └─ crea moneda / asigna XP

Player
  └─ recoge XP
  └─ emite xp_collected(amount)

Level Up System
  └─ escucha xp_collected
  └─ determina si se sube de nivel

UI
  └─ escucha player_level_changed
```

Esto evita que:

```text
Enemy → conozca Player → conozca UI → conozca Inventory → conozca GameManager
```

La arquitectura debe minimizar scripts que “saben de todo”.

## 6.1. EventBus

Puede existir un Autoload `EventBus.gd` con señales como:

```gdscript
signal enemy_died(enemy_data, position)
signal xp_collected(amount)
signal player_level_up(new_level)
signal player_died
signal boss_spawned
signal boss_died
signal inventory_changed
signal run_state_changed(new_state)
```

**Guillermo y Carlos deben aprobar este contrato antes de que cada miembro empiece a conectar sistemas.**

---

# 7. Modelo de datos principal

## 7.1. PlayerState

Campos sugeridos:

```text
health
max_health
move_speed
level
current_xp
xp_to_next_level
armor
pickup_radius
damage_multiplier
attack_speed_multiplier
```

## 7.2. Inventory

```text
weapons: Array
passives: Array
MAX_WEAPONS = 5
MAX_PASSIVES = 5
```

## 7.3. WeaponDefinition

```text
id
display_name
damage
cooldown
projectile_speed
range
max_level
current_level
tags
```

## 7.4. EnemyDefinition

```text
id
name
max_health
damage
move_speed
xp_reward
enemy_type
spawn_cost
```

## 7.5. WaveEvent

```text
time
enemy_id
quantity
spawn_pattern
priority
```

## 7.6. WorldState

Posteriormente, para tablas hash/diccionarios:

```text
{
  "current_map": "colonia",
  "boss_defeated": false,
  "miniboss_defeated": false,
  "player_level": 8,
  "night_phase": 2,
  "unlocked_weapons": [...],
  "completed_missions": [...]
}
```

---

# 8. Integración exacta de las estructuras de datos del curso

Este punto es fundamental. El proyecto no debe “simular” estructuras de datos solo en un archivo aislado. Deben resolver necesidades reales del juego.

---

# 9. Listas — ya cubierto en Checkpoint 1

Uso natural:

- inventario;
- lista de enemigos activos;
- lista de armas equipadas;
- lista de pasivos;
- lista de candidatos de level up;
- lista de pickups activos.

Ejemplo:

```text
weapons = []
passives = []
active_enemies = []
```

Debe mantenerse el límite:

```text
5 armas
5 pasivos
10 elementos equipables totales
```

---

# 10. Pilas — Checkpoint 2

## 10.1. Uso recomendado: historial de modificaciones de inventario

Implementar:

```text
ActionHistoryStack
```

Antes de aplicar una mejora:

```text
push(snapshot_anterior)
```

Si se desea revertir:

```text
snapshot = pop()
restaurar(snapshot)
```

Esto demuestra correctamente:

- LIFO;
- `push`;
- `pop`;
- historial;
- retroceso.

## 10.2. Integración visible

No es necesario que “deshacer” sea una mecánica principal.

Puede existir:

- como función del menú de pausa en modo académico/debug;
- como poder limitado;
- como parte del demo técnico del checkpoint.

Lo importante es que opere sobre datos reales del inventario del juego.

## 10.3. Evidencia que debe guardarse

```text
docs/checkpoints/checkpoint2/stack_demo.md
docs/evidence/stack_before.png
docs/evidence/stack_after.png
```

---

# 11. Colas — Checkpoint 2

La cola tiene una aplicación perfecta: **eventos de spawn**.

## 11.1. SpawnQueue

Ejemplo:

```text
QUEUE
Front
↓
[10s: 3 básicos]
[20s: 5 básicos]
[30s: 2 medianos]
[60s: mini oleada]
...
```

El `WaveManager` revisa el primer evento.

Si:

```text
elapsed_time >= queue.front.time
```

entonces:

```text
dequeue()
spawn()
```

## 11.2. Por qué esta solución es buena

La cola representa naturalmente:

- eventos pendientes;
- procesamiento en orden;
- FIFO;
- oleadas;
- planificación temporal.

Además conecta directamente con el producto indicado en el syllabus: **“Sistema de turnos o eventos usando colas”.**

---

# 12. Recursividad — Checkpoint 2

La recursividad debe tener una aplicación real y entendible.

## 12.1. Solución recomendada: Taser con daño encadenado

Cuando el Taser impacta un enemigo:

```text
enemigo A
   ↓
busca enemigo cercano
   ↓
enemigo B
   ↓
busca otro enemigo no golpeado
   ↓
enemigo C
```

Función conceptual:

```python
taser_chain(enemy, jumps_left, visited)
```

Caso base:

```text
jumps_left == 0
o
no existe otro enemigo válido
```

Caso recursivo:

```text
aplicar daño
buscar siguiente
taser_chain(siguiente, jumps_left - 1, visited)
```

## 12.2. Ventajas

- La recursividad tiene una representación visual inmediata.
- Es fácil defenderla frente al profesor.
- Tiene caso base claro.
- Puede analizarse por profundidad.
- Conecta con un arma ya existente en el concepto.

## 12.3. No usar recursividad innecesariamente

Evitar funciones recursivas para cosas triviales como:

```text
contar enemigos
sumar XP
recorrer un Array lineal
```

si no hay razón técnica.

---

# 13. Ordenamiento — Semana 9

Debe integrarse después de Checkpoint 2.

## 13.1. Uso propuesto

Ordenar enemigos por prioridad:

```text
1. distancia al jugador
2. tipo de enemigo
3. vida restante
```

Una lista puede verse así:

```text
Enemy_27 distance=42
Enemy_14 distance=55
Enemy_08 distance=61
```

## 13.2. Aplicación

La Escopeta o Taser puede seleccionar:

```text
el enemigo más cercano
```

o:

```text
los N enemigos prioritarios
```

## 13.3. Parte académica

Implementar y comparar al menos dos algoritmos según lo que pida el profesor:

- bubble sort;
- insertion sort;
- selection sort;
- merge sort;
- quicksort.

No es necesario que la versión lenta sea la utilizada permanentemente en producción.

Puede existir:

```text
academic_sort/
```

y medirse con distintos tamaños.

---

# 14. Búsqueda — Semana 11

## 14.1. Búsqueda lineal

Aplicaciones:

- buscar arma por nombre en inventario;
- buscar pasivo;
- verificar item equipado.

Complejidad:

```text
O(n)
```

## 14.2. Búsqueda binaria

Crear un catálogo ordenado por ID o nombre:

```text
weapons_catalog_sorted
```

Luego realizar binary search.

Esto permite comparar:

```text
Linear Search
vs
Binary Search
```

con:

```text
10
100
1,000
10,000
```

registros sintéticos para la experimentación.

---

# 15. Grafos — Semana 12

El mapa/progresión puede modelarse como grafo.

## 15.1. Nodos

Ejemplo:

```text
Colonia
Parqueo
Tienda
Callejón
Fábrica Salva Cola
Oficina CIO
```

## 15.2. Aristas

```text
Colonia ↔ Parqueo
Colonia ↔ Tienda
Parqueo ↔ Callejón
Callejón ↔ Fábrica
Fábrica ↔ Oficina CIO
```

Representación:

```text
adjacency_list = {
  "colonia": ["parqueo", "tienda"],
  "parqueo": ["colonia", "callejon"],
  ...
}
```

La lista de adyacencia es preferible para este proyecto porque el mapa probablemente sea disperso.

---

# 16. BFS y DFS — Semana 13

## 16.1. BFS

Uso:

- encontrar la ruta con menor cantidad de zonas;
- buscar el nodo más cercano con un pickup especial;
- determinar ruta mínima hacia la Oficina del CIO.

## 16.2. DFS

Uso:

- explorar todas las zonas conectadas;
- validar que no existan zonas inaccesibles;
- descubrir áreas.

## 16.3. Aplicación académica y jugable

No es obligatorio que el jugador vea “BFS” en pantalla.

Debe existir una función que realmente se use para:

```text
map navigation
o
validación de progresión
```

---

# 17. Árboles — Semana 14

Uso recomendado: **árbol de desbloqueos / mejoras**.

Ejemplo:

```text
Escopeta
├── Nivel 2
│   ├── Más daño
│   └── Menor cooldown
└── Nivel 3
    ├── Más proyectiles
    └── Mayor penetración
```

O un árbol global:

```text
Inicio
├── Armas
│   ├── Escopeta
│   ├── Taser
│   └── Machete
└── Pasivos
    ├── Chaleco
    └── Botas
```

Puede convertirse en un sistema de desbloqueo persistente o una visualización académica.

---

# 18. Diccionarios / tablas hash — Semana 15

Uso natural:

```text
world_state
enemy_registry
weapon_registry
achievement_flags
```

Ejemplo:

```gdscript
var enemy_registry = {
    "borracho_basico": EnemyBasicData,
    "maton": EnemyMediumData,
    "cio": BossData
}
```

Acceso:

```text
enemy_registry["maton"]
```

en lugar de recorrer una lista completa para encontrarlo.

---

# 19. Experimentación y métricas — Semana 16

El syllabus exige medir:

- tiempo;
- número de operaciones;
- uso de memoria;
- comportamiento con distintos tamaños.

## 19.1. Experimentos recomendados

### Experimento A
Búsqueda lineal vs binaria.

### Experimento B
Algoritmos de ordenamiento.

### Experimento C
Cola de eventos vs revisar todos los eventos futuros en cada frame.

### Experimento D
BFS/DFS con distintos tamaños de grafo.

## 19.2. Tamaños

Ejemplo:

```text
n = 10
n = 100
n = 1,000
n = 10,000
```

## 19.3. Entregable

```text
docs/metrics/performance_results.csv
docs/metrics/performance_report.md
```

Debe incluir:

```text
algoritmo
n
tiempo
operaciones
memoria estimada
complejidad esperada
comportamiento observado
```

---

# 20. División oficial del equipo

---

# 21. Guillermo Córdova — Godot / Gameplay & Engine Lead

## Responsabilidad

Guillermo ya tiene experiencia práctica con el game engine y ya construyó un avance con:

- sprites;
- animación;
- movimiento;
- disparo;
- eliminación de enemigos.

Por lo tanto, **no debe abandonar ese trabajo para rehacer algoritmos académicos separados**.

Su función es ser el dueño del runtime de Godot.

## Subsistemas bajo su propiedad

```text
Player scene
Player movement
AnimationTree / AnimatedSprite
Collision layers
Camera
Weapon execution
Projectile integration
Enemy hit feedback
Game scene
Scene transitions
Godot project settings
```

## Trabajo conjunto

Trabaja principalmente con:

```text
René → enemigos / spawns
Carlos → contratos / integración
```

## Entregables

### Inmediatos
- estabilizar player scene;
- documentar input map;
- normalizar layers/masks;
- confirmar señal de daño;
- confirmar señal de muerte.

### Después
- integrar nuevas armas;
- integrar jefe;
- efectos;
- polish.

## Lo que no debe hacer solo

No debe convertirse en:

```text
programador de todas las mecánicas
+
animador
+
integrador
+
tester
+
arquitecto
```

Eso crearía un cuello de botella.

---

# 22. René Serrano — Enemy & Wave Systems / Gameplay Integration

René se pega al trabajo de Guillermo, pero con propiedad propia.

## Responsabilidad principal

Todo lo que “entra al mapa y amenaza al jugador”.

## Subsistemas

```text
EnemyBase
Enemy AI
Enemy movement
Enemy damage
Enemy death
Spawn positions
SpawnQueue
WaveManager
MiniBoss
Boss integration
Enemy difficulty scaling
```

## Checkpoint 2

René debe ser dueño principal de:

```text
cola de eventos de spawn
```

con Javier como apoyo algorítmico.

## Contrato con Guillermo

René no modifica el controller del jugador salvo acuerdo.

Guillermo no reescribe el WaveManager.

Se comunican por señales:

```text
enemy_died
player_hit
boss_spawned
boss_died
```

---

# 23. Javier Guzmán — Algorithms & Gameplay Systems Lead

Javier debe concentrarse en las estructuras del curso y convertirlas en sistemas reales del juego.

## Propiedad

```text
ActionHistoryStack
SpawnQueue logic
Recursive Taser
Sorting algorithms
Search algorithms
Graph representation
BFS
DFS
```

## Primera prioridad

Checkpoint 2:

1. Stack.
2. Queue API.
3. Recursive Taser.
4. Tests.

## Segunda prioridad

Checkpoint 3:

1. Graph.
2. BFS.
3. DFS.
4. Integración con mapa.

## Filosofía

Javier no debe escribir algoritmos aislados que nunca se llamen desde Godot.

Cada algoritmo debe responder:

> ¿Qué problema del juego resuelve?

---

# 24. Carlos Valencia — Architecture, Data & Integration Lead

Carlos debe funcionar como integrador técnico y programador de sistemas centrales.

## Propiedad

```text
Project architecture
Inventory
XP
Leveling
Upgrade selection
Game state
World state
Item data
Weapon/passive data
Integration contracts
Git workflow
Checkpoint traceability
Technical defense
```

## Programación principal

### Ahora
- inventory system en Godot;
- XP;
- level up;
- upgrade choices;
- signals;
- event bus.

### Después
- search integration;
- dictionary state;
- performance instrumentation;
- final integration.

## Rol adicional

Carlos debe mantener:

```text
docs/CHECKPOINT_TRACEABILITY.md
```

para que cada estructura de datos tenga:

```text
requisito
archivo
función
uso en juego
complejidad
evidencia
responsable
```

Esto será extremadamente útil para la defensa.

---

# 25. Roberto Villacorta — Product, QA, Game Data & Evidence Lead

Roberto puede programar menos que Carlos/Javier/Guillermo/René sin convertirse en un miembro secundario.

Su rol debe ser concreto y crítico.

## Responsabilidades

```text
Product backlog
Game balance
Data tables
Enemy parameters
Weapon parameters
Test cases
Manual QA
Bug reproduction
Documentation
Checkpoint evidence
Screenshots/videos
Performance data collection
Presentation support
```

## Tarea urgente por créditos de IA

Como sus créditos están próximos a agotarse, debe usarlos **ahora** para producir la superestructura reusable del proyecto.

No debe pedir:

> “Hazme el juego completo.”

Debe pedir entregables de arquitectura que el equipo pueda reutilizar durante todo el semestre.

---

# 26. Prompt maestro que Roberto debe ejecutar cuanto antes

Copiar y pegar este prompt en su herramienta de IA, adjuntando:

- repositorio actual de Godot;
- Checkpoint 1;
- syllabus;
- este plan maestro.

```text
Actúa como arquitecto senior de software y Godot 4 para un proyecto universitario
de Estructura de Datos y Algoritmos.

PROYECTO:
“Want a Soda? Amado y peligroso”, juego 2D top-down inspirado en el loop de
supervivencia por oleadas de Vampire Survivors.

ESTADO ACTUAL:
- Ya existe un proyecto preliminar en Godot.
- Ya existen sprites y animaciones.
- El jugador ya puede moverse.
- Existe un avance de disparo y eliminación de enemigos.
- NO quiero que reescribas funcionalidad existente sin primero inspeccionarla.
- Debemos preservar lo que funciona.

REQUISITOS ACADÉMICOS OBLIGATORIOS:
- listas para inventario;
- pilas para historial/retroceso;
- colas para eventos/spawns;
- recursividad aplicada al juego;
- ordenamiento;
- búsqueda lineal y binaria;
- grafos;
- BFS y DFS;
- árboles;
- diccionarios/hash;
- mediciones de rendimiento y análisis de complejidad.

MECÁNICAS:
- protagonista: Amado Neftalí;
- arma inicial: Escopeta;
- máximo 5 armas;
- máximo 5 pasivos;
- enemigos básicos, medianos, mini boss y boss;
- boss final: CIO de Salva Cola;
- XP por enemigos;
- level ups;
- menú de upgrades;
- partida cronometrada;
- Godot 4 / GDScript.

TU PRIMERA TAREA NO ES PROGRAMAR TODO.

Primero inspecciona el repositorio y produce:

1. PROJECT_ARCHITECTURE.md
   - estructura actual;
   - problemas;
   - arquitectura objetivo;
   - qué archivos existentes deben conservarse;
   - dependencias;
   - autoloads sugeridos;
   - scene tree;
   - signals.

2. INTERFACES.md
   Para cada sistema:
   - responsabilidad;
   - inputs;
   - outputs;
   - signals;
   - métodos públicos;
   - archivos que puede modificar;
   - archivos que NO debe modificar.

3. TASK_BREAKDOWN.md
   Divide el trabajo en tickets pequeños de 1 a 4 horas.
   Incluye dependencia y criterio de aceptación.

4. CHECKPOINT_TRACEABILITY.md
   Mapea cada requisito del syllabus a:
   - estructura de datos;
   - mecánica del juego;
   - archivo;
   - función;
   - evidencia;
   - complejidad.

5. TEST_PLAN.md
   Incluye:
   - smoke tests;
   - gameplay tests;
   - inventario;
   - XP;
   - waves;
   - bosses;
   - stack;
   - queue;
   - recursion;
   - graph;
   - BFS/DFS;
   - performance.

6. RISK_REGISTER.md
   Prioriza:
   - integration conflicts;
   - scope creep;
   - duplicated systems;
   - AI-generated incompatible code;
   - performance;
   - Godot scene dependencies.

7. DATA_SCHEMA.md
   Define:
   - WeaponDefinition;
   - PassiveDefinition;
   - EnemyDefinition;
   - WaveEvent;
   - PlayerState;
   - WorldState.

REGLAS:
- No crear un único God script gigante.
- No reescribir el player sin justificación.
- No agregar frameworks innecesarios.
- Mantener el proyecto entendible para estudiantes.
- Preferir composición, signals y componentes simples.
- No generar cientos de archivos.
- Cada propuesta debe explicar qué problema resuelve.
- Cada algoritmo académico debe estar integrado a una mecánica real.
- Señala cualquier contradicción entre los documentos antes de decidir.
- Al final, propone un orden exacto de implementación de máximo 20 pasos.
```

## Resultado esperado

Roberto debe entregar esos documentos al equipo.

Después:

```text
Carlos revisa arquitectura.
Guillermo valida compatibilidad con Godot existente.
Javier valida estructuras de datos.
René valida Wave/Enemy System.
```

Solo después se aprueba la superestructura.

---

# 27. Cómo deben usar IA los cinco miembros

La IA no debe ser usada como cinco programadores independientes que generan cinco versiones incompatibles.

## 27.1. Mala práctica

```text
Carlos: “haz un inventario”
Javier: “haz el sistema de inventario”
Guillermo: “haz un inventario en Godot”
René: “haz un inventario”
```

Resultado:

```text
4 implementaciones distintas.
```

## 27.2. Buena práctica

Existe un ticket:

```text
WAS-021 Implement InventorySystem
Owner: Carlos
Interface approved: yes
Files allowed:
  scripts/systems/inventory_system.gd
  tests/...
```

Solo Carlos usa IA para esa implementación.

Los demás consumen la interfaz.

---

# 28. Regla de prompts

Cada prompt de programación debe incluir:

```text
Contexto
Objetivo
Archivos permitidos
Archivos prohibidos
Interfaces existentes
Criterios de aceptación
Pruebas requeridas
Qué no debe cambiar
```

Ejemplo:

```text
Implementa SpawnQueue en:
scripts/systems/spawn_queue.gd

NO modifiques:
player_controller.gd
game_manager.gd
enemy_base.gd

API requerida:
enqueue(event)
dequeue()
peek()
is_empty()

WaveEvent:
time
enemy_id
quantity

Criterios:
- FIFO;
- no crashes;
- demo con 5 eventos;
- comentarios mínimos;
- explicar complejidad.
```

---

# 29. Git workflow

## 29.1. Rama estable

```text
main
```

Debe estar ejecutable.

## 29.2. Features

Ejemplos:

```text
feature/player-combat
feature/spawn-queue
feature/wave-manager
feature/xp-leveling
feature/inventory-godot
feature/recursive-taser
feature/graph-map
feature/bfs-dfs
feature/unlock-tree
feature/world-state
```

## 29.3. Regla

Nadie debe desarrollar directamente en `main`.

## 29.4. Pull Request mínimo

Cada PR debe decir:

```text
Qué cambia
Por qué
Cómo probarlo
Qué archivos toca
Qué no toca
Captura/video si aplica
Checklist
```

---

# 30. Definición de “Done”

Una tarea no está terminada cuando “el código existe”.

Está terminada cuando:

- corre desde un clone limpio;
- no produce errores de parser;
- no rompe la escena principal;
- cumple el criterio de aceptación;
- tiene prueba manual;
- tiene evidencia;
- tiene dueño;
- está integrada;
- otro miembro la revisó.

---

# 31. Plan inmediato: próximas 72 horas

## Bloque 1 — Congelar baseline

**Responsables:** Guillermo + Carlos.

1. Crear branch/tag del estado actual.
2. Confirmar que corre.
3. Grabar video de 30–60 segundos.
4. Documentar:
   - escena inicial;
   - inputs;
   - player scene;
   - enemy scene;
   - scripts existentes.

Resultado:

```text
BASELINE_GODOT.md
```

## Bloque 2 — Superestructura IA

**Responsable:** Roberto.

Ejecutar prompt maestro.

Resultado:

```text
PROJECT_ARCHITECTURE.md
INTERFACES.md
TASK_BREAKDOWN.md
CHECKPOINT_TRACEABILITY.md
TEST_PLAN.md
RISK_REGISTER.md
DATA_SCHEMA.md
```

## Bloque 3 — Revisión

**Responsables:** todos.

Reunión de máximo 45 minutos.

Preguntas:

```text
¿Qué ya existe?
¿Qué se conserva?
¿Qué se cambia?
¿Quién es dueño de cada sistema?
¿Cuáles son las interfaces?
¿Qué entra en Checkpoint 2?
```

## Bloque 4 — Tickets de Checkpoint 2

Asignar:

```text
Stack → Javier + Carlos
Queue → René + Javier
Recursive Taser → Javier + Guillermo
Integration → Carlos
QA/Evidence → Roberto
```

---

# 32. Sprint actual: 15–20 de septiembre

El curso está en la etapa de **colas / eventos pendientes**.

Objetivo interno:

> Terminar una versión funcional del WaveManager con una Queue real.

## Guillermo
- baseline;
- contratos de Enemy y Player;
- corregir bloqueos de escena.

## René
- WaveManager;
- spawn points;
- EnemySpawner.

## Javier
- Queue;
- tests FIFO.

## Carlos
- GameManager;
- EventBus;
- integración.

## Roberto
- arquitectura;
- backlog;
- test plan.

---

# 33. Sprint: 21–27 de septiembre

Tema académico: **recursividad**.

Objetivo:

> Taser recursivo integrado + stack funcional.

## Javier
- Recursive Taser.
- caso base.
- visited list.
- test de 0, 1, 3 y N saltos.

## Guillermo
- visual del Taser.
- integración con colisiones.

## René
- enemigos válidos para chain.
- grupos/tags.

## Carlos
- ActionHistoryStack.
- snapshots de inventario.

## Roberto
- evidencias.
- tabla de pruebas.
- documento del algoritmo.

---

# 34. Sprint: 28 de septiembre–4 de octubre

Objetivo:

> congelar Checkpoint 2.

Checklist:

- Stack integrado.
- Queue integrada.
- Recursividad integrada.
- juego abre.
- jugador se mueve.
- enemigos spawnean.
- combate funciona.
- no errores críticos.
- diagramas.
- pseudocódigo actualizado.
- capturas.
- prueba.

No agregar features grandes después del congelamiento.

---

# 35. Semana 5–9 de octubre — Checkpoint 2 + ordenamiento

Después de entregar:

- crear tag:

```text
checkpoint-2
```

Luego trabajar ranking/ordenamiento.

---

# 36. Octubre: búsqueda y preparación de grafos

Después de la Semana Key:

## Carlos
Search integration.

## Javier
Linear/Binary Search.

## Guillermo/René
estabilizar loop.

## Roberto
dataset sintético y métricas.

---

# 37. Finales de octubre: mapa como grafo

Construir primero la representación de datos.

No hacer un editor visual complejo.

```text
MapGraph
add_node()
add_edge()
neighbors()
```

Luego conectar a UI/mapa.

---

# 38. Noviembre: Checkpoint 3

Debe demostrar:

```text
Graph
BFS
DFS
Tree
Dictionary
```

## Javier
Graph/BFS/DFS.

## Carlos
WorldState Dictionary.

## Roberto
Tree data + documentación.

## Guillermo/René
visualización e integración.

---

# 39. Árbol de misiones/desbloqueos

Responsabilidad combinada:

```text
Roberto → diseño lógico
Carlos → datos
Javier → recorrido
Guillermo → UI si se visualiza
```

---

# 40. Últimas dos semanas

Prioridad:

1. bugs;
2. rendimiento;
3. evidencia;
4. balance;
5. presentación;
6. polish.

No agregar sistemas grandes.

---

# 41. Matriz RACI

Leyenda:

```text
R = Responsible
A = Accountable
C = Consulted
I = Informed
```

| Sistema | Guillermo | René | Javier | Carlos | Roberto |
|---|---:|---:|---:|---:|---:|
| Godot project structure | A/R | C | I | C | I |
| Player movement | A/R | I | I | C | I |
| Animation | A/R | I | I | I | I |
| Combat runtime | A/R | C | C | C | I |
| Enemy AI | C | A/R | C | I | I |
| Waves | C | A/R | R | C | I |
| Queue | I | R | A/R | C | C |
| Stack | I | I | A/R | R | C |
| Recursive Taser | R | C | A/R | C | I |
| Inventory | C | I | C | A/R | C |
| XP/Level up | C | I | C | A/R | C |
| Balance | C | C | C | A | R |
| Sorting | I | I | A/R | C | C |
| Search | I | I | R | A/R | C |
| Graph | C | C | A/R | C | R |
| BFS/DFS | I | I | A/R | C | C |
| Unlock Tree | C | I | C | A | R |
| World Dictionary | I | I | C | A/R | C |
| Performance tests | C | C | R | A | R |
| QA | C | C | C | A | R |
| Documentation | C | C | C | A | R |
| Final integration | R | R | C | A/R | C |
| Technical defense | C | C | R | A/R | R |

---

# 42. Backlog inicial por épicas

## EPIC 0 — Baseline

- WAS-001 Run clean Godot baseline.
- WAS-002 Document scene tree.
- WAS-003 Define input map.
- WAS-004 Define collision layers.
- WAS-005 Create EventBus.
- WAS-006 Define game states.

## EPIC 1 — Player

- WAS-010 Player movement.
- WAS-011 Health.
- WAS-012 Damage.
- WAS-013 Death.
- WAS-014 Animation.
- WAS-015 Weapon mount.

## EPIC 2 — Enemies

- WAS-020 EnemyBase.
- WAS-021 Chase.
- WAS-022 Damage.
- WAS-023 Death.
- WAS-024 XP drop.
- WAS-025 Enemy registry.

## EPIC 3 — Waves

- WAS-030 WaveEvent.
- WAS-031 SpawnQueue.
- WAS-032 EnemySpawner.
- WAS-033 WaveManager.
- WAS-034 Difficulty curve.
- WAS-035 Mini boss event.
- WAS-036 Final boss event.

## EPIC 4 — Progression

- WAS-040 XP System.
- WAS-041 Level formula.
- WAS-042 Level Up UI.
- WAS-043 Upgrade candidates.
- WAS-044 Inventory limits.
- WAS-045 Passive effects.

## EPIC 5 — Checkpoint 2

- WAS-050 ActionHistoryStack.
- WAS-051 Undo demo.
- WAS-052 Queue tests.
- WAS-053 Recursive Taser.
- WAS-054 Checkpoint diagrams.
- WAS-055 Checkpoint evidence.

## EPIC 6 — Algorithms

- WAS-060 Sort by distance.
- WAS-061 Compare sorting methods.
- WAS-062 Linear search.
- WAS-063 Binary search.
- WAS-064 Benchmark.

## EPIC 7 — Graph

- WAS-070 Graph model.
- WAS-071 Adjacency list.
- WAS-072 BFS.
- WAS-073 DFS.
- WAS-074 Map integration.

## EPIC 8 — Tree/State

- WAS-080 Unlock Tree.
- WAS-081 Traverse Tree.
- WAS-082 WorldState.
- WAS-083 State flags.
- WAS-084 Dictionary benchmark.

## EPIC 9 — Final

- WAS-090 Profiling.
- WAS-091 Balance.
- WAS-092 QA.
- WAS-093 Final metrics.
- WAS-094 Technical defense.
- WAS-095 Export/build.
- WAS-096 Final video.

---

# 43. Primer vertical slice

Antes de desarrollar múltiples armas o mapas, cerrar:

```text
Colonia
+
Amado
+
Escopeta
+
1 enemigo
+
Spawn
+
Daño
+
Muerte
+
XP
+
Level up
+
Game over
+
Victory timer
```

Si eso funciona, el proyecto tiene columna vertebral.

---

# 44. Contratos mínimos entre sistemas

## Enemy

Debe exponer:

```text
take_damage(amount)
die()
```

y señales:

```text
died
```

## Player

Debe exponer:

```text
take_damage(amount)
heal(amount)
```

## Inventory

```text
add_weapon()
add_passive()
upgrade_item()
can_add_weapon()
can_add_passive()
```

## XP

```text
add_xp(amount)
xp_to_next_level()
```

## WaveManager

```text
start()
pause()
resume()
update_elapsed_time()
```

## SpawnQueue

```text
enqueue()
dequeue()
peek()
is_empty()
```

---

# 45. Datos antes que hardcode

Evitar:

```gdscript
if weapon == "Taser":
    damage = 13
elif weapon == "Escopeta":
    damage = 20
```

Preferir recursos/configuración:

```text
WeaponData:
id
damage
cooldown
range
level
```

Esto facilita que Roberto balancee sin reescribir lógica.

---

# 46. Balance inicial

No buscar balance perfecto.

Crear una hoja simple:

| Item | Damage | Cooldown | Range | Effect |
|---|---:|---:|---:|---|
| Escopeta | Base | Medio | Medio | cono/proyectiles |
| Taser | Medio | Alto | Medio | chain |
| Machete | Alto | Medio | Corto | melee |
| Garrafón | Bajo/medio | Medio | Área | splash |
| Caña Rica | Por definir | Por definir | Por definir | por definir |

Para enemigos:

| Tipo | HP | Damage | Speed | XP |
|---|---:|---:|---:|---:|
| Básico | bajo | bajo | medio | 1 |
| Mediano | medio | medio | medio | 5 |
| Mini boss | alto | alto | bajo/medio | 20 |
| CIO | muy alto | alto | especial | boss |

La primera versión solo necesita sentirse jugable.

---

# 47. QA de Roberto

Roberto debe crear casos de prueba numerados.

Ejemplo:

```text
QA-001
Given: inventario con 4 armas
When: se agrega Escopeta
Then: total armas = 5

QA-002
Given: inventario con 5 armas
When: se intenta agregar Taser
Then:
- operación rechazada;
- inventario sigue con 5;
- UI no queda inconsistente.
```

Otros:

```text
QA-010 player dies at 0 HP
QA-011 XP does not level twice incorrectly
QA-012 queue respects FIFO
QA-013 boss only spawns once
QA-014 Taser does not hit same enemy twice
QA-015 inventory never exceeds limits
QA-016 restart resets run
```

---

# 48. Integración continua manual

Antes de merge:

```text
Open project
Run main scene
Move
Attack
Kill enemy
Pick XP
Level up
Pause
Resume
Die
Restart
```

Cuando existan bosses:

```text
spawn mini boss
kill mini boss
spawn CIO
kill CIO
victory
```

---

# 49. Reunión semanal de 20 minutos

Formato:

```text
1. ¿Qué terminé?
2. ¿Qué voy a terminar?
3. ¿Qué bloqueo tengo?
4. ¿Qué interfaz necesito?
5. ¿Qué PR está listo?
```

No usar la reunión para programar juntos durante dos horas.

---

# 50. Regla de integración

Un miembro no debe esperar dos semanas para entregar una feature enorme.

Preferir:

```text
PR 1 Queue structure
PR 2 WaveEvent
PR 3 EnemySpawner
PR 4 WaveManager integration
```

a:

```text
PR gigante “terminé todas las waves”
```

---

# 51. Filosofía de propiedad

Cada módulo tiene:

```text
Owner
Reviewer
Public API
Acceptance criteria
```

No significa que solo una persona pueda ayudar.

Significa que existe alguien que responde:

> “Sí, este sistema está listo.”

---

# 52. Filosofía de IA

La IA debe utilizarse en cinco fases:

## 1. Inspección

```text
Lee el código actual.
Explica cómo funciona.
No cambies nada.
```

## 2. Diseño

```text
Propón interfaz.
Propón archivos.
Explica tradeoffs.
```

## 3. Implementación

```text
Implementa un ticket.
```

## 4. Revisión

```text
Revisa diff.
Busca bugs.
No reescribas por estilo.
```

## 5. Pruebas

```text
Genera casos.
Simula edge cases.
```

Nunca saltar directamente a:

```text
“Construye todo el juego.”
```

---

# 53. Política de código generado por IA

Todo código generado debe poder explicarse.

Cada owner debe saber responder:

```text
¿Qué estructura usa?
¿Por qué?
¿Cuál es la complejidad?
¿Qué entra?
¿Qué sale?
¿Qué pasa si está vacío?
¿Qué edge case existe?
```

Esto es indispensable porque la entrega final incluye defensa técnica.

---

# 54. Integridad académica

El syllabus prohíbe explícitamente usar IA durante evaluaciones salvo autorización del profesor y también prohíbe el plagio.

Por lo tanto:

- usar IA para apoyar el desarrollo del proyecto fuera de evaluaciones debe hacerse con criterio y entendimiento;
- durante controles/exámenes, respetar exactamente la autorización del profesor;
- no presentar código que ningún integrante pueda explicar;
- conservar historial de Git para demostrar el proceso;
- documentar decisiones importantes.

---

# 55. Documento de trazabilidad obligatorio

Crear:

```text
docs/CHECKPOINT_TRACEABILITY.md
```

Formato:

| Requisito | Mecánica | Estructura | Archivo | Complejidad | Evidencia | Owner |
|---|---|---|---|---|---|---|
| Inventario | 5 armas/5 pasivos | Array/List | inventory_system.gd | O(n) búsqueda | captura | Carlos |
| Historial | Undo | Stack | action_history_stack.gd | O(1) push/pop | demo | Javier |
| Spawns | Wave events | Queue | spawn_queue.gd | O(1) dequeue | video | René/Javier |
| Taser | Chain | Recursion | recursive_taser.gd | O(k) | video | Javier |
| Targeting | Prioridad | Sort | ranking_sort.gd | según algoritmo | benchmark | Javier |
| Search | Catalog | Binary Search | search_system.gd | O(log n) | benchmark | Carlos/Javier |
| Map | Zones | Graph | map_graph.gd | — | diagram | Javier |
| Route | Zone path | BFS | graph_search.gd | O(V+E) | demo | Javier |
| Explore | Zone traversal | DFS | graph_search.gd | O(V+E) | demo | Javier |
| Unlocks | Upgrades | Tree | unlock_tree.gd | — | screenshot | Carlos/Roberto |
| State | World flags | Dictionary | world_state.gd | avg O(1) | demo | Carlos |

---

# 56. Evidencia por checkpoint

Cada checkpoint debe tener su carpeta:

```text
docs/checkpoints/checkpoint1/
docs/checkpoints/checkpoint2/
docs/checkpoints/checkpoint3/
docs/checkpoints/final/
```

Dentro:

```text
README.md
diagrams/
screenshots/
complexity/
pseudocode/
demo_video_link.txt
```

---

# 57. Checkpoint 2 — definición exacta de salida

No basta con que existan tres archivos.

Debe poder demostrarse:

## Pilas
- push;
- pop;
- LIFO;
- estado antes;
- estado después.

## Colas
- enqueue;
- dequeue;
- FIFO;
- eventos de spawn.

## Recursividad
- caso base;
- llamada recursiva;
- límite;
- demo visual.

---

# 58. Checkpoint 3 — definición exacta de salida

## Grafo
- nodos;
- aristas;
- representación.

## BFS
- cola;
- visited;
- resultado.

## DFS
- stack/recursion;
- visited;
- resultado.

## Árbol
- raíz;
- hijos;
- recorrido.

## Diccionario
- key/value;
- lookup;
- actualización.

---

# 59. Defensa final

Cada integrante debe dominar su módulo.

## Guillermo debe poder explicar
- scene tree;
- animación;
- colisiones;
- ciclo de frame;
- integración.

## René
- enemy lifecycle;
- queue;
- spawn;
- waves.

## Javier
- stack;
- queue;
- recursion;
- sort;
- search;
- graph;
- BFS/DFS.

## Carlos
- arquitectura;
- inventory;
- XP;
- state;
- integration;
- complejidad;
- tradeoffs.

## Roberto
- QA;
- datos;
- balance;
- pruebas;
- métricas;
- trazabilidad.

---

# 60. Demo final ideal

La demo debe estar ensayada.

Orden:

```text
1. Abrir juego.
2. Iniciar Colonia.
3. Mostrar movimiento.
4. Mostrar spawn.
5. Matar enemigos.
6. Recoger XP.
7. Subir nivel.
8. Mostrar inventario.
9. Mostrar Taser recursivo.
10. Mostrar mini boss.
11. Mostrar boss.
12. Victoria.
13. Abrir brevemente documentación técnica.
14. Mostrar estructura de datos.
15. Mostrar gráficas/métricas.
```

No navegar 15 minutos por carpetas mientras el profesor espera.

---

# 61. Prioridades de riesgo

## Riesgo 1 — Guillermo se vuelve cuello de botella

Mitigación:

- René controla enemigos/waves.
- Carlos/Javier sistemas desacoplados.
- contratos por signals.

## Riesgo 2 — IA genera código incompatible

Mitigación:

- un ticket;
- un owner;
- archivos permitidos;
- PR;
- revisión.

## Riesgo 3 — demasiado contenido

Mitigación:

- un mapa primero;
- pocas armas primero;
- boss simple.

## Riesgo 4 — estructuras académicas pegadas artificialmente

Mitigación:

- usar Queue para spawns;
- recursion para Taser;
- graph para mapa;
- tree para unlocks.

## Riesgo 5 — se pierde la versión que funciona

Mitigación:

- tags;
- main estable;
- branch;
- videos de baseline.

---

# 62. Qué debe hacer cada persona mañana

## Guillermo
1. Subir baseline estable.
2. Crear `BASELINE_GODOT.md`.
3. Documentar escenas y signals actuales.
4. No reescribir.

## René
1. Diseñar `WaveEvent`.
2. Diseñar EnemySpawner.
3. Coordinar con Javier Queue API.

## Javier
1. Crear `SpawnQueue`.
2. Crear pruebas FIFO.
3. Diseñar Recursive Taser.
4. Proponer ActionHistoryStack.

## Carlos
1. Crear estructura de GitHub.
2. Definir EventBus.
3. Definir RunState.
4. Comenzar InventorySystem Godot.
5. Crear Checkpoint Traceability.

## Roberto
1. Ejecutar prompt maestro.
2. Generar arquitectura.
3. Crear backlog.
4. Crear test plan.
5. Crear tabla de balance.
6. Registrar problemas encontrados.

---

# 63. Qué no debe hacer cada persona mañana

## Guillermo
No construir 4 mapas.

## René
No crear un sistema separado de jugador.

## Javier
No implementar BFS todavía.

## Carlos
No crear backend, base de datos o arquitectura innecesaria.

## Roberto
No gastar créditos pidiendo un juego entero generado automáticamente.

---

# 64. Prompt recomendado para Guillermo

```text
Analiza el proyecto Godot existente como gameplay engineer.

Tu prioridad es PRESERVAR:
- movimiento actual;
- animaciones;
- disparo;
- muerte de enemigos.

Primero documenta:
- player scene tree;
- scripts asociados;
- input map;
- collision layers;
- signals existentes;
- dependencias.

Después identifica el cambio mínimo necesario para que otros sistemas puedan
interactuar mediante signals.

No reescribas scripts completos salvo que exista un bug demostrable.
Devuelve un plan pequeño y diffs controlados.
```

---

# 65. Prompt recomendado para René

```text
Diseña un Enemy + Wave System para Godot 4.

Requisitos:
- EnemyBase reutilizable;
- EnemyDefinition configurable;
- EnemySpawner;
- WaveEvent;
- WaveManager;
- SpawnQueue FIFO;
- mini boss;
- final boss.

No modifiques PlayerController.
Comunicación por signals.
Cada componente debe tener una responsabilidad.
Incluye casos de prueba y edge cases.
```

---

# 66. Prompt recomendado para Javier

```text
Actúa como ingeniero de algoritmos dentro de un juego Godot.

Necesito implementar:
1. Stack de historial de inventario.
2. Queue FIFO para eventos de spawn.
3. Taser recursivo.

Para cada uno:
- define estructura;
- API;
- caso de uso;
- complejidad;
- edge cases;
- tests;
- integración con el juego.

No generes lógica visual que pertenezca al Player o a Enemy scenes.
```

---

# 67. Prompt recomendado para Carlos

```text
Actúa como integration engineer de un juego Godot universitario.

Diseña e implementa gradualmente:
- EventBus;
- RunState;
- InventorySystem;
- XPSystem;
- LevelUpSystem;
- WorldState.

Restricciones:
- 5 armas;
- 5 pasivos;
- Escopeta inicial;
- XP basado en enemigos;
- level up no depende directamente de kill count;
- signals;
- módulos desacoplados.

Produce interfaces antes de código.
No modifiques animaciones.
No dupliques Enemy/Wave systems.
```

---

# 68. Prompt recomendado para Roberto después de la arquitectura

```text
Actúa como QA lead y game data analyst.

A partir del proyecto:
1. crea test cases;
2. identifica edge cases;
3. propone valores iniciales de balance;
4. diseña una matriz de trazabilidad del syllabus;
5. identifica evidencia necesaria;
6. crea checklist por checkpoint;
7. crea plan para medir performance.

No reescribas la arquitectura.
No programes gameplay salvo scripts de prueba pequeños.
```

---

# 69. Herramientas de coordinación

Recomendación mínima:

```text
GitHub Issues
GitHub Projects
Pull Requests
Discord/WhatsApp para comunicación rápida
Documento de arquitectura dentro del repo
```

No separar decisiones críticas en chats que luego nadie encuentra.

---

# 70. GitHub Project — columnas

```text
BACKLOG
READY
IN PROGRESS
REVIEW
BLOCKED
DONE
```

Cada ticket debe tener:

```text
Owner
Priority
Checkpoint
Dependencies
Acceptance criteria
```

---

# 71. Labels

```text
godot
gameplay
algorithm
checkpoint-2
checkpoint-3
bug
qa
docs
performance
blocked
```

---

# 72. Prioridad

```text
P0 = bloquea el juego
P1 = checkpoint obligatorio
P2 = necesario para final
P3 = polish
P4 = stretch
```

---

# 73. Arquitectura mínima antes de meter contenido

El equipo no debe agregar 20 armas.

Primero cerrar:

```text
WeaponBase
EnemyBase
InventorySystem
WaveManager
GameManager
```

Después las variantes se vuelven datos/configuración.

---

# 74. Boss final

El CIO debe ser un enemigo especial, pero debe reutilizar componentes comunes.

Ejemplo:

```text
BossCIO extends EnemyBase
```

y agrega:

```text
phase system
special attack
boss health bar
```

No duplicar todo EnemyBase.

---

# 75. Mini boss

Debe ser usado para probar escalabilidad del Enemy system.

Si necesita código completamente separado, probablemente EnemyBase aún no está bien abstraído.

---

# 76. Regia Chola

Debe funcionar como pickup:

```text
Player enters Area2D
→ heal(amount)
→ pickup disappears
```

No ocupa espacio de las 5 armas / 5 pasivos.

Esto respeta el concepto del Checkpoint 1.

---

# 77. Level-up menu

Cuando se alcanza XP requerida:

```text
pause gameplay
generate 3 candidates
display choices
player selects
apply upgrade
resume
```

La generación de candidatos debe respetar:

```text
máximo 5 armas
máximo 5 pasivos
```

Si el inventario está lleno:

```text
solo upgrades de items existentes
```

---

# 78. Escopeta

Como arma inicial:

```text
inventory starts with Shotgun
```

No debe aparecer como elección inicial si ya está equipada, salvo como upgrade.

---

# 79. Taser

Debe ser el arma ideal para recursividad.

Niveles posibles:

```text
L1: 1 target
L2: 2 jumps
L3: 3 jumps
L4: +damage
L5: +range
```

---

# 80. Machete

Melee periódico:

```text
Area2D
short range
high damage
```

Sirve para probar otro tipo de WeaponBase.

---

# 81. Garrafón

Puede servir como projectile/area damage.

No necesita implementarse antes del Checkpoint 2 si Escopeta + Taser ya funcionan.

---

# 82. Pasivos

Ejemplo inicial de efectos:

```text
Botas → movement speed
Chaleco → damage reduction / armor
Rancheras → attack speed
Bufanda del FAS → max health o regen
Raptor → pickup radius / movement / otro efecto
```

Los valores finales deben ser decididos por balance, no por arquitectura.

---

# 83. Fórmula de XP

El documento propone:

```text
XP necesaria = 5 + 10(n - 1)
```

Debe implementarse en una sola función:

```text
xp_required_for_level(level)
```

No repetir la fórmula en UI, Player y GameManager.

---

# 84. Single Source of Truth

Cada dato importante debe tener un dueño.

Ejemplos:

```text
Player HP → PlayerStats
Current XP → XPSystem
Inventory → InventorySystem
Elapsed time → GameManager
Wave events → WaveManager
```

No tener copias diferentes del mismo valor.

---

# 85. Performance desde el inicio

No optimizar prematuramente, pero evitar:

```text
get_tree().get_nodes_in_group("enemies")
```

docenas de veces por frame sin necesidad.

Mantener referencias y medir antes de optimizar.

---

# 86. Escalabilidad de enemigos

Para el MVP:

```text
10–50 enemigos activos
```

Luego probar:

```text
100
200
500
```

y medir.

Esto puede alimentar el informe de experimentación.

---

# 87. Métricas del juego

Además de algoritmos:

```text
FPS
enemy count
projectile count
frame time
spawn processing time
```

Roberto puede registrar resultados.

---

# 88. Demo académica separada del gameplay

Puede existir un menú debug:

```text
F1: show queue
F2: show stack
F3: show world state
F4: graph debug
```

No es obligatorio para jugador final, pero facilita defensa.

---

# 89. Logging

Durante desarrollo:

```text
[WAVE]
[QUEUE]
[XP]
[LEVEL]
[INVENTORY]
[BOSS]
```

Ejemplo:

```text
[QUEUE] Dequeued event t=60 enemy=medium qty=4
```

Antes de export final, reducir logs.

---

# 90. Convenciones de nombre

Scripts:

```text
snake_case.gd
```

Clases:

```text
PascalCase
```

Variables:

```text
snake_case
```

IDs:

```text
shotgun
taser
machete
enemy_basic
enemy_medium
boss_cio
```

Evitar usar nombres visibles como IDs internos.

---

# 91. Documentación de funciones académicas

Funciones de estructuras de datos deben incluir docstring/comentario corto:

```text
Purpose
Input
Output
Complexity
```

No comentar cada línea.

---

# 92. Control de cambios conceptuales

Crear:

```text
docs/DESIGN_DECISIONS.md
```

Ejemplo:

```text
DD-001
Decision:
Partida MVP dura 5 minutos.

Reason:
Reduce scope y separa player level de stage duration.

Date:
...

Approved:
...
```

Esto evita volver a discutir la misma decisión.

---

# 93. Preguntas que el equipo debe resolver esta semana

1. ¿Godot 4.x exacto?
2. ¿Repositorio oficial?
3. ¿Escopeta auto-attack o input?
4. ¿Partida exactamente de 5 minutos?
5. ¿Nivel máximo 20 o 25?
6. ¿Un mapa en MVP?
7. ¿Cuándo aparece mini boss?
8. ¿Cuándo aparece CIO?
9. ¿Qué 3 armas entran primero?
10. ¿Qué 3 pasivos entran primero?

---

# 94. Recomendación de decisiones por defecto

Si no existe instrucción adicional del profesor:

```text
Godot 4.x
1 mapa MVP
5 minutos
nivel máximo 20
Escopeta inicial
Taser segunda arma
Machete tercera arma
mini boss minuto 3
CIO minuto 5
```

Estas decisiones pueden modificarse sin cambiar la arquitectura.

---

# 95. Criterios de éxito del proyecto

El proyecto se considera técnicamente exitoso si:

- la partida completa puede jugarse;
- no depende de ejecutar scripts separados;
- las estructuras del curso están realmente integradas;
- el repositorio es entendible;
- cada integrante puede explicar su parte;
- existe evidencia de complejidad;
- existen métricas;
- el juego se puede demostrar sin intervención manual del código.

---

# 96. Criterios de éxito del equipo

- nadie posee el 80% del código crítico;
- no existen sistemas duplicados;
- `main` permanece estable;
- cada checkpoint genera un tag;
- issues y PRs muestran contribuciones;
- las decisiones importantes están documentadas;
- los créditos de IA se gastan en activos reutilizables.

---

# 97. Orden técnico completo recomendado

1. Congelar baseline.
2. Documentar escenas.
3. Definir EventBus.
4. Definir RunState.
5. Normalizar EnemyBase.
6. Normalizar Player interfaces.
7. Implementar SpawnQueue.
8. Implementar EnemySpawner.
9. Implementar WaveManager.
10. Integrar XP.
11. Integrar Level Up.
12. Integrar Inventory.
13. Implementar Stack.
14. Implementar Taser recursivo.
15. Cerrar Checkpoint 2.
16. Implementar sorting.
17. Implementar search.
18. Implementar graph.
19. Implementar BFS/DFS.
20. Implementar unlock tree.
21. Implementar WorldState dictionary.
22. Medir performance.
23. Balance.
24. QA.
25. Final defense.

---

# 98. Conclusión operativa

La mejor manera de avanzar no es pedirle a cinco IAs distintas que construyan cinco partes enormes del juego.

La estrategia correcta es:

```text
Arquitectura común
        ↓
Interfaces
        ↓
Owners
        ↓
Tickets pequeños
        ↓
IA por ticket
        ↓
PR
        ↓
Review
        ↓
Integración
        ↓
Checkpoint
```

Guillermo debe mantener la continuidad del engine y del gameplay ya construido. René debe absorber enemigos, spawns y waves para que Guillermo no se convierta en cuello de botella. Javier debe ser el dueño de los algoritmos y estructuras que son el corazón académico de la materia. Carlos debe controlar arquitectura, datos, progresión e integración. Roberto debe usar inmediatamente sus créditos de IA para crear la superestructura, documentación, testing, balance y evidencia que evitará que el proyecto se desordene cuando crezca.

El objetivo inmediato no es tener “muchísimo código”.

El objetivo inmediato es tener **un repositorio organizado y una partida mínima que funcione de principio a fin**, sobre la cual cada nuevo tema del syllabus pueda agregarse sin rehacer el juego.

---

# 99. Checklist ejecutivo del equipo

- [ ] Baseline de Godot guardado.
- [ ] Repo oficial definido.
- [ ] `main` estable.
- [ ] Arquitectura documentada.
- [ ] Owners aprobados.
- [ ] EventBus definido.
- [ ] RunState definido.
- [ ] Queue creada.
- [ ] WaveManager integrado.
- [ ] Stack creado.
- [ ] Taser recursivo integrado.
- [ ] Checkpoint 2 preparado.
- [ ] Ordenamiento integrado.
- [ ] Búsqueda integrada.
- [ ] Graph integrado.
- [ ] BFS/DFS integrado.
- [ ] Tree integrado.
- [ ] WorldState integrado.
- [ ] Performance medido.
- [ ] QA completo.
- [ ] Demo ensayada.
- [ ] Defensa distribuida.

---

# 100. Fuente de verdad para continuar

A partir de este plan, cualquier cambio nuevo debe entrar por una de estas cuatro categorías:

```text
A. Gameplay
B. Requirement académico
C. Bug
D. Polish
```

Si una idea no pertenece a ninguna o no ayuda al checkpoint/final, se manda al backlog.

Ese criterio será el principal mecanismo para evitar scope creep.
