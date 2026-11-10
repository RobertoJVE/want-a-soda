# Árboles aplicados a Want a Soda

Fecha: 10 de noviembre de 2026. Estado: propuesta para discusión del equipo; las mecánicas descritas todavía no están implementadas.

## Recomendación

Implementar un árbol de objetivos de patrulla y un árbol binario de decisión para el Gordo Bolito. Ambos se pueden demostrar en la partida actual, reutilizando combate, monedas, XP, movimiento y sprites.

El árbol de mejoras es la alternativa más cercana a la progresión de un survival tipo Vampire Survivors. Requiere integrar desbloqueos con el menú y con Undo. El árbol de objetivos corresponde de forma más directa al apartado de misiones del enunciado.

Javier aclaró el 10 de noviembre que la aplicación debe ser equivalente dentro del juego en Godot/GDScript. El trabajo se plantea con ese criterio: conservar los conceptos y la demostración, adaptando el formato de consola del enunciado a gameplay y paneles visibles.

## Qué pide el avance

Fuente: enunciado «Exposición: árboles, árboles de decisión y dependencias» compartido por Javier el 10 de noviembre.

| Aspecto | Requisito del enunciado |
|---|---|
| Fecha y entrega | Miércoles 11 de noviembre de 2026, antes de clase; un envío por equipo en Canvas. Vale 10% de la nota final. |
| Exposición | 12 minutos de presentación y 3 de preguntas. Se detiene al llegar a los 12 minutos. |
| Diapositivas | Máximo 12, con portada, reparto de bloques, dibujos de ambos árboles, caso real y tabla de complejidades. La entrega final indica PDF, aunque la introducción también menciona WEB. |
| Código original solicitado | Un archivo `arboles.py`, ejecutable sin internet ni dependencias externas. Para este proyecto, el criterio aclarado por Javier es demostrar la equivalencia integrada en Godot/GDScript. |
| Árbol de misiones | Al menos 8 misiones y 3 niveles. Cada misión tiene nombre, hijos, estado de completada y un solo padre. |
| Operaciones | `agregar_hijo`, preorden recursivo con sangría, `altura`, `contar_hojas`, `misiones_disponibles` y `completar_mision`, rechazando misiones bloqueadas. |
| Árbol de decisión | Al menos 3 preguntas y 4 decisiones. Cada pregunta tiene dos hijos, sí y no; las hojas son acciones. `decidir(nodo, situacion)` recorre los nodos hasta una hoja. |
| Demo | Imprimir el árbol, su altura y hojas; completar dos misiones y mostrar desbloqueos; rechazar una bloqueada; probar tres situaciones que produzcan decisiones distintas. |
| Defensa | Cualquier integrante debe poder explicar cualquier bloque o línea de código, incluso con datos nuevos. |

Los seis bloques de la exposición, de dos minutos cada uno, son: conceptos de árbol; recorridos; caso real; decisiones; dependencias; complejidad. Hay que explicar raíz, padre, hijo, hermano, hoja, nivel y altura; árbol como grafo conexo sin ciclos; preorden, inorden y postorden; y la relación de preorden con DFS.

El caso real debe reservarse con Rafael Torres para evitar duplicados. Algunas opciones del enunciado son carpetas y archivos, organigramas, un menú de cajero, un torneo o decisiones de crédito. Si un ejemplo de dependencias tiene varios padres por nodo, corresponde a un grafo y debe explicarse esa diferencia.

La rúbrica distribuye 15 puntos en conceptos/recorridos, 20 en misiones/dependencias, 15 en decisiones, 20 en caso real/complejidad/presentación y 30 en exposición y defensa individuales. El enunciado organiza cuatro expositores; el repositorio lista cinco integrantes. El equipo debe definir el reparto y escribirlo en portada. Los bloques de recorridos y dependencias deben tener expositores distintos.

## Estado revisado del proyecto

La revisión corresponde a la rama `Javi`, commit `9a4b215b7549f5386a3c0502c3aaafd59738bc2b`, con `main` en `369e189101a8f0b32477bf453ceb4445561dec2a`. Es un análisis estático del código; no se ejecutaron pruebas de Godot durante esta revisión.

| Sistema | Estructura actual | Estado y relación con árboles |
|---|---|---|
| Oleadas | [SpawnQueue](../../scripts/algorithms/spawn_queue.gd), cola circular dinámica sobre un Array | Integrada en [WaveManager](../../generador_enemigos.gd). Los eventos se ejecutan en orden FIFO; no forman un árbol. |
| Undo de mejoras | [ActionHistoryStack](../../scripts/algorithms/action_history_stack.gd), pila LIFO sobre un Array | Guarda copias profundas de daño, recarga y velocidad, con límite de 64 snapshots. Integrada en el jugador. |
| Taser | [TaserRecursivo](../../scripts/gameplay/taser_recursivo.gd), arrays y diccionario de visitados | Cadena recursiva de enemigos cercanos, inicialmente 3 objetivos y límite duro de 8. Cada llamada sigue un solo objetivo siguiente; no hay un árbol de decisiones. |
| XP y mejoras | Variables numéricas, arrays de diccionarios y señales | El [jugador](../../jugador(amado_neftali).gd) acumula XP y el [menú](../../menu_nivel.gd) ofrece daño, recarga y velocidad. No hay dependencias entre mejoras. El inventario equipable sigue previsto. |
| Enemigo básico | Movimiento, vida, cooldown y condiciones directas | El [Gordo Bolito](../../enemigo(gordo_bolito).gd) persigue, ataca por contacto y muere. No almacena preguntas, hijos sí/no ni hojas de acción. |
| Estado de partida | [RunState](../../scripts/core/run_state.gd), GameManager, reloj y validación de resúmenes | Existen módulos y pruebas en `Javi`. Son una máquina de estados; GameManager no está conectado a la escena jugable. |
| Mapa | [Fixture de grafo](../data_examples/graph.fixture.json), diccionario de adyacencias | Seis zonas como datos de planificación. No hay implementación de BFS/DFS conectada al gameplay. |
| Misiones | [Fixture de misiones](../data_examples/missions.fixture.json), relaciones `parent_id` | Existe un árbol como datos; faltan el sistema de progreso, recorridos y desbloqueos en runtime. |

### El árbol que ya existe como datos

El fixture de misiones tiene una raíz, cinco misiones, cuatro niveles, dos hojas y altura de tres aristas:

```text
patrulla
├── recoger_5_monedas
│   └── visitar_tienda
│       └── derrotar_miniboss
└── visitar_parqueo
```

Cada nodo tiene como máximo dos hijos, por lo que la forma admite ramificación binaria. Sin embargo, no hay preguntas sí/no ni un consumidor que cargue y ejecute estas misiones. Contiene condiciones y recompensas, pero faltan tres misiones para alcanzar el mínimo de ocho.

La [biblia](../GAME_BIBLE.md), el [blueprint de algoritmos](../ALGORITHMS_BLUEPRINT.md) y el ticket C13 en [backlog.json](../backlog.json) ya prevén el sistema de misiones; C13 figura como `BACKLOG`. Su implementación prevista corresponde a Carlos, con revisión de Javier y contenido de Roberto.

Godot también organiza escenas mediante un árbol general de nodos. Esa jerarquía explica composición de escenas, pero no aporta por sí sola las decisiones o dependencias de gameplay requeridas. No se encontró `arboles.py` ni otra implementación Python en el checkout revisado.

## Opciones de implementación

La inspiración útil de Vampire Survivors es fortalecer el build mediante decisiones sencillas mientras se sobrevive. Su [descripción oficial](https://store.steampowered.com/app/1794680/Vampire_Survivors/) destaca supervivencia, mejoras y elecciones. Las propuestas siguientes son diseños para Want a Soda, no afirmaciones sobre las estructuras internas de Vampire Survivors.

| Opción | Aplicación temática | Viabilidad | Qué permite explicar |
|---|---|---|---|
| Objetivos de patrulla | Amado cumple deberes al derrotar bolitos, recoger centavos y prepararse para la noche. Completar un padre activa sus hijos. | Alta. Reutiliza acciones existentes; necesita eventos de progreso, estado y un panel pequeño. | Dependencias, raíz, hermanos, hojas, altura, preorden recursivo y bloqueo de objetivos. |
| Dependencias de mejoras | Mejoras superiores de Escopeta, recarga y Botas se ofrecen después de comprar su mejora padre. | Alta, con integración moderada. Reutiliza menú y efectos; requiere registrar nodos comprados y ampliar Undo. | Prerrequisitos con consecuencias inmediatas sobre el build. |
| Decisiones del enemigo | El Gordo Bolito se acerca, ataca, espera o retrocede según distancia, vida y cooldown. | Alta. Reutiliza movimiento, colisiones y arte; necesita evaluador y ejecución de las acciones. | Árbol binario, preguntas sí/no, hojas de acción y recorrido de un camino. |
| Selección de oleadas | Al terminar una oleada, preguntas sobre vida o nivel del jugador eligen la siguiente. | Media. Reutiliza FIFO, pero exige varias configuraciones y pruebas de balance. | Diferencia entre decidir con un árbol y ejecutar eventos con una cola. Es una alternativa menos directa al apartado de decisión de un enemigo/personaje. |

Las valoraciones son estimaciones de alcance, no tiempos medidos. La recomendación para este avance es objetivos de patrulla más decisiones del enemigo.

## Propuesta A: «Deberes del vigilante»

Este ejemplo tiene ocho nodos, cinco niveles y dos hojas. Permite demostrar los mínimos del enunciado con los cinco enemigos que genera la demo actual:

```text
Comenzar turno
├── Derrotar 1 bolito
│   └── Derrotar 3 bolitos
│       └── Derrotar 5 bolitos
└── Recoger 1 centavo
    └── Recoger 3 centavos
        └── Recoger 5 centavos
            └── Elegir una mejora
```

La raíz se completa al iniciar la partida. Los contadores son acumulados de esa partida: «Derrotar 3» significa tres bajas totales. Un objetivo solo se completa si su padre ya está completado. Al desbloquear un hijo se consulta también el progreso acumulado, para reconocer una condición que ya se cumplió.

Cada objetivo puede conceder una curación pequeña, una sola vez y sin superar la vida máxima. El progreso y las recompensas se reinician al comenzar otra partida. Los eventos repetidos no deben duplicar bajas, progreso ni recompensas.

Se necesitan notificaciones de muerte real del enemigo, moneda consumida y mejora elegida. Contar monedas recogidas debe usar la recolección, no deducirse del XP recibido. La limpieza administrativa de un enemigo tampoco debe contar como baja.

El panel muestra qué está bloqueado, disponible y completado. En el modo de demostración se puede intentar completar un descendiente bloqueado y mostrar el rechazo sin mutar su estado. Esta propuesta evita depender de zonas o mini jefes todavía pendientes.

## Propuesta B: «Bolito con instinto de supervivencia»

```mermaid
flowchart TD
    A{"¿Está a distancia de contacto?"}
    A -->|No| B["Acercarse a Amado"]
    A -->|Sí| C{"¿Tiene la mitad de vida o menos?"}
    C -->|Sí| D["Retroceder brevemente"]
    C -->|No| E{"¿Terminó el cooldown de ataque?"}
    E -->|Sí| F["Atacar"]
    E -->|No| G["Esperar"]
```

Tiene tres preguntas, cuatro hojas de acción y un máximo de tres preguntas por decisión. El enemigo actual tiene 30 HP y la Escopeta hace 15 de daño base: un impacto permite mostrar la rama de vida a la mitad. Retroceder debe durar un intervalo breve para evitar alternar acercamiento y retirada en cada frame.

Cada nodo interno guarda la condición y sus referencias a los hijos sí/no; cada hoja guarda una acción. El evaluador recorre esos enlaces y devuelve la acción. El controlador del enemigo aplica el movimiento o ataque elegido, respetando colisión y cooldown. Un dibujo acompañado de condiciones sueltas no demostraría una estructura de árbol ejecutable.

Tres situaciones mínimas para la demo: lejos de Amado, en contacto con poca vida y en contacto con vida suficiente/cooldown terminado. Producen acercarse, retroceder y atacar. Una cuarta situación con cooldown pendiente demuestra esperar.

## Alternativas de progresión y oleadas

Para el árbol de mejoras, la raíz puede representar el equipo inicial y tener tres ramas, cada una con tres niveles: daño, recarga y velocidad. Serían diez nodos contando la raíz. Comprar una mejora desbloquea el siguiente nivel de su rama; las ofertas se obtienen de los nodos disponibles. Al principio basta reutilizar los efectos actuales de estadísticas.

Undo guarda hoy solo daño, recarga y velocidad. Si se elige esta opción, debe restaurar también el conjunto de nodos comprados y, con ello, sus desbloqueos. Restaurar estadísticas dejando descendientes desbloqueados produciría un estado inconsistente.

Una evolución que exige simultáneamente un arma y un pasivo introduce dos prerrequisitos: es un grafo de dependencias. Para demostrar un árbol, mantener un padre por mejora. No se necesita un árbol binario de búsqueda; el árbol binario de decisión ya cubre la ramificación sí/no.

Para seleccionar oleadas, evaluar el árbol al cerrar una oleada y encolar después la configuración elegida. Debe conservarse el orden de los eventos pendientes y respetarse el presupuesto actual de cinco spawns por frame y 50 enemigos activos. Esta alternativa requiere más trabajo de contenido y balance que las dos propuestas recomendadas.

## Demostración y complejidad

Un panel académico pequeño puede imprimir el árbol real con sangría y estados, mostrar altura y hojas, y resaltar el camino evaluado por el enemigo junto con su acción. Los atajos de prueba deben identificarse como demostración. El juego normal debe consumir la misma estructura que se muestra.

| Operación conceptual | Coste que se debe demostrar |
|---|---|
| Recorrer todos los nodos de misiones | O(n) tiempo; una implementación recursiva usa O(h) de pila. |
| Calcular altura o contar hojas mediante recorrido completo | O(n) tiempo y O(h) de pila recursiva. |
| Evaluar el árbol de decisión | O(h) tiempo con preguntas de coste constante; en este ejemplo, como máximo tres preguntas. |
| Árbol degenerado | La altura puede crecer a O(n); seguir el único camino también pasa a O(n). |

En esta tabla `n` es el número de nodos y `h` la altura en aristas. Los niveles cuentan también la raíz. La explicación de O(h) expresa crecimiento; una ruta visita hasta `h + 1` nodos. La complejidad de agregar, buscar, completar o consultar disponibles debe justificarse según la implementación que finalmente se elija, incluyendo el trabajo de activar hijos o repartir recompensas.

El preorden recursivo sirve para mostrar las dependencias y su relación con DFS. Inorden tiene una definición natural para el árbol binario; no se debe aplicar al árbol general sin explicar una convención. Deben enseñarse también inorden y postorden con un ejemplo, aunque la lista de objetivos del juego use preorden.

## Límites y revisión del equipo

- La demo actual genera cinco enemigos, cada uno con una moneda de 1 XP: alcanza para una subida de nivel si se recogen las cinco. El árbol de mejoras necesita más oleadas o controles de demo visibles para mostrar varias compras.
- La derrota jugable todavía se informa por consola. Los objetivos de patrulla propuestos deben reiniciarse junto con la escena, sin depender de un GameManager que aún no está integrado.
- Para objetivos, revisar con Carlos el estado y las recompensas; Javier revisa estructura, recorridos y complejidad; Roberto revisa contenido y evidencia.
- René revisa cualquier cambio de decisiones o eventos del enemigo. Guillermo revisa la integración de escena, HUD y pausa. Estos son los responsables definidos en el proyecto, no asignaciones nuevas aprobadas.
- La elección final entre objetivos y mejoras sigue pendiente del equipo. Este documento no modifica gameplay, fixtures ni entregables ya presentados bajo `docs/checkpoints/`.

Antes de presentar, comprobar desbloqueos, rechazo sin mutación, recompensa única, reinicio limpio y al menos tres decisiones distintas. Ensayar la demo en otra computadora y cronometrar los seis bloques. Las pruebas de estructuras deben comprobar los mismos nodos que utiliza la partida.
