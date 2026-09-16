"""Checkpoint 1 - Inventario del jugador.

El inventario utiliza listas en Python.

Reglas principales:
- Máximo 10 objetos.
- Máximo 5 armas.
- Máximo 5 objetos pasivos.
- La Escopeta es el arma inicial del jugador.
"""


# ---------------------------------------------------------------------------
# CONSTANTES DEL INVENTARIO
# ---------------------------------------------------------------------------

CAPACIDAD_MAXIMA = 10
LIMITE_ARMAS = 5
LIMITE_PASIVOS = 5


# ---------------------------------------------------------------------------
# OBJETOS DISPONIBLES EN EL JUEGO
# ---------------------------------------------------------------------------

ARMAS_DISPONIBLES = [
    "Escopeta",
    "Taser",
    "Garrafón de Agua",
    "Caña Rica",
    "Machete",
    "Resortera",
    "Un Capirucho"
]


PASIVOS_DISPONIBLES = [
    "Rancheras / Corridos Tumbados",
    "Botas de vigilante Timberlan",
    "Chaleco anti-balas",
    "Bufanda del FAS",
    "Raptor",
    "Placa de vigilante",
    "Caña Rica con Jugo de Naranja",
    "Un billete de $2",
    "Libreta de invitados"
]


# Los ítems encontrados en el mundo se manejarán
# por separado del inventario principal.
ITEMS_MUNDO = [
    "Regia Chola"
]


# ---------------------------------------------------------------------------
# FUNCIONES AUXILIARES
# ---------------------------------------------------------------------------

def tipo_objeto(objeto):
    """Devuelve el tipo de objeto: arma, pasivo o mundo."""

    if objeto in ARMAS_DISPONIBLES:
        return "arma"

    if objeto in PASIVOS_DISPONIBLES:
        return "pasivo"

    if objeto in ITEMS_MUNDO:
        return "mundo"

    return None


def contar_tipo(inventario, tipo):
    """Cuenta cuántos objetos de un tipo existen en el inventario."""

    contador = 0

    for objeto in inventario:
        if tipo_objeto(objeto) == tipo:
            contador += 1

    return contador


# ---------------------------------------------------------------------------
# FUNCIONES PRINCIPALES DEL INVENTARIO
# ---------------------------------------------------------------------------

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


def usar_objeto(inventario, nombre):
    """Usa un objeto y lo elimina del inventario."""

    if nombre not in inventario:
        print("No tienes " + nombre)
        return None

    inventario.remove(nombre)

    print("Usaste: " + nombre)

    return nombre


def soltar_objeto(inventario, nombre):
    """Suelta un objeto del inventario sin utilizarlo."""

    if nombre not in inventario:
        print("No tienes " + nombre + " para soltar")
        return None

    inventario.remove(nombre)

    print("Soltaste: " + nombre)

    return nombre


def mostrar_inventario(inventario):
    """Muestra todos los objetos que tiene actualmente el jugador."""

    if not inventario:
        print("Tu inventario está vacío")
        return

    print("\n--- INVENTARIO ---")

    for indice, objeto in enumerate(inventario):

        tipo = tipo_objeto(objeto)

        if tipo == "arma":
            categoria = "Arma"
        else:
            categoria = "Pasivo"

        print(
            "[" + str(indice) + "] "
            + objeto
            + " - "
            + categoria
        )

    print("------------------")

    print(
        "Armas: "
        + str(contar_tipo(inventario, "arma"))
        + "/"
        + str(LIMITE_ARMAS)
    )

    print(
        "Pasivos: "
        + str(contar_tipo(inventario, "pasivo"))
        + "/"
        + str(LIMITE_PASIVOS)
    )

    print(
        "Total: "
        + str(len(inventario))
        + "/"
        + str(CAPACIDAD_MAXIMA)
    )


def buscar_objeto(inventario, nombre):
    """Devuelve la posición de un objeto o None si no existe."""

    if nombre in inventario:
        return inventario.index(nombre)

    return None


def contar_objeto(inventario, nombre):
    """Cuenta cuántas veces aparece un objeto."""

    return inventario.count(nombre)


# ---------------------------------------------------------------------------
# FUNCIONES ADICIONALES DE LA GUÍA
# ---------------------------------------------------------------------------

def vaciar_inventario(inventario):
    """Suelta todos los objetos hasta dejar el inventario vacío."""

    while len(inventario) > 0:
        soltar_objeto(inventario, inventario[0])

    print("Inventario vaciado por completo")


def objeto_mas_repetido(inventario):
    """Devuelve el objeto que aparece más veces."""

    if not inventario:
        return None

    mas_repetido = inventario[0]
    mayor_cantidad = contar_objeto(inventario, mas_repetido)

    for objeto in inventario:

        cantidad_actual = contar_objeto(inventario, objeto)

        if cantidad_actual > mayor_cantidad:

            mas_repetido = objeto
            mayor_cantidad = cantidad_actual

    return mas_repetido


def reemplazar_objeto(inventario, nombre_viejo, nombre_nuevo):
    """Reemplaza un objeto del inventario por otro."""

    if nombre_viejo not in inventario:
        print("No tienes " + nombre_viejo + " para reemplazar")
        return False

    if tipo_objeto(nombre_nuevo) is None:
        print(nombre_nuevo + " no existe en el juego")
        return False

    if tipo_objeto(nombre_nuevo) == "mundo":
        print(nombre_nuevo + " no pertenece al inventario principal")
        return False

    soltar_objeto(inventario, nombre_viejo)
    agregar_objeto(inventario, nombre_nuevo)

    return True


def objetos_unicos(inventario):
    """Devuelve una lista sin objetos repetidos."""

    unicos = []

    for objeto in inventario:

        if objeto not in unicos:
            unicos.append(objeto)

    return unicos


# ---------------------------------------------------------------------------
# PROGRAMA PRINCIPAL
# ---------------------------------------------------------------------------

def programa_principal():

    print("\n=== WANT A SODA? AMADO Y PELIGROSO ===")

    inventario = []


    # -----------------------------------------------------------------------
    # INVENTARIO INICIAL
    # -----------------------------------------------------------------------

    print("\n=== INVENTARIO INICIAL ===")

    # La Escopeta siempre es la primera arma de Amado.
    agregar_objeto(inventario, "Escopeta")

    agregar_objeto(inventario, "Taser")
    agregar_objeto(inventario, "Garrafón de Agua")

    agregar_objeto(
        inventario,
        "Rancheras / Corridos Tumbados"
    )

    agregar_objeto(
        inventario,
        "Botas de vigilante Timberlan"
    )

    mostrar_inventario(inventario)


    # -----------------------------------------------------------------------
    # PRUEBA: BUSCAR OBJETO
    # -----------------------------------------------------------------------

    print("\n=== BUSCAR OBJETO ===")

    posicion = buscar_objeto(inventario, "Taser")

    print("Posición del Taser: " + str(posicion))


    # -----------------------------------------------------------------------
    # PRUEBA: USAR OBJETO
    # -----------------------------------------------------------------------

    print("\n=== USAR OBJETO ===")

    usar_objeto(inventario, "Garrafón de Agua")

    mostrar_inventario(inventario)


    # -----------------------------------------------------------------------
    # PRUEBA: SOLTAR OBJETO
    # -----------------------------------------------------------------------

    print("\n=== SOLTAR OBJETO ===")

    soltar_objeto(
        inventario,
        "Botas de vigilante Timberlan"
    )

    mostrar_inventario(inventario)


    # -----------------------------------------------------------------------
    # PRUEBA: REEMPLAZAR OBJETO
    # -----------------------------------------------------------------------

    print("\n=== REEMPLAZAR OBJETO ===")

    reemplazar_objeto(
        inventario,
        "Taser",
        "Machete"
    )

    mostrar_inventario(inventario)


    # -----------------------------------------------------------------------
    # PRUEBA: OBJETOS ÚNICOS
    # -----------------------------------------------------------------------

    print("\n=== OBJETOS ÚNICOS ===")

    print(objetos_unicos(inventario))


# Ejecuta el programa únicamente cuando se abre este archivo directamente.
if __name__ == "__main__":
    programa_principal()