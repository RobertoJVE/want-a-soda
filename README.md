# Want a Soda? Amado y peligroso — Checkpoint 1

Estructura de Datos y Algoritmos Computacionales · Instituto Kriete de Ingeniería y Ciencias
Mgtr. Rafael Alexander Torres Rodríguez

Equipo: Guillermo Andrés Córdova Quiñonez, Javier Andrés Gúzman Cáceres, René Antonio Serrano Franco,
Carlos Mario Valencia Cerna, Roberto Javier Villacorta Escobar.

## Estructura del proyecto

```
Avance1_Want a Soda/
├── main.py                                        # Archivo central: llama a la demo del inventario
├── inventario_final_final.py                      # Estructura de datos: inventario del jugador (lista)
├── README.md                                       # Este documento
├── evidencia_ejecucion.txt                         # Salida real de `python main.py`
├── Diagrama de Flujo Logica Principal Del Juego.png  # Diagrama de flujo (Guía 2)
└── Checkpoint1_Want a Soda_EstructuraDeDatos.docx  # Concepto del juego (Semana 1)
```

## 1. Concepto del juego

El concepto completo (mundo, protagonista, antagonistas, objeto especial y problema a resolver)
está documentado en `Checkpoint1_Want a Soda_EstructuraDeDatos.docx`. En resumen:

- **Mundo:** una colonia salvadoreña, con el tono de humor negro del meme "¿Querés gaseosa?".
- **Protagonista:** Amado Neftalí, vigilante nocturno.
- **Antagonistas:** fiesteros y borrachos (enemigos básicos), peligros mayores de la noche
  (enemigos medianos y mini jefes), y el CEO de Salva Cola como jefe final.
- **Objeto especial:** la Escopeta, arma inicial e icónica del protagonista.
- **Problema a resolver:** proteger a los vecinos de la colonia y derrotar al CEO de Salva Cola
  para liberarse de la gaseosa.

## 2. Diagrama de flujo y pseudocódigo (mecánica: lógica principal del juego)

El diagrama de flujo (`Diagrama de Flujo Logica Principal Del Juego.png`) cubre la selección de
mapa, la inicialización de variables, el bucle principal de combate y subida de nivel, el Mini
Boss y el Final Boss. El pseudocódigo equivalente, en formato PSeInt, es el siguiente
(confirmado por el equipo el 4 de septiembre):

> **Orden de mapas confirmado por el equipo (chat, 4 sep):** 1) Colonia, 2) Parqueo,
> 3) Fábrica de SalvaCola, 4) Oficina del CIO. Si se elige una opción inválida, el
> valor por defecto es Colonia. El diagrama de flujo
> (`Diagrama de Flujo Logica Principal Del Juego.png`) ya refleja este mismo orden.

```
Algoritmo Juego

    Definir personaje, mapa Como Caracter
    Definir opcionMapa, nivel, vidaJugador, danoJugador Como Entero
    Definir tiempo, tiempoLimite, enemigosDerrotados Como Entero
    Definir vidaEnemigo, danoEnemigo Como Entero

    personaje <- "Amado Neftali"

    Escribir "1. Colonia"
    Escribir "2. Parqueo"
    Escribir "3. Fabrica de SalvaCola"
    Escribir "4. Oficina del CIO"
    Escribir "Selecciona el mapa:"
    Leer opcionMapa

    Segun opcionMapa Hacer
        1:
            mapa <- "Colonia"
        2:
            mapa <- "Parqueo"
        3:
            mapa <- "Fabrica de SalvaCola"
        4:
            mapa <- "Oficina del CIO"
        De Otro Modo:
            mapa <- "Colonia"
    FinSegun

    nivel <- 1
    vidaJugador <- 100
    danoJugador <- 25
    tiempo <- 0
    tiempoLimite <- 300
    enemigosDerrotados <- 0

    Escribir "Personaje: ", personaje, " | Mapa: ", mapa
    Escribir "Nivel: ", nivel, " Vida: ", vidaJugador, " Dano: ", danoJugador

    Mientras tiempo < tiempoLimite Y vidaJugador > 0 Y nivel <= 25 Hacer

        Si nivel <= 10 Entonces
            vidaEnemigo <- 30 + nivel * 4
            danoEnemigo <- 3 + nivel
        SiNo
            vidaEnemigo <- 60 + nivel * 5
            danoEnemigo <- 5 + nivel
        FinSi

        Mientras vidaEnemigo > 0 Y vidaJugador > 0 Hacer
            vidaEnemigo <- vidaEnemigo - danoJugador
            tiempo <- tiempo + 5

            Si vidaEnemigo > 0 Entonces
                vidaJugador <- vidaJugador - danoEnemigo
            FinSi
        FinMientras

        Si vidaJugador > 0 Entonces
            enemigosDerrotados <- enemigosDerrotados + 1
            nivel <- nivel + 1
            vidaJugador <- vidaJugador + 30
            Si vidaJugador > 150 Entonces
                vidaJugador <- 150
            FinSi
            danoJugador <- danoJugador + 5
        FinSi

    FinMientras

    Si vidaJugador <= 0 Entonces
        Escribir "Fin: Derrota"
    SiNo
        Escribir "=========================="
        Escribir "         MINI BOSS"
        Escribir "=========================="
        vidaMiniBoss <- 180 + nivel * 5
        danoMiniBoss <- 10 + nivel

        Mientras vidaMiniBoss > 0 Y vidaJugador > 0 Hacer
            vidaMiniBoss <- vidaMiniBoss - danoJugador
            tiempo <- tiempo + 5
            Si vidaMiniBoss > 0 Entonces
                vidaJugador <- vidaJugador - danoMiniBoss
            FinSi
        FinMientras

        Si vidaJugador > 0 Entonces
            vidaJugador <- 150
            danoJugador <- danoJugador + 10

            Escribir "=========================="
            Escribir "        FINAL BOSS"
            Escribir "=========================="
            vidaJefe <- 300 + nivel * 10
            danoJefe <- 15 + nivel * 2

            Mientras vidaJefe > 0 Y vidaJugador > 0 Hacer
                vidaJefe <- vidaJefe - danoJugador
                tiempo <- tiempo + 5
                Si vidaJefe > 0 Entonces
                    vidaJugador <- vidaJugador - danoJefe
                FinSi
            FinMientras

            Si vidaJugador > 0 Entonces
                Escribir "VICTORIA"
            SiNo
                Escribir "DERROTA"
            FinSi
        SiNo
            Escribir "DERROTA"
        FinSi
    FinSi

FinAlgoritmo
```

(Faltan las líneas `Definir vidaMiniBoss, danoMiniBoss, vidaJefe, danoJefe Como Entero` en el
bloque de declaraciones de arriba — inclúyanlas junto a las demás variables antes de correrlo en
PSeInt.)

Este pseudocódigo se puede copiar y correr directamente en [PSeInt](https://pseint.sourceforge.net/)
para verificarlo.

## 3. Inventario con listas (`inventario_final_final.py`)

El inventario del jugador se modela con una **lista**: cada posición guarda el nombre de un objeto
(arma, pasivo o ítem de campo). Además del límite total, este archivo aplica los límites reales del
juego por separado:

```python
CAPACIDAD_MAXIMA = 10
LIMITE_ARMAS = 5
LIMITE_PASIVOS = 5
```

Cada objeto tiene que existir en uno de los catálogos definidos (`ARMAS_DISPONIBLES`,
`PASIVOS_DISPONIBLES`, `ITEMS_MUNDO`); `tipo_objeto` busca en cuál está para saber si es arma,
pasivo o ítem de mundo, y `contar_tipo` cuenta cuántos de cada tipo hay ya en el inventario.

> **Nota:** por ahora `ARMAS_DISPONIBLES` no incluye "Molotov" y en su lugar tiene "Caña Rica"
> (que en el Word aparece como pasivo, no como arma). Es una decisión del equipo dejarlo así
> por el momento — ver el mensaje más abajo sobre cómo esto afecta la coherencia con el Word.

### Agregar un objeto

```python
def agregar_objeto(inventario, objeto):
    """Agrega un arma o pasivo si existe espacio disponible."""

    tipo = tipo_objeto(objeto)

    if tipo is None:
        print("El objeto " + objeto + " no existe en el juego")
        return False

    if tipo == "mundo":
        print(objeto + " es un ítem encontrado en el mundo")
        return False

    if len(inventario) >= CAPACIDAD_MAXIMA:
        print("Inventario lleno, no se pudo agregar " + objeto)
        return False

    if tipo == "arma" and contar_tipo(inventario, "arma") >= LIMITE_ARMAS:
        print("Ya tienes el máximo de 5 armas")
        return False

    if tipo == "pasivo" and contar_tipo(inventario, "pasivo") >= LIMITE_PASIVOS:
        print("Ya tienes el máximo de 5 objetos pasivos")
        return False

    inventario.append(objeto)
    print("Agregaste: " + objeto)
    return True
```

A diferencia de una versión más simple, esta función no solo revisa el total: también valida que
el objeto exista en el juego, que no sea un ítem de mundo (esos se manejan aparte), y que no se
pase del límite de su propia categoría (5 armas, 5 pasivos).

### Usar y soltar un objeto

```python
def usar_objeto(inventario, nombre):
    """Usa un objeto y lo elimina del inventario."""
    if nombre not in inventario:
        print("No tienes " + nombre)
        return None
    inventario.remove(nombre)
    print("Usaste: " + nombre)
    return nombre
```

`soltar_objeto` funciona igual que `usar_objeto` (valida con `in`, quita con `remove`), pero
representa descartar el objeto sin activar su efecto.

### Mostrar el inventario

`mostrar_inventario` no solo lista los objetos: también muestra cuántas armas y cuántos pasivos
tienes en relación con el límite de cada categoría (`Armas: 2/5`, `Pasivos: 1/5`, `Total: 3/10`).

### Funciones adicionales

El archivo también incluye `buscar_objeto`, `contar_objeto`, `vaciar_inventario`,
`objeto_mas_repetido`, `reemplazar_objeto` y `objetos_unicos` — las mismas cuatro últimas que se
trabajaron en la tarea anterior de la materia, ya adaptadas a este inventario.

## 4. Cómo correr la demostración

```bash
python main.py
```

`main.py` es el archivo central: solo importa `programa_principal` desde
`inventario_final_final.py` y lo ejecuta. Esa demo arma el equipo inicial de Amado Neftalí,
busca un objeto, usa uno, suelta otro, reemplaza un arma y muestra los objetos únicos del
inventario. La salida completa está guardada en `evidencia_ejecucion.txt`; el fragmento más
relevante es:

```
=== INVENTARIO INICIAL ===
Agregaste: Escopeta
Agregaste: Taser
Agregaste: Garrafón de Agua
Agregaste: Rancheras / Corridos Tumbados
Agregaste: Botas de vigilante Timberlan

--- INVENTARIO ---
[0] Escopeta - Arma
[1] Taser - Arma
[2] Garrafón de Agua - Arma
[3] Rancheras / Corridos Tumbados - Pasivo
[4] Botas de vigilante Timberlan - Pasivo
------------------
Armas: 3/5
Pasivos: 2/5
Total: 5/10

=== USAR OBJETO ===
Usaste: Garrafón de Agua

=== SOLTAR OBJETO ===
Soltaste: Botas de vigilante Timberlan

=== REEMPLAZAR OBJETO ===
Soltaste: Taser
Agregaste: Machete

=== OBJETOS ÚNICOS ===
['Escopeta', 'Rancheras / Corridos Tumbados', 'Machete']
```
