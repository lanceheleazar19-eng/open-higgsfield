# Par Perdido · LOST PAIR · versión 0.2 («la primera visita»)

Abre `LostPair.rbxlx` en Roblox Studio y pulsa **Play** (F5). La tienda, los clientes y las cajas se construyen al empezar la partida. El juego abre en inglés; el botón **Español** (arriba a la derecha) cambia el idioma en cualquier momento, también en mitad de una visita.

## Qué se juega en esta entrega
1. **Uma** entra desde la calle, apoya una caja naranja en el mostrador y habla en su bocadillo.
2. **Open Uma’s box**: la tapa se abre (animación corta, botón **Skip**), sale la zapatilla con su rareza y la puedes tomar con la **lupa**.
3. **Lupa**: arrastra con el dedo o el ratón para girar la zapatilla, pellizca o usa la rueda para acercarte. Las pistas están en el modelo 3D: la estrella bajo la plantilla de la Eclipse 01 (botón **Lift the insole**), el rombo de la réplica de Teo, las **tres puntadas de cobre** en un costado de la Half Moon izquierda. Al encontrarla, la pista se resalta y la ficha la nombra.
4. **Comprar** la Half Moon de Nilo: vuela a la balda iluminada de la derecha y aparece la tarjeta **Keep it / Sell for €960**.
5. **Móvil → Camera**: encuadra tu propia foto (arrastrar y acercar). Sólo un primer plano del detalle atrae a alguien; **Post photo** la publica en el **DISTRICT FEED**.
6. Si la foto es buena, **Inés** comenta *“I have the right shoe.”* y, tras el siguiente cliente, entra con su propia caja: gafas cobre, pelo negro, marcada como **From your feed** y recordando tu foto.
7. Con las dos mitades, **Reunite**: el par se coloca junto en el pedestal y cobras el bonus de exhibición.

Las dos decisiones tienen consecuencia visible:
- **Quedártela**: la zapatilla queda en la balda, Inés vuelve por ella y el par termina reunido en el pedestal.
- **Venderla**: cobras, la balda queda vacía con una etiqueta **SOLD €960**, la barra hacia la Boutique avanza e Inés llega igualmente… pero te dice que ya la vendiste.

Además: **Ordenador** (archivo de precios auténtica/réplica, tus ventas, mudanza a Boutique 10.000 € y Galería 100.000 €, y desde la Boutique la bolsa de tres marcas ficticias: Nébula, Marea y Senda, cuyo precio por acción no es el de las zapatillas), **Vitrina** (girar, fotografiar, vender y destacar piezas en el escaparate; en la Galería, exposición de pares reunidos).

## Estructura
| Archivo | Dónde va en el juego | Qué hace |
|---|---|---|
| `src/Catalogo.lua` | ReplicatedStorage | Zapatillas, clientes, pistas, frases, noticias, precios. |
| `src/Taller.lua` | ReplicatedStorage | Construye tienda, clientes, caja y zapatillas; cámaras y puntos de la escena. |
| `src/Locales.lua` | ReplicatedStorage | Idiomas (inglés es la fuente; español completo). |
| `src/Reglas.lua` | ServerScriptService | Reglas del juego: dinero, compras, ventas, fotos, Inés, bolsa. Sin dependencias de Roblox. |
| `src/Servidor.lua` | ServerScriptService | RemoteFunction `Mostrador`: valida y aplica las acciones del cliente. |
| `src/Juego.client.lua` | StarterPlayerScripts | Cámara, animaciones, lupa, móvil, ordenador, vitrina e interfaz. |

Tras editar cualquier archivo de `src`, ejecuta `python3 generar.py` y vuelve a abrir el `.rbxlx`. El generador sustituye el archivo: guarda con otro nombre cualquier cambio hecho a mano en Studio.

### Añadir un idioma
Añade una entrada a `src/Locales.lua` siguiendo la de Español: nombre nativo, formato de dinero (`money`, `thousands`) y la tabla `text`, cuyas claves son los textos en inglés. Respeta el orden y tipo de `%s` y `%d`. Lo que falte se muestra en inglés. Pistas, noticias y frases de clientes están en la misma tabla. `tests/locales.lua` avisa de claves que faltan o con marcadores cambiados.

## Comprobaciones fuera de Studio
`tests/ejecutar.sh` lo ejecuta todo y regenera el `.rbxlx`:
- Compilación de todos los scripts con el compilador Luau real (`tests/lrun`, Rust + mlua; se construye con `cargo build --release --manifest-path tests/lrun/Cargo.toml`).
- `selene src` (análisis estático, con `selene.toml`).
- `tests/reglas.lua`: 38 comprobaciones de las reglas, incluidas 5.000 acciones aleatorias sin dinero negativo ni inventario imposible.
- `tests/locales.lua`: cobertura del español y orden de marcadores.
- `tests/simulacion.lua`, `tests/sim_vender.lua`, `tests/sim_aleatorio.lua`: la partida completa (cliente y servidor) sobre una imitación de la API de Roblox (`tests/mock_roblox.lua`) que valida clases, propiedades, tipos, enums y métodos contra la definición de la API (`tests/roblox_api.lua`, generada desde `@rbxts/types`). Recorren el camino de guardar, el de vender y más de 30 visitas aleatorias.

`tests/vista_previa.lua` + `tests/vista_previa.py` (numpy y Pillow) generan **vistas previas aproximadas** de momentos clave en móvil apaisado y en Mac (`arte/vista_previa/`). No son capturas de Roblox: sin sombras, materiales ni el renderizador real; sirven para revisar encuadre, escala y qué tapa la interfaz.

**Nada de esto sustituye a probarlo en Roblox Studio.** Lo pendiente de comprobar está en la sección siguiente.

## Pendiente de comprobar en Studio, Mac y móvil
- Iluminación real (Lighting.Technology no se fija en el archivo; prueba Future), bloom y corrección de color; que la caja naranja, la cara del cliente y la pista se distingan en un móvil.
- Tamaño de los SurfaceGui (cartel, caras) y del bocadillo BillboardGui a distintas distancias.
- Tacto: arrastrar para girar, pellizco para acercar y que el arrastre no desplace los paneles con scroll.
- Márgenes seguros en móviles con muesca y en tabletas; en un Mac grande la interfaz puede verse pequeña.
- Rendimiento en móviles modestos (luces puntuales, partículas, ViewportFrames del feed).
- Glifos de Gotham (comillas tipográficas “ ” y ’).
- No hay sonido ni guardado persistente: salir reinicia la partida.
