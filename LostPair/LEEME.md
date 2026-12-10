# Par Perdido · LOST PAIR · versión 0.3 («la caja de Nilo»)

Abre `LostPair.rbxlx` en Roblox Studio y pulsa **Play** (F5). Antes de pulsar Play sólo verás cielo: la tienda, los clientes y las cajas se construyen al empezar la partida. El juego abre en inglés; el botón **Español** (arriba a la derecha) cambia el idioma en cualquier momento, también en mitad de una visita.

## Los primeros 30 segundos
1. **Nilo** entra desde la calle con una caja naranja sujeta con las dos manos, frena junto al mostrador y la apoya. El golpe de cartón suena en el fotograma en que la caja toca la madera (≈3,9 s). Luego retira las manos y la cámara se acerca.
2. **Tap the box** (o el botón **Open the box**): en 0,9 s la tapa gira hacia Nilo, el papel de seda se abre y la Half Moon verde bosque sube entera. Al terminar, la cámara baja. **Inspect** sólo aparece con la zapatilla ya visible. La apertura puede repetirse y saltarse (**Skip**) y el resultado es siempre el mismo, sin duplicados ni doble cobro.
3. **Inspect** abre la lupa sobre la misma zapatilla. Arrastra para girarla y pellizca o usa la rueda para acercarte. En un costado están las **tres puntadas de cobre**: al quedar de frente, el marco se vuelve dorado y la ficha dice *Found*.
4. **Check its last sale** abre el **Price archive** del ordenador con la última venta (1.020 €), la comparación con la oferta de hoy y las ventas anteriores. **Back to the offer** vuelve exactamente a la misma oferta.
5. Decide en el mostrador: **Buy · €580** o **Pass**. Un arrastre del dedo nunca compra: tras arrastrar, los botones ignoran el toque durante un cuarto de segundo.

Después siguen el móvil (foto, publicación, la respuesta de Inés, noticias), el ordenador (archivo de precios; **Stocks** explica que la bolsa se desbloquea en la Boutique) y la **Colección**.

## Colección (inventario)
Dirección visual tomada de la maqueta: panel verde petróleo con etiqueta, título, dinero y una X roja; tarjetas con trama de rareza arriba a la derecha.
- **Una tarjeta reutilizable** (`shoeCard` en `src/Juego.client.lua`) por cada modelo que tienes. Muestra el modelo 3D de esa zapatilla (el mismo del mostrador, la lupa y el móvil), el nombre, el chip de rareza (y **Exclusive** en la Midnight Arc), la edición (p. ej. *Lunar New Year · 2012*), un contador **×2** si tienes repetidas y la marca **In the window** si está en el escaparate.
- El botón **Inspect** (`reliefButton`) tiene borde oscuro, una base verde más oscura que hace de relieve y un brillo arriba. Al pulsarlo, la cara se hunde 4 px y vuelve al soltar o al sacar el dedo. Un arrastre no lo activa.
- **Inspect** abre la inspección de esa misma pieza: la puedes girar y acercar, buscar su pista, fotografiarla, venderla o destacarla. **Back to collection** vuelve a la rejilla en la misma posición de desplazamiento.
- Las columnas dependen del ancho disponible (mínimo 160 pt por tarjeta): 2 en un móvil vertical, 3 en un móvil pequeño apaisado, 4 en un móvil grande apaisado y 5 en tableta o Mac. Se recalculan si cambia el tamaño de la ventana. El alto se ajusta para que la primera fila, con su botón, se vea entera sin desplazar.
- Todos los textos salen del diccionario (`src/Locales.lua`): **Inspect / Inspeccionar**, **Collection / Colección**, **Exclusive / Exclusiva** y las ocho ediciones. El texto del botón se reduce para caber, y *Inspeccionar* cabe en las cuatro columnas del móvil.
- En la Colección y en su inspección se oculta el dock: se sale con la X o con **Back to collection**.

## Probarlo en tu Mac (paso a paso)
Roblox Studio no puede ejecutarse en el entorno donde se hizo esta versión. Lo de abajo está comprobado en una simulación, no en Studio: compruébalo tú.

**Encuentro 1: Nilo y la Half Moon (en vista de móvil)**
1. Abre Roblox Studio, elige **File → Open from File…** y selecciona `LostPair/LostPair.rbxlx`.
2. Pestaña **Test → Device** (o el icono de móvil sobre la vista): elige un iPhone en horizontal, por ejemplo *iPhone 14 Pro* apaisado.
3. Pulsa **Play** (F5). Nilo entra solo.
4. Toca (haz clic en) la caja cuando aparezca **Tap the box**. Con la zapatilla fuera, pulsa **Inspect**.
5. Arrastra sobre la zapatilla hasta ver las tres puntadas. Pulsa **Check its last sale**, mira los 1.020 € y pulsa **Back to the offer**.
6. Decide **Buy · €580** o **Pass**. Para repetir el encuentro sin reiniciar: **Test → Nilo · Half Moon again**.
7. Pulsa **Collection** en el dock, desplázate, pulsa **Inspect** en una tarjeta y vuelve con **Back to collection**: la rejilla debe quedar donde estaba. Cambia a **Español** y comprueba que **Inspeccionar** cabe. Prueba también *iPhone vertical* e *iPad* para ver las 2 y 5 columnas.

**Encuentro 2: apertura exclusiva de la Midnight Arc (sólo en Studio)**
1. Con la partida en marcha, pulsa **Test** (arriba a la derecha). Este botón sólo aparece en Studio y el servidor rechaza la acción fuera de Studio.
2. Pulsa **Exclusive opening · Midnight Arc**. Llega Rhea con la caja; tócala.
3. Debes ver: la tienda se atenúa, aparece *Something special…*, una pausa breve, la tapa se abre mientras la zapatilla gira y un brillo recorre la luna dorada. Después la interfaz desaparece 1,5 s para un plano limpio que cabe en una columna vertical 9:16 (para grabar), y aparece la oferta (2.600 €). Duración total: unos 4,6 s.
4. Repite con **Skip**: el resultado tiene que ser idéntico. Activa **Options → Reduce motion** y repite: sin giro ni barrido, pero con el plano limpio.
5. Para grabar: en el Mac, **Cmd+Shift+5** → grabar una parte de la pantalla, encuadrando la vista de Studio.

**Sonidos.** Los sonidos originales están en `audio/*.ogg`. Para oírlos: Studio → **Window → Asset Manager → Bulk Import** (o Creator Hub → Audio), sube los diez archivos, copia el id numérico de cada uno en `src/Sonidos.lua` y ejecuta `python3 generar.py`. Hasta entonces, el golpe de la caja y los pasos usan sonidos que vienen con Roblox, y el resto queda en silencio.

## Estructura
| Archivo | Dónde va en el juego | Qué hace |
|---|---|---|
| `src/Catalogo.lua` | ReplicatedStorage | Zapatillas (con rareza y edición), clientes, pistas, frases, noticias y precios. |
| `src/Taller.lua` | ReplicatedStorage | Construye la tienda, los clientes, la caja y las zapatillas; cámaras y puntos de la escena. |
| `src/Locales.lua` | ReplicatedStorage | Idiomas: el inglés es la fuente y el español está completo. |
| `src/Sonidos.lua` | ReplicatedStorage | Ids de sonido y sus respaldos. |
| `src/Reglas.lua` | ServerScriptService | Reglas: dinero, compras, ventas, fotos, Inés, bolsa y modo de prueba. Sin dependencias de Roblox. |
| `src/Servidor.lua` | ServerScriptService | RemoteFunction `Mostrador`: valida y aplica las acciones del cliente. |
| `src/Juego.client.lua` | StarterPlayerScripts | Cámara, animaciones, aperturas, lupa, móvil, ordenador, colección e interfaz. |

Tras editar cualquier archivo de `src`, ejecuta `python3 generar.py` y vuelve a abrir el `.rbxlx`. El generador sustituye el archivo: guarda con otro nombre cualquier cambio hecho a mano en Studio.

### Añadir un idioma
Añade una entrada a `src/Locales.lua` siguiendo la de Español: nombre nativo, formato de dinero (`money`, `thousands`) y la tabla `text`, cuyas claves son los textos en inglés. Respeta el orden y el tipo de `%s` y `%d`. Lo que falte se muestra en inglés. `tests/locales.lua` avisa de las claves que faltan o tienen los marcadores cambiados.

## Comprobaciones fuera de Studio
`tests/ejecutar.sh` lo ejecuta todo y regenera el `.rbxlx`:
- Compila todos los scripts con el compilador Luau real (`tests/lrun`) y pasa `selene src`.
- `tests/reglas.lua`: 47 comprobaciones de las reglas, incluidas miles de acciones aleatorias.
- `tests/locales.lua`: 168 textos, cobertura del español y orden de los marcadores.
- `tests/simulacion.lua` (171), `tests/sim_vender.lua` (91) y `tests/sim_aleatorio.lua` (156): la partida completa, cliente y servidor, sobre una imitación de la API de Roblox (`tests/mock_roblox.lua`) que valida clases, propiedades y métodos. Comprueban, entre otras cosas:
  - el golpe en el fotograma de contacto, la apertura en 0,9 s y que las puntadas miran a la cámara;
  - que el arrastre no compra y que se vuelve a la misma oferta;
  - la exclusiva completa, saltada y con movimiento reducido;
  - en la Colección: las tarjetas, las columnas a 390, 667, 844 y 1280 pt, el hundido del botón, la inspección de la misma pieza, la posición conservada y los textos en español.

`tests/vista_previa.py` genera **vistas previas aproximadas** en `arte/vista_previa/`, y `tests/video.lua` genera los fotogramas de `simulacion_30s.mp4` y `simulacion_exclusiva.mp4`. **No son capturas de Roblox**: no tienen sombras, materiales ni el renderizador real, y llevan el rótulo «SIMULACIÓN APROXIMADA». Sirven para revisar el ritmo, el encuadre y qué tapa la interfaz. Las vistas de Mac recolocan un volcado hecho a 844 pt, así que su Colección enseña 4 columnas y no las 5 que tendrá a 1280 pt.

## Pendiente de comprobar en Studio, Mac y móvil
- La iluminación real (prueba Lighting → Technology = Future) y que la luz clave y el brillo de la exclusiva se vean como en la simulación.
- El tacto real: el arrastre para girar, el pellizco y el desplazamiento de la Colección con el dedo, junto con el hundido del botón.
- Los márgenes seguros con muesca. El cálculo del alto de las tarjetas reserva unos 80 pt para la barra de Roblox y la zona segura.
- El rendimiento con muchas tarjetas: cada una tiene su ViewportFrame.
- Que el texto con contorno (TextStroke) se lea bien en pantallas pequeñas.
- No hay guardado persistente: salir reinicia la partida.
