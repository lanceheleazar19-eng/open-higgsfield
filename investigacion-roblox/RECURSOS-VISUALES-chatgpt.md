# THROW INTO DIMENSIONS: lista definitiva de recursos visuales para ChatGPT (v1.0)

> **Para quién:** ChatGPT, como director de arte, y el propietario, que aprueba.
> **Qué es:** la lista **completa y priorizada** de todas las referencias visuales originales que necesita el juego: criaturas, mutaciones, mapas, portales, cápsulas, interfaces, tienda, vestíbulo, logotipo, marketing y secuencias cinematográficas.
> **Reglas del proyecto:**
> - **Claude no genera imágenes.**
> - **No se programa nada hasta que el propietario apruebe la estética definitiva (Puerta P0).**
> - Basado en el GDD v1.1 (`GDD-throw-into-dimensions.md`).

**Leyenda:** ✅ verificado · 🟡 de terceros o por confirmar · 🔶 estimación o propuesta mía.

---

## Resumen

| Prioridad | Cuándo | Contenido | Imágenes 🔶 |
|---|---|---|---|
| **P0: Puerta estética** | **Ya** (bloquea el código) | Ronda A: 3 estilos. Ronda B: paquete de aprobación en el estilo elegido | **~28** |
| **P1: Prototipo interno** | Fases 0-2 (3 dimensiones) | 33 criaturas, 3 mundos, cápsula, vestíbulo, base, la UI completa, iconos, mutaciones, tamaños y cinemáticas | **~305** |
| **P2: Lanzamiento público** | Fases 3-4 (6 dimensiones) | 32 criaturas, 3 mundos, tienda, cosméticos y marketing en inglés | **~285** |
| **P3: Después del lanzamiento** | Fase 5 | Neon Grid, Toxic Fallout Fields, Glacier Realm, temporadas y eventos | Por lotes |
| **Total hasta el lanzamiento** | | | **~620** |

Las cifras son aproximadas: si alguna imagen hay que rehacerla, suben.

---

## 1. Cómo trabajar con esta lista

### 1.1 Flujo de cada imagen
1. **ChatGPT genera** la imagen con la plantilla de la §3 y la ficha correspondiente.
2. **El propietario aprueba o rechaza la estética.**
3. **Claude revisa la viabilidad técnica** con la lista de la §1.5 y dice «OK para producción» o qué hay que cambiar.
4. **El propietario guarda el archivo** en el repositorio con este nombre y ruta:
   `arte/<P0|P1|P2>/<ID>_<nombre>_<tipo>_v<N>.png`
   Ejemplo: `arte/P1/criaturas/C09_volcanorex_B-orto_v2.png`.
5. **Estado** de cada ID: `Pendiente → Entregado → Aprobado → (Rehacer)`. Recomiendo llevarlo en una hoja de cálculo.

### 1.2 Tipos de recurso

| Etiqueta | Significado | Uso |
|---|---|---|
| **[REF]** | Referencia para modelar, animar o construir | No se sube a Roblox; Claude la reconstruye en 3D o en UI |
| **[FINAL]** | Recurso definitivo que se sube a Roblox tal cual | Iconos, logo, miniaturas, piezas de UI, insignias, pantalla de carga |
| **[STORY]** | Storyboard o fotogramas clave | Guía de cámara, ritmo y VFX de las cinemáticas |

### 1.3 Criaturas en dos etapas (para no desperdiciar trabajo)
- **Etapa A, concepto:** una imagen a color en vista 3/4. **El propietario la aprueba primero.**
- **Etapa B, producción:** solo **después** de aprobar el concepto, se piden:
  - **B-orto:** hoja ortográfica con 4 vistas en una imagen (frente, lateral izquierdo, espalda y arriba). Las vistas en **una sola imagen** salen más coherentes entre sí que si se generan por separado. Si no salen coherentes, se piden por separado.
  - **B-piezas:** despiece de las partes móviles con los puntos de unión marcados y la **paleta en HEX**.
  - **B-poses:** 4 poses clave (reposo, movimiento, movimiento firma y pose de revelación).
  - **Extra para Legendario y Mítico, B-firma:** 4-6 fotogramas clave del movimiento firma.
  - **Extra para Mítico y Anomalía, B-revelación:** un storyboard de 6-8 viñetas de su cinemática exclusiva.

### 1.4 Coherencia de estilo
- La **Biblia de estilo** (P0-B01), una vez aprobada, se **adjunta en cada conversación** con ChatGPT, junto con 2-3 imágenes ya aprobadas como referencia.
- Lo ideal es **una conversación o proyecto de ChatGPT por dimensión**, para mantener la paleta y el tono.
- Las criaturas de una misma dimensión se piden en la misma sesión siempre que sea posible.

### 1.5 Lista de revisión técnica de Claude (cada imagen)
- [ ] **Silueta** reconocible en negro a 64 px y distinta de las demás criaturas.
- [ ] Ortográfica real: sin perspectiva, con las vistas alineadas y a la misma escala.
- [ ] Respeta el número máximo de colores y trae la paleta en HEX.
- [ ] Las piezas se pueden separar para el rig (Motor6D) y los puntos de unión tienen sentido.
- [ ] **Sin texto** incrustado (salvo el logo) y sin marcas de agua.
- [ ] Coherente con la Biblia de estilo y con su dimensión.
- [ ] **No se parece** a personajes, marcas ni juegos existentes (Pokémon, Jurassic Park, Disney, Minecraft, Throw Food For Animals, Snipe For Animals…).
- [ ] Viable en Roblox: el detalle no exige más polígonos de los presupuestados (GDD §17.6).

---

## 2. Especificaciones globales (obligatorias)

### 2.1 Reglas generales
- **No incrustar texto** en ninguna imagen, salvo el **logotipo** (en inglés). El juego está en **inglés y español** y todo el texto se pone en el motor para poder traducirlo.
  - En las maquetas de UI se permite **texto provisional en inglés** porque son [REF]. Además, 3 maquetas se piden en español para comprobar que los textos largos caben (P1-UI-40).
  - Los glifos inventados de cada dimensión **sí** se permiten.
- **Todo original.** Sin personajes, logos ni estilos reconocibles de terceros, y sin símbolos religiosos reales (en Pharaoh's Curse se usan pictogramas inventados).
- **Público:** de 9 a 16 años. El terror es solo suave y «cute-creepy»: sin sangre, sin heridas y sin sustos de verdad.

### 2.2 Especificaciones por tipo

| Tipo | Formato 🔶 | Fondo | Luz y estilo | Notas |
|---|---|---|---|---|
| Concepto de criatura (A) | 1024×1024 | Gris neutro liso `#808080` | Luz de estudio suave, vista 3/4 y cuerpo entero | Una sola criatura, centrada |
| Hoja ortográfica (B-orto) | 1536×1536 o la máxima disponible; 2×2 vistas | `#808080` liso | **Luz plana, sin sombras ni perspectiva** | Con el estilo vóxel: **rejilla visible** de 32×32 (criaturas S/M) o 64×64 (L/XL) en cada vista |
| Despiece y paleta (B-piezas) | 1536×1024 | `#808080` | Plana | Piezas separadas con flechas y puntos de unión; paleta de **≤ 12-16 colores** en HEX |
| Poses (B-poses) y firma (B-firma) | 1536×1024 | `#808080` | Plana | Misma escala en todas las poses |
| *Key art* de dimensión o del vestíbulo | 1536×1024 (16:9) | Escena | Iluminación final de la dimensión | Sin texto |
| Zona y diorama | 1536×1024 | Escena | Iluminación final | Una zona por imagen |
| Módulo de recorrido | 1536×1024 | `#808080` | Plana; **vista lateral ortográfica** | Módulo «encadenable»: los bordes izquierdo y derecho deben poder enlazarse |
| Portal y barrera | 1024×1024 | `#808080` | Plana (frente) o de estudio (3/4) | Incluir la versión «activo» con brillo |
| Panorámica de cielo | 1536×1024 | — | Final | **[REF]**: el cielo se construye en el motor con Atmosphere y Sky |
| Maqueta de pantalla UI | 1536×1024 (PC 16:9 y móvil horizontal) | — | Final | **[REF]** con texto provisional |
| Kit de UI | 1024×1024, **fondo transparente** | Transparente | Final | **[FINAL]**: piezas sin texto con margen para estirarlas (*9-slice*) |
| Iconos | 1024×1024, **transparente**, rejilla de 4×4 | Transparente | Final | **[FINAL]**: Claude los recorta y los reduce a 256 px |
| Storyboard | 1536×1024, de 6 a 8 viñetas | — | Boceto limpio a color | **[STORY]**: anotaciones con flechas de cámara (sin texto largo) |
| Icono del juego | 1024×1024 | Escena | Final | **[FINAL]**: Roblox lo usa a 512×512 🟡 (confirmar en el Creator Dashboard) |
| Miniaturas | 1536×1024 (16:9) | Escena | Final | **[FINAL]**: Roblox recomienda 1920×1080 🟡; Claude ajusta el tamaño; **sin texto** |
| Plantillas para TikTok | 1024×1536 (9:16) | — | Final | **[FINAL]**: marcos sin texto |

### 2.3 Tamaño de cada criatura
- **S (pequeña):** rejilla de 32×32.
- **M (mediana):** rejilla de 32×32 o 48×48.
- **L (grande):** rejilla de 64×64.
- **XL (colosal):** rejilla de 64×64, con más detalle en la cabeza.
- El tamaño de cada criatura viene en su ficha (§7).
- **Esto solo aplica si se elige el estilo vóxel.** Con *low-poly* o vinilo se quita la rejilla y se mantiene la vista ortográfica.

---

## 3. Plantillas de prompt (en inglés)

Sustituir los campos `[ENTRE CORCHETES]`. Añadir siempre: *«Attached: style bible + approved references. Match them exactly.»*

**A. Concepto de criatura**
```
Concept art of [NAME], an original creature for a Roblox collecting game, [STYLE: chunky toy-like voxel /
stylized low-poly / smooth vinyl toy], 3/4 view, full body, centered. [VISUAL BRIEF FROM §7].
Personality: [PERSONALITY], shown in pose and expression. Palette: [PALETTE HINT]. Readable silhouette,
kid-friendly, appealing. Plain #808080 background, soft studio light. No text, no watermark,
not resembling any existing franchise or character.
```

**B-orto. Hoja ortográfica**
```
Orthographic model sheet of [NAME] (same design as the attached approved concept), 2x2 layout:
FRONT, LEFT SIDE, BACK, TOP. Same scale in all views, aligned, no perspective, flat even lighting,
no shadows, plain #808080 background. [VOXEL ONLY: visible [32x32 / 64x64] pixel grid in each view,
flat colors, max [12] colors]. No text labels.
```

**B-piezas. Despiece y paleta**
```
Exploded parts sheet of [NAME]: head, jaw, torso, each leg, wings, tail [ADAPT] separated with small gaps,
joint pivot points marked with dots, same style and scale as the model sheet, flat lighting,
#808080 background. Add a row of color swatches (palette) on the bottom. No text except hex codes.
```

**B-poses. Poses**
```
Pose sheet of [NAME]: 4 poses in a row — idle, [walk / fly / swim / float], signature move ([SIGNATURE]),
proud reveal pose. Same scale, flat lighting, #808080 background, no text.
```

**E. Key art de dimensión**
```
Key art of [DIMENSION], a world in a Roblox game, [STYLE], wide 16:9. Mood: [MOOD/TIME OF DAY].
Palette: [PALETTE]. Show [ZONES / LANDMARKS] and a dimensional capsule flying through a glowing portal.
Cinematic lighting, readable shapes, no text, no logos.
```

**G. Módulo de recorrido**
```
Side-view orthographic track module for a flying sequence in [DIMENSION], zone [ZONE NAME]:
[CONTENT]. Tileable left and right edges, foreground + midground layers clearly separated,
[STYLE], flat lighting, #808080 background, no text.
```

**I. Pantalla de UI**
```
Roblox game UI mockup, [SCREEN NAME], [mobile landscape / PC 16:9], bright colorful modern style matching
the attached style bible: rounded panels with thick outlines, gradient headers, big icons, chunky buttons.
Placeholder English text only. Safe margins for phone notches. Show [CONTENT LIST].
```

**J. Iconos o kit de UI [FINAL]**
```
Sheet of [N] game icons in a 4x4 grid on a TRANSPARENT background, consistent style (thick outline,
soft gradient, slight 3D), each icon centered in its cell with padding: [LIST]. No text.
```

**K. Storyboard**
```
Storyboard, [N] panels, for the [SEQUENCE] cinematic in a Roblox game. Panel by panel: [BEATS].
Indicate camera moves with arrows, clean colored sketches in the approved style, no dialogue text.
```

---

## 4. PUERTA P0: aprobación de la estética (BLOQUEA EL CÓDIGO)

### 4.1 Ronda A: exploración de estilos (6 imágenes)

Mismos sujetos en los tres estilos para comparar de forma justa: **Chomplet** (Común), **Aurelion** (Mítico), la **cápsula** y un **rincón de Primordial Isle**.

| ID | Imagen | Tipo | Cantidad |
|---|---|---|---|
| P0-A01 | **Estilo 1, «vóxel juguete»** (cubos gruesos, como los vídeos de referencia): Chomplet y Aurelion juntos | [REF] | 1 |
| P0-A02 | Estilo 1: la cápsula volando por un portal sobre Primordial Isle | [REF] | 1 |
| P0-A03 | **Estilo 2, «*low-poly* facetado estilizado»**: Chomplet y Aurelion | [REF] | 1 |
| P0-A04 | Estilo 2: la cápsula, el portal y Primordial Isle | [REF] | 1 |
| P0-A05 | **Estilo 3, «juguete de vinilo»** (formas suaves y biseladas): Chomplet y Aurelion | [REF] | 1 |
| P0-A06 | Estilo 3: la cápsula, el portal y Primordial Isle | [REF] | 1 |

**Lo que el propietario debe saber antes de elegir** 🔶:

| Estilo | Ventaja | Coste y riesgo de producción (65 criaturas) |
|---|---|---|
| 1. Vóxel juguete | **El más rápido y fiable**: Claude puede convertir automáticamente las vistas ortográficas en modelos 3D. Encaja con lo que ya funciona en el género ✅ | Bajo. La diferenciación tiene que venir de la iluminación, los VFX y el diseño |
| 2. *Low-poly* | Aspecto más «premium» y propio | Medio: modelado semimanual (Blender o Cube 3D, con limpieza) |
| 3. Vinilo | El más distintivo y «coleccionable» | **Alto**: modelado manual; es el más difícil de mantener en 65 criaturas con 0 € de presupuesto |

Mi recomendación técnica es el **estilo 1 o un híbrido 1+2** (criaturas en vóxel y escenarios *low-poly*). La decisión es del propietario.

### 4.2 Ronda B: paquete de aprobación en el estilo elegido (~22 imágenes)

| ID | Imagen | Tipo | Cantidad |
|---|---|---|---|
| P0-B01 | **Biblia de estilo**: proporciones (cabeza y cuerpo por rareza), contorno, sombreado, materiales, familias de paletas de las 6 dimensiones y ejemplos de qué hacer y qué no | [REF] | 1 |
| P0-B02 | **Logotipo** «Throw into Dimensions!» (en inglés), con la cápsula atravesando un portal; variante con el subtítulo «RIFT»; fondo transparente | [FINAL] candidato | 3 opciones |
| P0-B03 | **Cápsula dimensional**, concepto en 3/4 | [REF] | 3 variantes |
| P0-B04 | *Key art* de **Primordial Isle** | [REF] | 1 |
| P0-B05 | *Key art* de **Dragonhold** (prueba el rango del estilo: noche y fuego) | [REF] | 1 |
| P0-B06 | *Key art* del **vestíbulo**: el Muelle de Lanzamiento central con las Estaciones alrededor | [REF] | 1 |
| P0-B07 | **Conceptos de criatura (A)** que prueban la escala de rareza: Chomplet (Común), Ptero-Pip (Raro), Volcanorex (Legendario), Aurelion (Mítico) y The Watcher (Anomalía) | [REF] | 5 |
| P0-B08 | **Prueba de mutaciones**: Volcanorex en Áurea, Eco, Invertida, Prisma y Fractura | [REF] | 1 |
| P0-B09 | **Fotograma clave de revelación Legendaria** (Volcanorex con rayos dorados), en 16:9 y 9:16 | [STORY] | 2 |
| P0-B10 | **HUD** en móvil horizontal y en PC (botón LANZAR, barra con la franja dorada, Éter, ancla, suerte) | [REF] | 2 |
| P0-B11 | **Tienda** (pestaña de cápsulas con vista previa y «What you get») | [REF] | 1 |
| P0-B12 | **Sistema visual de rarezas**: 7 colores y formas de icono, marcos de tarjeta e insignias | [REF] | 1 |

**Criterios de aprobación** (los comprueba el propietario, con mi informe técnico):
1. ¿Se lee bien en un móvil pequeño?
2. ¿Se distinguen las rarezas sin depender solo del color?
3. ¿La UI, las criaturas y los mundos parecen del mismo juego?
4. ¿Es claramente distinto de la competencia?
5. ¿Es viable producirlo 65 veces?

**Cuando se apruebe P0:** se fija el estilo (D7) y empieza la Fase 0, y con ella la programación.

---

## 5. P1: prototipo interno (3 dimensiones)

Se entregan **en 3 lotes**, cada uno antes de la fase que lo necesita.

### Lote 1 (para la Fase 0: validar el proceso de arte) (~25)

| ID | Imagen | Tipo | Cantidad |
|---|---|---|---|
| P1-L1-01 | **Cápsula: hoja ortográfica** (frente, lateral, espalda y arriba) | [REF] | 1 |
| P1-L1-02 | Cápsula: despiece (carcasa, núcleo, aletas, anillo de luz) y paleta | [REF] | 1 |
| P1-L1-03 | Cápsula: **secuencia de apertura** en 4 fotogramas | [STORY] | 1 |
| P1-L1-04 | Cápsula: estados en vuelo (cargando, Perfecto, estela, impacto) | [REF] | 1 |
| P1-L1-05 | **Avatar lanzando:** preparación, tensión, suelta y seguimiento (6 fotogramas) | [STORY] | 1 |
| P1-L1-06 | Avatar: 2 poses de celebración | [REF] | 1 |
| P1-L1-07 | **Chomplet**: B-orto, B-piezas y B-poses | [REF] | 3 |
| P1-L1-08 | **Volcanorex**: B-orto, B-piezas, B-poses y B-firma | [REF] | 4 |
| P1-L1-09 | **Hojas de los 5 arquetipos** (cuadrúpedo, bípedo, volador, serpiente/tentáculo y flotante): reposo, movimiento y ataque o firma, con las articulaciones marcadas | [REF] | 5 |
| P1-L1-10 | Storyboard: **secuencia de lanzamiento** completa | [STORY] | 1 |
| P1-L1-11 | Storyboards: **revelación Rara** y **revelación Legendaria** | [STORY] | 2 |
| P1-L1-12 | Plataforma de lanzamiento individual (ortográfica y 3/4) | [REF] | 2 |

### Lote 2 (para la Fase 1: vertical slice de Primordial Isle) (~120)

| ID | Imagen | Tipo | Cantidad |
|---|---|---|---|
| P1-L2-01 | **Las 8 criaturas restantes de D1** (C02-C08 y C10): conceptos A (Ptero-Pip ya está en P0) | [REF] | 7 |
| P1-L2-02 | Producción B de esas 8 (orto, piezas, poses; firma y revelación para Brontowhisper) | [REF]/[STORY] | ~26 |
| P1-L2-03 | **Paquete de entorno de D1**: hoja de paleta y luz, 5 zonas (Amber Beach → Origin Crater), 6 módulos de recorrido, portal (frente y 3/4), panorámica de cielo, diorama de aterrizaje, 2 hojas de *props* y alfabeto de glifos | [REF] | 19 |
| P1-L2-04 | **Hábitat de D1** para la base (concepto y ortográfica) | [REF] | 2 |
| P1-L2-05 | **Kit de UI**: botones (estados normal, pulsado y desactivado), paneles, pestañas, interruptores, deslizadores, barras de progreso, marcos por rareza y fondo de notificación | [FINAL] | 4 hojas |
| P1-L2-06 | **Pantallas de UI** (móvil y PC): estados de la barra de carga, inventario, mejoras, **tarjeta de revelación**, superposiciones del tutorial y notificaciones | [REF] | 10 |
| P1-L2-07 | **Iconos, lote 1**: Éter, 4 mejoras, 7 rarezas, 6 tamaños, 5 mutaciones, menú principal y bloqueado/nuevo | [FINAL] | 3 hojas |
| P1-L2-08 | **Hojas de reglas de mutación** (5): cada mutación aplicada a 3 arquetipos distintos, con notas de material, brillo, partículas y animación (Eco: copias con retardo; Fractura: piezas flotando) | [REF] | 5 |
| P1-L2-09 | **Comparativa de tamaños** (Normal → Titánico junto a un avatar) y **regla holográfica** | [REF] | 2 |
| P1-L2-10 | Storyboards: revelaciones **Común**, **Épica** y **Mítica genérica**, **crecimiento de tamaño** y **barrido de mutación** | [STORY] | 5 |
| P1-L2-11 | Storyboard: **intro del tutorial** con la Dra. Vex | [STORY] | 1 |
| P1-L2-12 | **Dr. Vex** (NPC holográfico): hoja de personaje y 3 expresiones | [REF] | 2 |
| P1-L2-13 | **Estación (base)**: concepto, planta cenital, pedestal y estados del expositor, y terminales (Bestiario, Mejoras y Ancla) | [REF] | 4 |
| P1-L2-14 | **Decoraciones** de la base (10 objetos en 2 hojas) | [REF] | 2 |
| P1-L2-15 | **Vestíbulo, producción:** planta cenital del servidor (Muelle y 8 parcelas), monumento o portal central (2), paneles físicos de clasificaciones, zona de aparición y quiosco de tienda | [REF] | 6 |

### Lote 3 (para la Fase 2: Buccaneer Seas, Dragonhold y las primeras Anomalías) (~160)

| ID | Imagen | Tipo | Cantidad |
|---|---|---|---|
| P1-L3-01 | **20 criaturas de D2 y D3** (C11-C30): conceptos A | [REF] | 20 |
| P1-L3-02 | Producción B de las 20 (más firma en los Legendarios y Míticos y revelación en los Míticos) | [REF]/[STORY] | ~66 |
| P1-L3-03 | **Paquete de entorno de D2** (con su *key art*) y **de D3** (el *key art* ya está en P0) | [REF] | 21 + 20 |
| P1-L3-04 | Hábitats de D2 y D3 | [REF] | 4 |
| P1-L3-05 | **Anomalías A1-A3** (The Watcher, Glitchmaw, Staticpuff): A (salvo The Watcher, que ya está en P0), B, firma y revelación propia | [REF]/[STORY] | ~16 |
| P1-L3-06 | Storyboard de la **revelación de Anomalía genérica** («glitch») | [STORY] | 1 |
| P1-L3-07 | Storyboards de **transición por portal**: D1→D2 y D2→D3, y **choque contra la Barrera** | [STORY] | 3 |
| P1-L3-08 | **Barrera dimensional** (intacta, agrietada y rota) | [REF] | 1 |
| P1-L3-09 | Storyboard de **primer descubrimiento mundial** | [STORY] | 1 |
| P1-L3-10 | **Resto de pantallas de UI** (móvil y PC): bestiario (lista y ficha), selección de cápsula, índice de dimensiones/ancla, estadísticas, clasificaciones, descubrimientos, **ajustes con selector de idioma**, panel de probabilidades, edición de base y ventana de visita | [REF] | ~20 |
| P1-L3-11 | Variantes para **mando** (HUD y bestiario con los botones del mando) | [REF] | 2 |
| P1-UI-40 | **Comprobación del español:** inventario, mejoras y tarjeta de revelación con el texto provisional en español (~30 % más largo) | [REF] | 3 |
| P1-L3-12 | **Iconos, lote 2**: dimensiones (6), estadísticas, clasificaciones, social (Me gusta, visitar), ajustes, idioma y eventos | [FINAL] | 2 hojas |
| P1-L3-13 | **Tormenta de la Grieta**: cielo del evento y banner sin texto | [REF]/[FINAL] | 2 |
| P1-L3-14 | Escaparate de mutaciones de D2 y D3 (el Legendario de cada una con las 5 mutaciones) | [REF] | 2 |

---

## 6. P2: lanzamiento público (6 dimensiones, tienda y marketing)

### Lote 4 (para la Fase 3: Pharaoh's Curse, Olympus Heights y Starfall Void) (~210)

| ID | Imagen | Tipo | Cantidad |
|---|---|---|---|
| P2-L4-01 | **30 criaturas de D4-D6** (C31-C60): conceptos A | [REF] | 30 |
| P2-L4-02 | Producción B de las 30 (más firma y revelación) | [REF]/[STORY] | ~99 |
| P2-L4-03 | **Paquetes de entorno de D4, D5 y D6** (con su *key art*) | [REF] | 3 × 22 |
| P2-L4-04 | **Anomalías A4-A5** (Mirrormite, Nullwing). Mirrormite muestra la versión «cromo» neutra y 3 ejemplos con los colores de un avatar | [REF]/[STORY] | ~12 |
| P2-L4-05 | Storyboards de **transición por portal**: D3→D4, D4→D5 y D5→D6 | [STORY] | 3 |
| P2-L4-06 | Escaparate de mutaciones de D4-D6 | [REF] | 3 |

### Lote 5 (para la Fase 4: tienda, cosméticos y marketing) (~75)

| ID | Imagen | Tipo | Cantidad |
|---|---|---|---|
| P2-L5-01 | **Skins de cápsula**: 6 de tienda, 6 que se ganan (una por set «Maestro» de cada dimensión) y la de **Fundador** («Prototipo 001»). Cada una con concepto 3/4 y hoja ortográfica | [REF] | 26 |
| P2-L5-02 | **Estelas de lanzamiento** (5) | [REF] | 5 |
| P2-L5-03 | **Marcos de revelación** (3): referencia y recurso de UI | [REF]+[FINAL] | 6 |
| P2-L5-04 | Poses y celebraciones de la tienda (4) | [STORY] | 1 |
| P2-L5-05 | 10 decoraciones más y **5 temas de Estación** (suelo, pared y luz, entre ellos «Laboratorio Neón») | [REF] | 2 + 5 |
| P2-L5-06 | **Estatua de Fundador** para la base | [REF] | 1 |
| P2-L5-07 | **Iconos de producto** de la tienda (~35: skins, estelas, marcos, poses, packs, temas, Fundador y Estudio de Creador) | [FINAL] | 3 hojas |
| P2-L5-08 | **Confirmación de compra** y estados de la tienda (sin patrones engañosos) | [REF] | 2 |
| P2-L5-09 | **Logotipo final**: color, monocromo, horizontal y solo símbolo (en inglés) | [FINAL] | 4 |
| P2-L5-10 | **Icono del juego**: 3 opciones para pruebas A/B, **sin texto** | [FINAL] | 3 |
| P2-L5-11 | **Miniaturas** 16:9, **sin texto** (sirven para los dos idiomas): portales, revelación Mítica, Estación, comparativa de tamaños y Anomalía | [FINAL] | 5 |
| P2-L5-12 | Storyboard del **tráiler** de 30 s (en inglés, 12 viñetas) | [STORY] | 1 |
| P2-L5-13 | **Plantillas para TikTok y Shorts** (9:16, sin texto: marco de clip, portada y fondo para el *hook*) | [FINAL] | 3 |
| P2-L5-14 | Icono y banner del **grupo de Roblox** | [FINAL] | 2 |
| P2-L5-15 | **Insignias** (*badges*) de logros (~20) | [FINAL] | 2 hojas |
| P2-L5-16 | **Pantalla de carga** sin texto | [FINAL] | 1 |
| P2-L5-17 | Creatividades para Ads Manager (solo si se activan los anuncios) | [FINAL] | 3 |

---

## 7. P3: después del lanzamiento (orientativo)

| Lote | Contenido |
|---|---|
| Actualización 1 | **Neon Grid**: paquete de entorno y 10 criaturas |
| Actualización 2 | **Toxic Fallout Fields**: paquete de entorno y 10 criaturas |
| Temporada 1 | Arte del **Pase Dimensional**, recompensas cosméticas e iconos |
| Invierno de 2027 | **Glacier Realm** (evento): entorno, criaturas de evento y cosméticos |
| Continuo | Skins nuevas, eventos y miniaturas de cada actualización |

---

## 8. Fichas de las 65 criaturas (para los prompts)

**Tamaño:** S, M, L o XL (§2.3). **Breve visual** en inglés, para pegarlo directamente en la plantilla A.

### D1 Primordial Isle (paleta: verde helecho, naranja lava, ámbar)

| ID | Nombre | Rareza | Tam. | Arquetipo | Breve visual (EN) | Movimiento firma |
|---|---|---|---|---|---|---|
| C01 | Chomplet | Común | S | Bípedo | Chubby baby raptor, oversized head, tiny arms, big round eyes, toothy grin, always chewing; lime green, cream belly, orange stripes | Rapid chomp with cheek puff |
| C02 | Mossback | Común | M | Cuadrúpedo | Baby ankylosaur with moss and tiny red mushrooms on its armored back, sleepy half-closed eyes, club tail; olive, moss, brown | Yawns and curls into a mossy ball |
| C03 | Pebblebeak | Poco común | S | Bípedo | Small feathered oviraptor holding a shiny pebble in its beak, curious head tilt; teal feathers, grey, yellow beak | Juggles its pebble |
| C04 | Trikoko | Poco común | M | Cuadrúpedo | Triceratops calf whose frill looks like a split coconut shell, three stubby horns, stubborn look; tan, coconut brown, cream | Headbutt charge with dust burst |
| C05 | Ptero-Pip | Raro | S | Volador | Pterosaur chick with too-big wings and a fluffy head tuft, clumsy; sky blue, coral wing membranes | Tumbles mid-air then recovers proudly |
| C06 | Spinosnap | Raro | M | Bípedo | Spinosaurus with a sunset-fan sail, holding a fish, smug; aqua, sunset orange | Catches a fish and shows it off |
| C07 | Thunderhorn | Épico | L | Cuadrúpedo | Ceratopsian with a jagged crest crackling with electricity, protective stance; slate blue, electric yellow | Stomp + crest lightning |
| C08 | Prismaback | Épico | L | Cuadrúpedo | Shy stegosaurus with translucent crystal back plates that refract rainbows; lavender, crystal cyan and pink | Hides, then plates flash rainbow |
| C09 | Volcanorex | Legendario | L | Bípedo grande | Big theropod of dark basalt rock with glowing lava cracks, smoke from nostrils, proud; charcoal, lava orange, yellow | Roar with ember burst |
| C10 | Brontowhisper | Mítico | XL | Cuadrúpedo grande | Colossal gentle sauropod, extremely long neck wrapped in flowing aurora ribbons, serene eyes; soft teal, aurora green and pink | Raises neck, aurora ripples across the sky |

### D2 Buccaneer Seas (paleta: turquesa, arena blanca, oro y madera)

| ID | Nombre | Rareza | Tam. | Arquetipo | Breve visual (EN) | Movimiento firma |
|---|---|---|---|---|---|---|
| C11 | Barnacrab | Común | S | Cuadrúpedo (lateral) | Grumpy crab covered in barnacles, one claw much bigger; rust red, barnacle grey | Angry claw snaps |
| C12 | Puffcannon | Común | S | Flotante | Pufferfish that inflates into a perfect cannonball shape with a fuse-like fin; iron black, yellow spots | Inflates and "fires" a puff |
| C13 | Gullbeard | Poco común | S | Volador | Seagull with a big curly feather "beard" and a dark eye-patch-shaped marking, sneaky thief; white, grey, black | Steals a gold coin |
| C14 | Sharkhook | Poco común | M | Serpiente/nadador | Young shark whose dorsal fin is shaped like a pirate hook, cocky grin; steel blue, white belly | Spin flashing its hook fin |
| C15 | Lanternjelly | Raro | M | Flotante | Jellyfish whose bell is a glowing ship lantern, rope-like tentacles, dreamy; amber glow, translucent teal | Pulses light |
| C16 | Anchor Turtle | Raro | M | Cuadrúpedo | Sea turtle with an anchor-shaped shell and chain patterns, wise old eyes; verdigris green, iron grey | Plants shell like an anchor |
| C17 | Sirenfish | Épico | L | Serpiente | Elegant eel with long veil fins like a gown, sings musical bubble rings; pearl, violet, aqua | Sings rings of bubbles |
| C18 | Bonewhale | Épico | L | Flotante grande | Ghostly translucent whale with visible skeleton, glowing eyes, melancholic, soft spooky; pale cyan, bone white | Mournful call with ghost mist |
| C19 | Inkmaw | Legendario | L | Tentáculos | Theatrical kraken, tentacles dripping ink, dramatic gestures; deep purple, ink black, gold eyes | Spiral ink splash |
| C20 | Maelstrom Serpent | Mítico | XL | Serpiente grande | Leviathan coiled as a whirlpool, water-spiral body, imposing; deep navy, white foam, turquoise | Spins into a giant maelstrom |

### D3 Dragonhold (paleta: púrpura nocturno, piedra gris, fuego y oro)

| ID | Nombre | Rareza | Tam. | Arquetipo | Breve visual (EN) | Movimiento firma |
|---|---|---|---|---|---|---|
| C21 | Emberkit | Común | S | Cuadrúpedo | Kitten-lizard with a flame tail and ember freckles, playful; orange, red, yellow | Chases its own flame tail |
| C22 | Moatfrog | Común | S | Cuadrúpedo (salto) | Lazy frog whose head is shaped like a dented knight helmet; swamp green, steel | Long tongue snatch |
| C23 | Armordillo | Poco común | M | Cuadrúpedo (rodar) | Armadillo with knightly plate armor and a blue tabard trim, loyal; silver, royal blue | Rolls into a steel ball |
| C24 | Gargoylet | Poco común | S | Volador | Baby stone gargoyle with small wings and a mischievous grin; stone grey, moss | Freezes as a statue, then winks |
| C25 | Wyrmling | Raro | M | Cuadrúpedo con alas | Newborn dragon with tiny wings and eggshell still on its head, clumsy; green, cream | Tries to breathe fire, sneezes smoke |
| C26 | Gryphlet | Raro | M | Volador | Griffin chick (eagle front, lion-cub back), brave stance; gold, white, brown | Brave screech |
| C27 | Hearthdrake | Épico | L | Cuadrúpedo con alas | Cozy fireplace dragon with chimney-like back spikes puffing warm smoke, kind; brick red, warm orange | Puffs smoke rings |
| C28 | Basilisk King | Épico | L | Serpiente | Serpent with a natural crown crest, arrogant gaze, emerald scales; emerald, gold | Crown flares, glowing gaze |
| C29 | Crownwing | Legendario | L | Volador grande | Huge royal griffin with a crown-shaped feather crest and banner-like tail feathers, noble; royal blue, gold, white | Royal wing-spread salute |
| C30 | Aurelion, the Dragon Monarch | Mítico | XL | Volador grande | Ancient golden dragon, majestic, gem-studded chest, long swept horns; gold, ivory, ruby | Golden fire roar into the sky |

### D4 Pharaoh's Curse (paleta: arena dorada, lapislázuli, turquesa, negro y verde «maldición»; terror suave)

| ID | Nombre | Rareza | Tam. | Arquetipo | Breve visual (EN) | Movimiento firma |
|---|---|---|---|---|---|---|
| C31 | Scarablet | Común | S | Cuadrúpedo (insecto) | Tiny iridescent scarab rolling a small glowing sun-ball, hardworking; blue-green, gold | Pushes the ball, which glows |
| C32 | Dunehop | Común | S | Bípedo (salto) | Jerboa with huge ears and linen bandage wraps on its legs, nervous; sand, linen white | Panic hops |
| C33 | Camelump | Poco común | M | Cuadrúpedo | Chubby camel whose humps look like stacked clay pots, lazy; tan, terracotta | Lies down with a big sigh |
| C34 | Cobrette | Poco común | S | Serpiente | Small cobra with an eye pattern on its hood, dramatic diva; black, gold, turquoise | Hood-flare pose |
| C35 | Wrapkitten | Raro | S | Cuadrúpedo | Sacred black cat half-wrapped in mummy bandages, glowing green eyes, curious; black, linen, gold, green | Bandage unravels playfully |
| C36 | Ibisage | Raro | M | Volador | Ibis scribe with a reed-pen beak and a papyrus scroll, wise; white, black, lapis | Writes glowing invented glyphs in the air |
| C37 | Sphinxling | Épico | L | Cuadrúpedo con alas | Sphinx cub: lion cub with small wings and striped headdress-like fur, smug riddler; gold, lapis stripes | Smug sit, riddle-glyph bubble |
| C38 | Wrapwraith | Épico | L | Flotante | Floating spirit made of bandages with two glowing eyes, mischievous, slightly spooky; linen, cursed green glow | Bandages whip and spin |
| C39 | Duskjackal | Legendario | L | Cuadrúpedo grande | Large jackal tomb guardian with obsidian fur and a golden collar, solemn (original design, not a deity); obsidian, gold, lapis | Howl, glowing eyes, sand swirl |
| C40 | Sunbearer Scarab | Mítico | XL | Volador grande | Colossal golden scarab carrying a miniature sun between its front legs, wings of light; gold, amber, white light | Lifts the sun, sunburst |

### D5 Olympus Heights (paleta: mármol blanco, azul cielo, oro y verde oliva)

| ID | Nombre | Rareza | Tam. | Arquetipo | Breve visual (EN) | Movimiento firma |
|---|---|---|---|---|---|---|
| C41 | Olivowl | Común | S | Volador | Little owl holding an olive branch, leaf-shaped "glasses" markings, studious; brown, olive green, cream | Unrolls a tiny scroll and hoots |
| C42 | Ramblet | Común | S | Cuadrúpedo | Lamb with shiny golden fleece, vain, posing; gold, white | Shakes fleece, sparkles |
| C43 | Pegapony | Poco común | M | Cuadrúpedo con alas | Pegasus foal with oversized fluffy wings, hyperactive; white, sky-blue mane | Zooms in loops |
| C44 | Harpeep | Poco común | S | Volador | Harpy chick: bird with a wild punk feather crest, very loud; bronze, purple | Screech with sound rings |
| C45 | Cerbepup | Raro | M | Cuadrúpedo | Three-headed puppy: one sleepy, one grumpy, one happy head; charcoal, ember-red eyes | Heads argue, then bark together |
| C46 | Minotot | Raro | M | Bípedo | Minotaur calf standing on two legs, small horns, maze-pattern fur markings, stubborn; chestnut, bronze | Stamps and snorts |
| C47 | Chimeroo | Épico | L | Cuadrúpedo | Chimera cub: lion-cub body, little goat head on its back, snake tail, chaotic; gold, grey, green | The three parts act on their own |
| C48 | Hydralet | Épico | L | Serpiente (varias cabezas) | Hydra with three competitive heads; teal, purple | Heads multiply from 3 to 5 |
| C49 | Zephyrion | Legendario | L | Volador grande | Storm pegasus with lightning-bolt wings and a cloud mane, majestic; storm grey, electric blue, white | Rears up, lightning strike |
| C50 | Typhonix | Mítico | XL | Bípedo grande / serpiente | Storm titan: winged beast upper body with cloud mane, lower body of coiling serpents, lightning eyes; epic, slightly scary; dark slate, violet lightning | Storm-vortex roar |

### D6 Starfall Void (paleta: índigo profundo, violeta, magenta y oro estelar; belleza cósmica, nada de *glitch*)

| ID | Nombre | Rareza | Tam. | Arquetipo | Breve visual (EN) | Movimiento firma |
|---|---|---|---|---|---|---|
| C51 | Mooncrumb | Común | S | Cuadrúpedo | Pebble-sized moon-rock critter with craters and a sleepy face; pale grey, lilac shadows | Floats asleep, star-shaped "Z"s |
| C52 | Stardrop | Común | S | Flotante | Tiny falling-star blob with a sparkle tail, hyper; yellow, white, pink trail | Zig-zag dash with trail |
| C53 | Cometfox | Poco común | M | Cuadrúpedo | Fox with a blazing comet tail, mischievous; deep blue fur, cyan-white tail | Dash leaving a comet streak |
| C54 | Orbitle | Poco común | S | Cuadrúpedo (insecto) | Beetle with three tiny moons orbiting it, dizzy; indigo shell, moon colors | Moons speed up, it gets dizzy |
| C55 | Nebulynx | Raro | M | Cuadrúpedo | Lynx whose fur shows a slowly moving nebula, star-spark ear tufts, mysterious; violet, magenta, white | Fades into stars and reappears |
| C56 | Astrotoad | Raro | M | Cuadrúpedo (salto) | Toad with cratered moon skin and glowing spots, chill; moon grey, green glow | Big slow-motion low-gravity jump |
| C57 | Cosmoray | Épico | L | Volador (planeador) | Manta ray made of a starfield with constellation lines on its wings, graceful; midnight blue, star gold | Glides in a loop leaving stardust |
| C58 | Quasarmoth | Épico | L | Volador | Moth with wings of pulsing quasar light rings, shy; black, cyan, magenta | Wings pulse a light beam |
| C59 | Novawhale | Legendario | XL | Flotante grande | Ancient whale with a swirling galaxy inside its translucent body; indigo, galaxy pink and gold | Breaches through space spraying stars |
| C60 | Astraeon, the Constellation Beast | Mítico | XL | Cuadrúpedo grande | Majestic lion-wolf beast made of constellation lines and bright stars, semi-transparent body; white stars, gold lines, deep blue | Roar that draws new constellations |

### The Rift: Anomalías (identidad: realidad rota; negro, rojo-magenta, estática y aberración cromática; terror suave)

| ID | Nombre | Tam. | Arquetipo | Breve visual (EN) | Movimiento firma |
|---|---|---|---|---|---|
| A1 | The Watcher | M | Flotante | Floating eyeball surrounded by a ring of small eyes that blink out of sync; white, red iris, black | All eyes snap to look at the camera |
| A2 | Glitchmaw | M | Flotante | Jagged-mouthed blob whose silhouette keeps swapping into other creatures' shapes, pixel glitch, RGB split; black, magenta, cyan | Rapid shape-swap glitch |
| A3 | Staticpuff | S | Flotante | Fluffy black ball with TV static moving inside, two tiny white eyes; black, grey static | Crackles, sound cuts out |
| A4 | Mirrormite | M | Flotante | Small chrome-crystal mirror critter that copies the finder's avatar colors (show neutral chrome + 3 example color schemes) | Color-copy flash |
| A5 | Nullwing | M | Volador | Flat pure-white bird silhouette with a vibrating outline, no shading, like a hole in reality | Flickers and teleports |

---

## 9. Calendario de entregas propuesto 🔶

| Lote | Necesario antes de | Imágenes aprox. | Comentario |
|---|---|---|---|
| **P0, ronda A** | Ya | 6 | El propietario elige el estilo |
| **P0, ronda B** | Aprobación estética | ~22 | **Bloquea el código** |
| P1, lote 1 | Inicio de la Fase 0 | ~25 | Prueba del proceso de arte |
| P1, lote 2 | Inicio de la Fase 1 | ~120 | Los conceptos A primero y la producción B después |
| P1, lote 3 | Inicio de la Fase 2 | ~160 | Se puede entregar en 2-3 tandas |
| P2, lote 4 | Inicio de la Fase 3 | ~210 | Las 30 criaturas nuevas |
| P2, lote 5 | Inicio de la Fase 4 | ~75 | Tienda y marketing |

**Notas:**
- No conozco el límite diario de imágenes de la cuenta de ChatGPT del propietario. Si es bajo, la prioridad es siempre **P0 > producción de criaturas > entornos > UI > marketing**.
- **No hace falta tener todo un lote para empezar su fase:** basta con las imágenes de los primeros elementos. Por ejemplo, para la Fase 1 bastan la cápsula, Chomplet, Volcanorex y el entorno de D1.

## 10. Siguiente acción concreta
1. Copiar la **§4.1 (Ronda A)** y las plantillas de la **§3** en ChatGPT y generar **P0-A01 a P0-A06**.
2. El propietario elige un estilo (o un híbrido) y yo le mando mi valoración técnica de las tres opciones.
3. Ronda B → aprobación de la estética definitiva → **empieza la Fase 0** (y solo entonces, la programación).
