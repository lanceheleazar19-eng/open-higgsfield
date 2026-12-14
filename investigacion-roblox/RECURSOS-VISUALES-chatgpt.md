# THROW INTO DIMENSIONS: lista definitiva de recursos visuales para ChatGPT (v1.3)

> **Para quién:** ChatGPT, como director de arte, y el propietario, que aprueba.
> **Qué es:** la lista **completa y priorizada** de todas las referencias visuales originales que necesita el juego: criaturas, mutaciones, mapas, portales, cápsulas, interfaces, tienda, vestíbulo, logotipo, marketing y secuencias cinematográficas.
> **Reglas del proyecto:**
> - **Claude no genera imágenes.**
> - **No se piden lotes grandes hasta aprobar la revisión visual en Studio del prototipo de Primordial Isle (GDD §18.0.4 y §19.0).**
> - Presupuesto actual: **0 €**. ChatGPT hace todas las referencias. Claude construye los modelos vóxel por código y los previsualiza en Blender.
> - Basado en el GDD v1.4 (`GDD-throw-into-dimensions.md`).
>
> **Cambios de la v1.3:** nuevas referencias para las tres instalaciones del lobby: **Training Zone, Capsule Lab y Creature Sanctuary** (§4.4, unas 33 imágenes en 3 lotes; solo el lote I-1, de 15, se pide ahora).
>
> **Cambios de la v1.2 (decididos por el propietario):**
> - **Estilo vóxel definitivo** (§2.4). Las imágenes *low-poly* y de vinilo ya entregadas solo sirven como referencia de concepto, color, distribución y composición.
> - El paquete PC3D (§4.2) queda **cancelado**: el vóxel se convierte de forma directa. En su lugar, ChatGPT **revisa las capturas de Studio** (§4.2 nueva).
> - Imágenes entregadas organizadas en `referencias-visuales/`, con su `INDEX.md`.
>
> **Histórico de la v1.1:**
> - Ronda A hecha: el propietario eligió el **híbrido de *low-poly* estilizado y vinilo** («Faceted Vinyl»).
> - Quitadas las reglas del estilo vóxel; nuevo texto de estilo en las plantillas (§2.4 y §3).
> - **Nuevo paquete PC3D de 14 imágenes** (§4.2): es lo **único** que se pide ahora.
> - El resto de la ronda B pasa a la §4.3, después de la PC3D.

**Leyenda:** ✅ verificado · 🟡 de terceros o por confirmar · 🔶 estimación o propuesta mía.

---

## Resumen

| Prioridad | Cuándo | Contenido | Imágenes 🔶 |
|---|---|---|---|
| **P0: Puerta estética** | **Ya** | Ronda A ✅ hecha. **Paquete PC3D (14, ahora)**. Resto de la ronda B (~12) después de la PC3D | **~32** |
| **Instalaciones (v1.3)** | Lote I-1 tras la revisión del prototipo; I-2 y I-3 con sus fases | Lobby, Training Zone (7 equipos), Capsule Lab (6 cápsulas), Creature Sanctuary | **~33** |
| **P1: Prototipo interno** | Fases 0-2 (3 dimensiones) | 33 criaturas, 3 mundos, cápsula, vestíbulo, base, la UI completa, iconos, mutaciones, tamaños y cinemáticas | **~305** |
| **P2: Lanzamiento público** | Fases 3-4 (6 dimensiones) | 32 criaturas, 3 mundos, tienda, cosméticos y marketing en inglés | **~285** |
| **P3: Después del lanzamiento** | Fase 5 | Neon Grid, Toxic Fallout Fields, Glacier Realm, temporadas y eventos | Por lotes |
| **Total hasta el lanzamiento** | | | **~650** (~620 de la v1.1 + ~33 de las instalaciones; ya no hay PC3D) |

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
- [ ] Las piezas y articulaciones encajan en uno de los 5 esqueletos plantilla (huesos, GDD §6.8).
- [ ] Respeta la regla híbrida: cuerpo de vinilo liso y partes duras facetadas, en la proporción de su rareza (§2.4).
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
| Hoja ortográfica (B-orto) | 1536×1536 o la máxima disponible; 2×2 vistas | `#808080` liso | **Luz plana, sin sombras ni perspectiva** | Las 4 vistas a la **misma escala**, con los pies sobre la **misma línea** y la criatura centrada; **contorno negro nítido** (lo uso para medir la silueta) |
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
- **S (pequeña)**, **M (mediana)**, **L (grande)** y **XL (colosal)**. El tamaño de cada criatura viene en su ficha (§8).
- En las hojas ortográficas se indica con su escala respecto a la cápsula: S ≈ media cápsula, M ≈ una cápsula, L ≈ dos, XL ≈ tres o más.

### 2.4 Estilo aprobado (v1.2): VÓXEL
- **Criaturas cúbicas**, como en los vídeos de referencia y en la hoja vóxel aprobada (`referencias-visuales/01-estilo-voxel-definitivo/`).
- **Ojos grandes** de 2×2 vóxeles con un punto de brillo.
- **Proporciones:** cabezas grandes en las comunes; siluetas grandes y complejas en Legendarios y Míticos.
- **Color:** paleta limitada, de 12 colores como máximo (16 en Legendarios y Míticos). El sombreado ligero por vóxel lo añade Claude en el motor.
- **Partes luminosas** (lava, cristales, núcleos): color plano saturado; en el juego son Neon con Bloom.
- **Entornos:** bloques escalonados de colores vivos, recorrido horizontal por zonas y portales dimensionales.
- **Originalidad:** diseños propios; nada que recuerde a personajes de otros juegos.

**Texto de estilo para los prompts** (sustituye a `[STYLE]` en todas las plantillas):
```
cute chunky voxel style (cubic blocks, like a colorful toy made of cubes), big 2x2 block eyes with a
white highlight, limited flat palette, clean readable blocky silhouette, bright saturated colors,
original design not resembling any existing game character.
```

### 2.4-bis (histórico v1.1) «Faceted Vinyl»: solo como referencia de concepto y color
- **Superficies orgánicas** (cuerpo, cara, barriga, patas): **vinilo liso y brillante**, formas redondeadas tipo juguete coleccionable.
- **Partes duras** (cuernos, garras, dientes, gemas, armaduras, huesos de las alas, rocas): **facetadas**, con caras planas y aristas limpias.
- **Proporción por rareza** (vinilo/facetado): Común ~80/20 (mono y sencillo) · Raro y Épico ~50/50 · Legendario y Mítico ~30/70 (imponente y detallado) · Anomalías: rompen la regla a propósito.
- **Cara siempre de vinilo**; ojos grandes con un brillo pintado (en 3D serán una pieza aparte).
- **Paleta limitada:** ≤ 12 colores por criatura (≤ 16 en Legendarios y Míticos), sin degradados complejos ni texturas finas. El brillo de materiales lo pongo yo en el motor.
- **Partes luminosas** (núcleos, runas, magma): color plano saturado; en el juego serán Neon con Bloom.
- **Entornos:** *low-poly* facetado con profundidad, vegetación e iluminación; **nada de cubos, vóxeles ni terrazas escalonadas.**
- **Prohibido:** «Minecraft-like», bloques, píxeles, cuadrículas o superficies hechas de cubos.

Texto de estilo antiguo (ya no se usa):
```
stylized low-poly vinyl toy style: smooth glossy vinyl body with rounded collectible-toy shapes,
crisp faceted low-poly hard parts (horns, claws, teeth, gems, armor, rocks), limited flat palette,
clean readable silhouette. NOT voxel, no cubes, no blocks, no pixel grid, no stepped terraces,
not Minecraft-like.
```

---

## 3. Plantillas de prompt (en inglés)

Sustituir los campos `[ENTRE CORCHETES]`. Añadir siempre: *«Attached: style bible + approved references. Match them exactly.»*

**A. Concepto de criatura**
```
Concept art of [NAME], an original creature for a Roblox collecting game, [STYLE from §2.4],
[RARITY: cute and simple (Common) / imposing and detailed (Legendary/Mythic)], 3/4 view, full body, centered. [VISUAL BRIEF FROM §7].
Personality: [PERSONALITY], shown in pose and expression. Palette: [PALETTE HINT]. Readable silhouette,
kid-friendly, appealing. Plain #808080 background, soft studio light. No text, no watermark,
not resembling any existing franchise or character.
```

**B-orto. Hoja ortográfica**
```
Orthographic model sheet of [NAME] (same design as the attached approved concept), 2x2 layout:
FRONT, LEFT SIDE, BACK, TOP. Same scale in all views, aligned, no perspective, flat even lighting,
no shadows, plain #808080 background. Feet on the same ground line in every view, crisp dark outline,
flat colors, max [12] colors. [STYLE from §2.4]. No text labels.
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

## 4. PUERTA P0: aprobación de la estética

### 4.1 Ronda A: exploración de estilos ✅ HECHA
- ChatGPT entregó los 3 estilos (vóxel, *low-poly* y vinilo) con Chomplet, Aurelion, la cápsula y un rincón de Primordial Isle.
- **Decisión del propietario:** híbrido de los estilos 2 y 3 (§2.4). El vóxel queda descartado.
- **Correcciones para las próximas imágenes** (de mi análisis, GDD §18.1):
  - Los entornos aún tienen cubos y terrazas escalonadas: deben ser *low-poly* facetado orgánico.
  - La cápsula se lee algo como un misil: se pide una variante con morro más redondo y un anillo luminoso (el propietario elige).
  - Aurelion ya es casi igual en los estilos 2 y 3: sirve de base directa para el híbrido.

### 4.2 (v1.2) Revisión visual del prototipo ⬅️ **LO QUE TOCA AHORA**

El prototipo 0.1.0 de Primordial Isle ya es jugable. Pasos:

1. El propietario graba las capturas y vídeos de la lista del `throw-into-dimensions/README.md` (§4).
2. Se los pasa a ChatGPT junto con `referencias-visuales/01-estilo-voxel-definitivo/`.
3. ChatGPT responde, para cada captura, **qué cambiar**: color, proporción, efecto, legibilidad o composición.
   - Si hace falta, propone una **referencia corregida** de un elemento concreto, solo de ese elemento.

**Prompt sugerido para ChatGPT:**
```
You are the art director of "Throw into Dimensions!", a Roblox voxel collecting game. Attached: the approved
voxel style sheet and real Roblox Studio screenshots/videos of the prototype. For each screenshot, list the
top 3 visual fixes (color, proportions, readability, effects, composition) in priority order, and say which
ones matter most for a first impression on TikTok. Be specific (which creature/part, which color).
```

**Después de la revisión** se piden por lotes pequeños de 3 a 5 imágenes:
- la referencia vóxel de los elementos que falten: lobby, base personal, tienda e iconos de la UI;
- después, la hoja vóxel de las 10 criaturas de Buccaneer Seas.

### 4.2-bis (cancelado en la v1.2) Paquete PC3D: Prueba de Conversión 3D (14 imágenes)

**Para qué sirve:** comprobar que puedo convertir las imágenes de ChatGPT en modelos 3D fieles y ligeros **antes** de pedir cientos de imágenes. Con estas 14 construyo la cápsula, Chomplet (Común) y Aurelion (Mítico, el caso más difícil).

**Reglas para todas las imágenes del paquete:**
- Adjuntar siempre la imagen de la ronda A elegida y, a partir de la PC3D-01, también esa hoja.
- Fondo `#808080` liso, luz plana en las hojas técnicas y **sin texto** (salvo los códigos HEX de la paleta).
- Mismo diseño exacto en todas las vistas: si una vista cambia un detalle, se repite.

| ID | Imagen | Tipo | Qué necesito ver |
|---|---|---|---|
| **PC3D-01** | **Hoja de estilo híbrido**: Chomplet, Aurelion y la cápsula juntos, a escala relativa | [REF] | La regla vinilo/facetado aplicada a un Común, a un Mítico y a un objeto |
| **Cápsula** | | | |
| PC3D-02 | Concepto en 3/4: **2 variantes** en una imagen (la actual y otra con morro redondeado y anillo luminoso) | [REF] | El propietario elige una |
| PC3D-03 | **Ortográfica 2×2**: frente, lateral, espalda y arriba | [REF] | Proporciones exactas y simetría |
| PC3D-04 | **Despiece y materiales**: carcasa, núcleo de cristal, aletas, propulsor y anillo; partes luminosas marcadas; paleta HEX | [REF] | Qué es metal, qué es cristal y qué brilla |
| PC3D-05 | **Estados y apertura**: cargando, Perfecto y estela; más la apertura en 4 fotogramas | [STORY] | Cómo se abre (bisagras y piezas que se mueven) |
| **Chomplet (Común)** | | | |
| PC3D-06 | Concepto final en 3/4 en el estilo híbrido | [REF] | Mono y sencillo (~80 % vinilo) |
| PC3D-07 | **Ortográfica 2×2** | [REF] | Silueta limpia en las 4 vistas |
| PC3D-08 | **Despiece, materiales y paleta HEX**: cabeza, mandíbula, cuerpo, patas y cola, con los puntos de giro | [REF] | Articulaciones para ≤ 20 huesos |
| PC3D-09 | **Poses y expresiones**: reposo, carrera, mordisco y revelación; ojos abiertos/cerrados y boca abierta/cerrada | [REF] | Lo que debo animar |
| **Aurelion (Mítico)** | | | |
| PC3D-10 | Concepto final en 3/4 en el estilo híbrido | [REF] | Imponente y detallado (~70 % facetado) |
| PC3D-11 | **Ortográfica 2×2** con las alas **plegadas** | [REF] | Cuerpo sin que las alas lo tapen |
| PC3D-12 | **Hoja de alas**: desplegadas (frente y arriba) y plegadas (lateral) | [REF] | La pieza más difícil de reconstruir |
| PC3D-13 | **Despiece, materiales y paleta HEX**: cabeza, cuernos, cuello, cuerpo, patas, alas, cola, gemas y partes luminosas | [REF] | Articulaciones para ≤ 45 huesos y qué brilla |
| PC3D-14 | **Poses**: reposo, vuelo, rugido o movimiento firma y pose de revelación | [REF] | Lo que debo animar |

**Prompt para PC3D-01** (ejemplo):
```
Style-lock sheet for a Roblox collecting game, three subjects side by side at relative scale on a plain
#808080 background, flat even lighting: (1) Chomplet, a cute small common creature, (2) Aurelion,
an imposing majestic mythic dragon, (3) the dimensional capsule. Match the attached approved designs exactly.
[STYLE from §2.4]. Common creature mostly smooth vinyl with few faceted parts; mythic creature mostly
faceted armor, horns and gems over a vinyl body. No text.
```

**Qué pasa después:**
1. Yo construyo los 3 modelos en Blender y te mando una hoja comparativa (imagen de ChatGPT frente a mi render) con la medida de la silueta.
2. El propietario los importa en Roblox Studio y los prueba en PC y en su móvil.
3. **Si se aprueba la PC3D**, se fija el estilo definitivo (D7) y se piden la §4.3 y los lotes de producción.
4. **Si no**, ajustamos: más vistas, simplificar el estilo o reservar los Míticos para cuando haya presupuesto (GDD §18.7).

### 4.3 Resto de la ronda B (~12 imágenes, después de la PC3D)

Se puede pedir **en paralelo** a la PC3D solo lo que no es un modelo 3D (logotipo, HUD, tienda y rarezas), si ChatGPT tiene cupo.

| ID | Imagen | Tipo | Cantidad |
|---|---|---|---|
| P0-B01 | **Biblia de estilo** definitiva (amplía la PC3D-01): proporciones por rareza, contorno, materiales, familias de paletas de las 6 dimensiones, y qué hacer y qué no | [REF] | 1 |
| P0-B02 | **Logotipo** «Throw into Dimensions!» (en inglés), con la cápsula atravesando un portal; fondo transparente | [FINAL] candidato | 3 opciones |
| P0-B04 | *Key art* de **Primordial Isle** corregido (sin cubos ni terrazas) | [REF] | 1 |
| P0-B05 | *Key art* de **Dragonhold** (prueba el rango del estilo: noche y fuego) | [REF] | 1 |
| P0-B06 | *Key art* del **vestíbulo** | [REF] | 1 |
| P0-B08 | **Prueba de mutaciones**: Aurelion en Áurea, Eco, Invertida, Prisma y Fractura | [REF] | 1 |
| P0-B10 | **HUD** en móvil horizontal y en PC | [REF] | 2 |
| P0-B11 | **Tienda** | [REF] | 1 |
| P0-B12 | **Sistema visual de rarezas** | [REF] | 1 |

Los conceptos A de Ptero-Pip, Volcanorex y The Watcher (antes P0-B07) y el fotograma de revelación Legendaria (antes P0-B09) pasan al lote 1 de P1.

**Criterios de aprobación** (los comprueba el propietario, con mi informe técnico):
1. ¿Se lee bien en un móvil pequeño?
2. ¿Se distinguen las rarezas sin depender solo del color?
3. ¿La UI, las criaturas y los mundos parecen del mismo juego?
4. ¿Es claramente distinto de la competencia?
5. ¿El modelo 3D en Roblox se parece a la imagen (PC3D aprobada)?

---

### 4.4 (v1.3) Instalaciones del lobby: Training Zone, Capsule Lab y Creature Sanctuary

**Para qué:** las tres instalaciones nuevas del GDD v1.4 (§8). ChatGPT diseña el aspecto; Claude las construye en vóxel por código y las anima.

**Reglas para estas imágenes:**
- **Estilo vóxel de la §2.4.** Adjuntar siempre `referencias-visuales/01-estilo-voxel-definitivo/` y, para el lobby, `06-lobby-bases-tienda/` (solo como guía de distribución).
- **Diseños originales:** no copiar los gimnasios, cápsulas ni parcelas de los juegos de referencia; solo la idea general de «entrenar para lanzar más lejos».
- **Fondo y texto:**
  - Las hojas técnicas van sobre fondo `#808080`, sin texto salvo los HEX.
  - Las maquetas de UI llevan solo texto provisional en inglés.
- **Cada equipo y cada cápsula siguen la paleta de su dimensión** (§8 de las fichas).
- **Lotes pequeños:** el lote I-1 se pide ahora; el I-2 y el I-3, cuando llegue su fase.

**Lote I-1 (Fase 1; se pide tras la revisión de las capturas, §4.2) — 15 imágenes**

| ID | Imagen | Tipo | Qué necesito ver |
|---|---|---|---|
| INS-01 | **Plano cenital del lobby**: Muelle de Lanzamiento con portal en el centro, Capsule Lab, Training Zone, tablero de clasificaciones y el anillo de 8 parcelas del santuario | [REF] | Distribución, caminos y escala (las tres instalaciones a menos de 15 s andando) |
| INS-02 | **Vista 3/4 del lobby** a la hora dorada | [REF] | Ambiente, colores y lectura de cada edificio desde lejos |
| INS-03 | **Training Zone**: gimnasio vóxel abierto, con 4 puestos por equipo, tablero de Fuerza y zona de pose | [REF] | Que se vea social y divertido, no un gimnasio realista |
| INS-04 | **Pull-up Bar** y **Bone Kettlebell**: 3/4, frente y lateral, con 0, 5 y 10 discos; paleta HEX | [REF] | Piezas, cómo se ven los discos y punto de agarre del avatar |
| INS-05 | **Poses de entrenamiento** (storyboard de 8 viñetas): dominada (4 fotogramas), balanceo con la pesa (2), pose de fuerza y pose de «Cansado» | [STORY] | Lo que debo animar en R15 |
| INS-06 | **HUD de entrenamiento** (móvil horizontal): botón TRAIN con anillo de ritmo, barra de Bombeo, contador de Fuerza, «Max range», combo y textos «+N» | [REF] | Jerarquía y tamaño de los números |
| INS-07 | **Capsule Lab**: exterior e interior (taller de Dr. Vex, pedestal giratorio de las cápsulas, brazo robótico) | [REF] | El edificio y dónde está la vista previa |
| INS-08 | **Mk I «Amber Pod»**: concepto 3/4 y ortográfica 2×2 | [REF] | Cápsula inicial vóxel (ámbar, hueso y verde) |
| INS-09 | **Mk II «Tide Runner»**: concepto 3/4 y ortográfica 2×2 | [REF] | Latón, turquesa y madera; se distingue del Mk I a simple vista |
| INS-10 | **UI del Capsule Lab**: carrusel, comparativa de topes, 3 tarjetas de mejora (Core Power, Range, Stability) y botón Try | [REF] | Que se entienda que el nivel no se pierde al cambiar |
| INS-11 | **Equipar cápsula** (storyboard de 4 viñetas): rayo tractor, abrazaderas, anillos encendidos y pose del avatar | [STORY] | Animación de 2,5 s |
| INS-12 | **Parcela del santuario** inicial (24×24): valla, puerta, 6 criaturas, 1 hábitat de D1 y el Silo de Éter; cenital y 3/4 | [REF] | Escala de criaturas y espacio libre |
| INS-13 | **Ampliaciones** (4 miniaturas: 24, 32, 40 y 48) y **hoja de 10 decoraciones** de Primordial Isle | [REF] | Cómo crece la parcela |
| INS-14 | **UI del santuario** y ventana de **Ganancias sin conexión** (orbes traídos por las criaturas) | [REF] | Recompensa al volver |
| INS-15 | **Pedestal XXL** para Colossal/Titanic, con el holograma de tamaño real junto al avatar | [REF] | Cómo enseñar un tamaño enorme en poco espacio |

**Lote I-2 (Fase 2) — unas 8 imágenes**
- **Anchor Hoist** y **Dragon Egg Squat:** hoja y poses de cada uno.
- **Mk III «Drake Shell»:** concepto y ortográfica.
- **Hábitats** de Buccaneer Seas y Dragonhold.
- **10 decoraciones** más.

**Lote I-3 (Fase 3) — unas 10 imágenes**
- **Obelisk Pull**, **Titan Column Press** y **Meteor Gravity Ring**.
- **Mk IV «Scarab Vessel»**, **Mk V «Aether Chariot»** y **Mk VI «Nova Seed».**
- **Hábitats** de D4-D6.

**Prompt de ejemplo (INS-04):**
```
Equipment sheet for a Roblox voxel game "training zone": (1) a chunky voxel pull-up bar on two stone-and-bone
posts, (2) a voxel kettlebell carved from a dinosaur bone with amber details. For each: 3/4 view, front and side,
shown with 0, 5 and 10 round voxel weight plates. Prehistoric palette (amber, bone, fern green, volcanic grey).
[STYLE from §2.4]. Plain #808080 background, flat even lighting, hex palette swatches at the bottom, no other text.
Original design, not resembling any existing game.
```

**Prompt de ejemplo (INS-01):**
```
Top-down map of the lobby of a Roblox voxel game: a central launch dock with 8 launch pads around a glowing
dimensional portal; north a "capsule lab" workshop building; west an open-air voxel gym; east a leaderboard
monument; around everything a ring of 8 fenced creature sanctuary plots, each with a gate facing the dock.
Short paths between buildings, bright colorful palette, [STYLE from §2.4]. No text, no logos.
```

---

## 5. P1: prototipo interno (3 dimensiones)

Se entregan **en 3 lotes**, cada uno antes de la fase que lo necesita.

### Lote 1 (para la Fase 1: después de aprobar la PC3D) (~25)

La cápsula y Chomplet ya se hacen en la PC3D, así que salen de este lote.

| ID | Imagen | Tipo | Cantidad |
|---|---|---|---|
| P1-L1-00 | Conceptos A de **Ptero-Pip, Volcanorex y The Watcher**; fotograma de **revelación Legendaria** en 16:9 y 9:16 (vienen de la antigua ronda B) | [REF]/[STORY] | 5 |
| P1-L1-05 | **Avatar lanzando:** preparación, tensión, suelta y seguimiento (6 fotogramas) | [STORY] | 1 |
| P1-L1-06 | Avatar: 2 poses de celebración | [REF] | 1 |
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
| P1-L2-11 | Storyboard: **intro del tutorial** con Dr. Vex | [STORY] | 1 |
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

**Regla híbrida:** a cada ficha se le aplica la proporción vinilo/facetado de su rareza (§2.4). Los Comunes deben ser monos y sencillos; los Legendarios, Míticos y Anomalías, imponentes y detallados.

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
| **P0, ronda A** | ✅ Hecha | 6 | Híbrido elegido |
| ~~Paquete PC3D~~ | Cancelado (v1.2) | 0 | El vóxel se convierte de forma directa |
| **Revisión del prototipo** | **Ya (diciembre)** | 0 nuevas (revisión de capturas) | §4.2 |
| **Instalaciones, lote I-1** | Fase 1 (tras la revisión) | 15 | §4.4 |
| Instalaciones, lotes I-2 e I-3 | Fases 2 y 3 | ~18 | §4.4 |
| P0, resto de la ronda B | Tras la PC3D (lo que no es modelo, en paralelo) | ~12 | Aprobación estética definitiva |
| P1, lote 1 | Inicio de la Fase 1 | ~25 | Después de aprobar la PC3D |
| P1, lote 2 | Inicio de la Fase 1 | ~120 | Los conceptos A primero y la producción B después |
| P1, lote 3 | Inicio de la Fase 2 | ~160 | Se puede entregar en 2-3 tandas |
| P2, lote 4 | Inicio de la Fase 3 | ~210 | Las 30 criaturas nuevas |
| P2, lote 5 | Inicio de la Fase 4 | ~75 | Tienda y marketing |

**Notas:**
- No conozco el límite diario de imágenes de la cuenta de ChatGPT del propietario. Si es bajo, la prioridad es siempre **P0 > producción de criaturas > entornos > UI > marketing**.
- **No hace falta tener todo un lote para empezar su fase:** basta con las imágenes de los primeros elementos. Por ejemplo, para la Fase 1 bastan la cápsula y Chomplet (de la PC3D), Volcanorex y el entorno de D1.
- **No pedir cientos de imágenes antes de aprobar la PC3D.**

## 10. Siguiente acción concreta (v1.3)
1. El propietario abre `throw-into-dimensions/build/ThrowIntoDimensions.rbxlx` en Roblox Studio y graba la lista de capturas y vídeos del README.
2. ChatGPT las revisa con el prompt de la §4.2.
3. ChatGPT genera el **lote I-1 de instalaciones** (§4.4, 15 imágenes). Orden recomendado: INS-01 y 02 (lobby), INS-03 a 06 (Training Zone), INS-07 a 11 (Capsule Lab) e INS-12 a 15 (santuario).
4. Claude construye el lobby y las tres instalaciones en vóxel y aplica las correcciones de la revisión.

*Plan anterior (v1.1, ya no aplica):*
1. Pegar en ChatGPT la **§2.4** (estilo) y la **§4.2** y generar **PC3D-01 a PC3D-14**, adjuntando la imagen de la ronda A.
   - Orden recomendado: PC3D-01, después la cápsula (02-05), Chomplet (06-09) y Aurelion (10-14).
2. El propietario elige la variante de la cápsula (PC3D-02) y sube las imágenes al repositorio en `arte/P0/PC3D/`.
3. Yo construyo y comparo los 3 modelos; el propietario los prueba en Roblox Studio y en el móvil.
4. Con la PC3D aprobada: estética definitiva, §4.3 y lote 1 de P1.
