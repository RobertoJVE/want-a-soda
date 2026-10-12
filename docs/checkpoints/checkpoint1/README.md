# Checkpoint 1 — Want a Soda? Amado y peligroso

Este paquete conserva la entrega Python del inventario. El juego de Godot se ejecuta desde la raíz del repositorio; aquí `main.py` es el archivo central de la demostración académica.

## Ejecutar y revisar la evidencia

Desde esta carpeta, con Python 3 y sin dependencias externas:

```powershell
python main.py
```

`main.py` importa `programa_principal` de `inventario.py`. La salida completa está en [evidencia_ejecucion.txt](evidencia_ejecucion.txt): muestra el inventario inicial, una búsqueda, el uso de un objeto, otro que se suelta y un reemplazo. El [documento del Checkpoint 1](Checkpoint1%20Want%20a%20Soda%20EstructuraDeDatos.docx) conserva el concepto y el pseudocódigo de la lógica general.

## Concepto del juego

En una colonia salvadoreña de noche, Amado Neftalí patrulla como vigilante y protege a sus vecinos de fiesteros, borrachos, matones y mini jefes. Su objetivo final es derrotar al CIO de Salva Cola, que le ofrece una gaseosa. La Escopeta es su arma inicial y distintiva. El humor del mundo se inspira en «¿Querés gaseosa?».

Amado obtiene monedas de experiencia al enfrentar enemigos. El concepto incluye armas como el Taser, el Garrafón de Agua, la Caña Rica y el Machete; pasivos como las Botas de vigilante y el Chaleco antibalas; y la Regia Chola como curación del mundo. El inventario admite hasta diez objetos: cinco armas y cinco pasivos. `inventario.py` modela ese inventario con una lista y catálogos de nombres del juego.

## Diagrama de flujo: usar un objeto

Los óvalos indican inicio y fin; los paralelogramos, entrada y salida; el rectángulo, una operación; y el rombo, una decisión. Esta mecánica corresponde a `usar_objeto` en `inventario.py`.

```mermaid
flowchart TD
    A([Inicio]) --> B[Inventario inicial]
    B --> C[/Leer nombre del objeto/]
    C --> D[Buscar la primera coincidencia en la lista]
    D --> E{¿Existe el objeto?}
    E -- No --> F[/Mostrar que no está en el inventario/]
    E -- Sí --> G[Quitar la primera coincidencia de la lista]
    G --> H[/Mostrar el objeto usado/]
    F --> I([Fin])
    H --> I
```

### Pseudocódigo PSeInt de la misma mecánica

El recorrido y el desplazamiento de elementos representan la búsqueda y eliminación que Python hace con `in` y `remove`.

```text
Algoritmo UsarObjeto
    Definir inventario, nombre Como Caracter
    Definir cantidad, posicion, i Como Entero
    Dimension inventario[10]

    inventario[1] <- "Escopeta"
    inventario[2] <- "Taser"
    inventario[3] <- "Garrafón de Agua"
    cantidad <- 3
    posicion <- 0

    Escribir "Nombre del objeto que quieres usar:"
    Leer nombre
    Para i <- 1 Hasta cantidad Hacer
        Si inventario[i] = nombre Y posicion = 0 Entonces
            posicion <- i
        FinSi
    FinPara

    Si posicion = 0 Entonces
        Escribir "No tienes ", nombre
    SiNo
        Si posicion < cantidad Entonces
            Para i <- posicion Hasta cantidad - 1 Hacer
                inventario[i] <- inventario[i + 1]
            FinPara
        FinSi
        cantidad <- cantidad - 1
        Escribir "Usaste: ", nombre
    FinSi
FinAlgoritmo
```

## Inventario con listas

`agregar_objeto` valida que el nombre exista en el catálogo, que sea un arma o pasivo y que no se superen los límites total y por categoría antes de usar `append`. Los controles principales son:

```python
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
```

Para usar o soltar un objeto, primero se comprueba que esté en la lista y luego se elimina su primera aparición. Usarlo y soltarlo representan acciones distintas en el juego, aunque ambos liberan el espacio del inventario:

```python
if nombre not in inventario:
    print("No tienes " + nombre)
    return None
inventario.remove(nombre)
print("Usaste: " + nombre)
return nombre
```

El catálogo y las funciones completas están en [inventario.py](inventario.py). `main.py` llama a la demostración desde ese módulo; no existe un archivo llamado `inventario_final_final.py` en este paquete.
