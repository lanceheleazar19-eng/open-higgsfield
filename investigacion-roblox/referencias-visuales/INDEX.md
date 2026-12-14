# Referencias visuales: índice y uso

Las imágenes de las carpetas 01 a 08 las generó ChatGPT, que hace de director de arte. Las de la carpeta 00 son fotogramas de los tres vídeos de referencia.

**Regla de estilo:** el aspecto definitivo es **vóxel**. Las imágenes low-poly o de vinilo solo sirven como referencia de concepto, color, distribución y composición. No se copian personajes ni recursos de otros juegos: los vídeos sirven para entender el género, no como fuente de arte.

| Carpeta | Imagen | Qué es | Cómo la usamos en el desarrollo |
|---|---|---|---|
| `00-videos-originales/` | 3 hojas de contacto | Fotogramas de los tres vídeos de referencia | Ritmo del lanzamiento, lectura de la barra de potencia, tamaño de los números en pantalla y densidad de efectos. Estilo vóxel cúbico. |
| `01-estilo-voxel-definitivo/` | `voxel-gameplay-y-10-criaturas.webp` | Maqueta de gameplay vóxel y las 10 criaturas de Primordial Isle en vóxel | **Referencia principal.** De aquí salen las proporciones, colores y siluetas de C01–C10 en `tools/voxel/creatures.py`, y el tono del recorrido. |
| `02-comparativa-estilos-p0/` | `comparativa-estilos-ronda-a.webp` | Comparativa de estilos de la ronda P0 | Histórico: documenta por qué se eligió el vóxel. No se usa para modelar. |
| `03-dimensiones-key-art/` | `tres-dimensiones-key-art.webp` | Key art de tres dimensiones (low-poly) | Paleta y ambiente de cada dimensión: Primordial Isle ahora; Buccaneer Seas para la vista previa tras la barrera. Solo color y composición. |
| `04-criaturas-conceptos/` | `hoja-criaturas-low-poly.webp` | Hoja de criaturas (low-poly) | Rasgos de cada especie (cresta, placas, cuernos, alas) y su lectura por rareza. Se traducen a vóxel; no se copia el modelado. |
| `05-mapa-primordial-isle/` | `mapa-zonas-y-panoramica.webp` | Mapa con sus zonas y una panorámica | Orden y color de las 5 zonas (Amber Beach → Origin Crater), río con cascadas, volcán y cráter. Es la base de `tools/voxel/mapgen.py`. |
| `06-lobby-bases-tienda/` | `lobby-portal-tienda-bases.webp` | Lobby con portal, tienda, pedestales y parcelas | Próxima fase: lobby, bases personales y tienda. La plaza de lanzamiento actual ya sigue esta idea (6 plataformas y 6 pedestales por jugador). |
| `07-capsula-y-lanzamiento/` | `capsula-plataforma-barra-secuencia.webp` | Cápsula, plataforma, barra de potencia y secuencia de lanzamiento | Modelo de la cápsula-huevo, plataforma, barra con franja dorada y aguja, y orden de los planos de cámara (`Flight.luau`). |
| `08-portal-y-revelacion/` | `lanzamiento-portal-revelacion-rarezas.webp` | Momentos clave: lanzamiento, portal, revelación, rarezas, lobby | Escalado de la revelación por rareza (rayos, oscurecido, órbita, latido) en `Reveal.luau` y colores de rareza en `Config.luau`. |

## Cómo pedir nuevas referencias a ChatGPT

1. Pedir solo lo que se va a construir en la siguiente iteración. No se generan lotes grandes antes de comprobar que la conversión a vóxel funciona.
2. Pedir vistas limpias: frontal, lateral y 3/4, sobre fondo neutro y con la paleta indicada.
3. Guardar cada imagen nueva en la carpeta de su categoría, con un nombre descriptivo, y añadir una fila a esta tabla.
