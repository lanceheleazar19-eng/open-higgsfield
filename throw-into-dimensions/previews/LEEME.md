# Vistas previas en Blender (NO son capturas de Roblox)

Estas imágenes muestran **exactamente las mismas piezas** que contiene `build/ThrowIntoDimensions.rbxl`. Salen del mismo `build/world.json` y de los mismos modelos vóxel, pero están renderizadas en Blender (Cycles), no en Roblox. Cada imagen lleva la marca *BLENDER PREVIEW - not a Roblox screenshot*.

En Roblox cambiarán:

- **La iluminación:** el juego usa Future, Atmosphere, Bloom, SunRays y nubes.
- **Lo que solo existe en el motor:**
  - agua de Terrain (mar, río y estanques);
  - vórtice del portal;
  - barrera de ForceField;
  - partículas, vapor y humo;
  - cascadas animadas;
  - Neon con Bloom.
- **Las criaturas de las parcelas, la interfaz y las animaciones.**

| Archivo | Qué muestra |
|---|---|
| `lobby-aereo.jpg` | El lobby desde el aire: portal, 8 plataformas, 8 parcelas, Training Zone, Capsule Lab y clasificaciones |
| `lobby-spawn.jpg` | Lo que ves al aparecer |
| `lobby-parcelas.jpg` | Parcelas personales con valla, puerta y borde cian |
| `salida-portal.jpg` | Salida del portal hacia Amber Beach |
| `jungla.jpg`, `rio.jpg`, `volcan.jpg`, `crater.jpg` | Zonas 2 a 5 sobre terreno real |
| `criaturas-y-capsulas.jpg` | Criaturas con más detalle y las 6 cápsulas (cada una con su encuadre, no están a escala) |

Para regenerarlas, con el Python de Blender (`bpy`):

```
tools/world/preview_world.py OUT lobby_air lobby_spawn lobby_plots launch jungle river volcano crater
```

Las **capturas reales de Roblox Studio** las graba el propietario siguiendo la lista de pruebas del `README.md` (§2).

## v0.3: lobby según las referencias de ChatGPT

| Archivo | Qué muestra |
|---|---|
| `v03-lobby-aereo.jpg` | Monumento de cristal morado en la plaza, título sobre el portal, puerta roja con mancuerna gigante (Training Zone), tubos de cristal azul y violeta (Capsule Lab), arcos de madera del santuario, clasificaciones con trofeo, cerezos y estandartes. Sin islas flotantes sobre el lobby. |
| `v03-lobby-portal.jpg` | El portal sobre su escalinata con los pilares del cartel del título (el texto es un SurfaceGui y solo se ve en Roblox). |
| `v03-lobby-training-zone.jpg` | Identidad roja y naranja: puerta con mancuerna, estandartes y estaciones. |
| `v03-lobby-capsule-lab.jpg` | Identidad tecnológica azul y violeta: toldo nuevo, tubos con líquido brillante y estandartes. |

## Rama post-v0.3: lenguaje arquitectónico común del lobby

Todas las instalaciones comparten ahora los mismos materiales:

- arenisca cálida colocada en hiladas;
- vigas de madera oscura y musgo en las partes altas;
- una runa luminosa del color de cada zona: naranja en Training, violeta y cian en el Lab, verde en el Sanctuary.

Los modelos están en `tools/world/lobbyarch.py`. Estas vistas se han renderizado con el módulo gratuito `bpy` de Blender (`pip install bpy`) y siguen siendo vistas previas, no capturas de Roblox.

| Archivo | Qué muestra |
|---|---|
| `v04-lobby-aereo.jpg` | El conjunto: caminos de piedra con bordillo, parcelas con bordillo de piedra, plataformas de piedra y latón |
| `v04-lobby-spawn.jpg` | La avenida al aparecer, con farolas nuevas de piedra y madera |
| `v04-lobby-training-zone.jpg` | Pilares de arenisca con runas y braseros, mancuerna de hueso y piedra, suelo de arena con borde de madera, muñecos de entrenamiento |
| `v04-lobby-capsule-lab.jpg` | Taller de entramado con tejado de teja violeta, toldo, ventanas cálidas, chimenea de cristal, estantes de cápsulas y pedestales redondos con borde dorado |
| `v04-lobby-portal.jpg` | Columnas del título en arenisca con runas violetas |
