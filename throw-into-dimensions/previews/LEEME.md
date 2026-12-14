# Vistas previas en Blender (NO son capturas de Roblox)

Estas imágenes y el vídeo muestran **exactamente las mismas piezas vóxel** que construye el juego. Salen de los mismos datos de `tools/voxel/`, pero renderizadas en Blender (Cycles), no en Roblox.

En Roblox cambiarán:

- **La iluminación:** el juego usa Future, Atmosphere, Bloom y SunRays.
- **Los efectos que solo existen en el motor:**
  - vórtice del portal;
  - barrera de ForceField;
  - partículas, vapor y humo;
  - cascadas animadas;
  - Neon con Bloom.
- **La interfaz y las animaciones.**

| Archivo | Qué muestra |
|---|---|
| `criaturas-10-y-capsula.jpg` | Las 10 criaturas de Primordial Isle y la cápsula. Cada una tiene su propio encuadre, así que no están a escala entre sí |
| `mapa-plaza.jpg` | Plaza de lanzamiento: 6 plataformas con cápsula y el portal |
| `mapa-track.jpg` | Salida del portal y comienzo del recorrido |
| `mapa-jungle.jpg`, `mapa-river.jpg`, `mapa-volcano.jpg`, `mapa-crater.jpg` | Zonas 2 a 5 |
| `mapa-top.jpg` | Vista cenital de los 1000 m y de la vista previa de Buccaneer Seas |
| `recorrido-blender.mp4` | Vuelo de la cápsula de la plataforma al final del recorrido (8 s) |

Para regenerarlas, con el Python de Blender (`bpy`):

```
preview_creatures.py OUT
preview_map.py OUT
preview_flythrough.py OUT 8 24
```

Las **capturas reales de Roblox Studio** las graba el propietario siguiendo la lista del `README.md` (§4).
