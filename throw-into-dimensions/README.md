# THROW INTO DIMENSIONS! (prototipo jugable 0.1.0)

Primera porción jugable: **Primordial Isle** completa, con:

- su mapa;
- las **10 criaturas vóxel**;
- el ciclo de **lanzamiento → portal → vuelo → aterrizaje → revelación → exposición en tu base**.

Todo es original, está hecho con herramientas gratuitas y no usa recursos de pago.

> **Aviso honesto:** este código se ha escrito y comprobado fuera de Roblox: compila, pasa el linter, las referencias entre módulos son correctas y las pruebas de lógica pasan. Pero **todavía no se ha ejecutado dentro de Roblox Studio**. La primera sesión en Studio sirve para encontrar los fallos que solo aparecen allí. Si sale un error rojo en la ventana *Output*, cópialo tal cual y lo corrijo.

## 1. Abrirlo en Roblox Studio (2 minutos)

**Opción A, la más sencilla:**

1. Descarga `build/ThrowIntoDimensions.rbxlx` del repositorio.
2. Haz doble clic en el archivo, o en Roblox Studio ve a *File → Open from File…* y elígelo.
3. Pulsa **Play (F5)**. La primera carga construye la isla en tu ordenador, unas 16 000 piezas. Tarda unos segundos y se ve la barra de carga.

**Opción B, para desarrollo con sincronización en vivo:**

1. Instala el plugin gratuito de Rojo en Studio.
2. En una terminal, dentro de esta carpeta, ejecuta `rojo serve`.
3. En Studio, pulsa *Connect* en el plugin de Rojo.

Para regenerar el `.rbxlx`: `rojo build default.project.json -o build/ThrowIntoDimensions.rbxlx`.

**Guardado de datos (opcional):** las partidas solo se guardan si el juego está publicado y tiene activado *Game Settings → Security → Enable Studio Access to API Services*. Sin eso se juega igual, pero el progreso se reinicia al salir. Lo que modifiques con el panel DEV no se guarda nunca.

## 2. Cómo se juega

- Ve a tu plataforma de lanzamiento. Cada jugador tiene una de las 6 de la plaza y sus 6 pedestales detrás.
- **Mantén pulsado** el botón LAUNCH (o ESPACIO o el clic izquierdo cerca de tu plataforma) y suelta cuando la aguja esté en la **franja dorada**: es un **PERFECT**.
  - El PERFECT da +8 % de distancia, mejor probabilidad de tamaño y suma a la racha de suerte.
- La cápsula cruza el portal y vuela por las 5 zonas:
  - Amber Beach;
  - Fern Jungle;
  - Steam River;
  - Volcano Slopes;
  - Origin Crater.

  Cuanto más lejos aterriza, más suerte: ×1, ×1,5, ×2,5, ×4 y ×6. Si supera los 1000 m, choca contra la barrera dimensional y gana **Sobrecarga**, hasta ×5.
- Al aterrizar se abre la cápsula y se revela la criatura, con rareza, tamaño, mutación y "1 entre N". Después se coloca sola en tu base si está entre tus 6 mejores, y genera Ether por segundo.
- Con Ether compras mejoras:
  - **Motor:** más distancia.
  - **Afinador:** más suerte.
  - **Estabilizador:** franja dorada más ancha.
- Hay también un **Bestiario** (siluetas de lo que falta), una tabla de **Probabilidades** y **Ajustes** (idioma Auto / English / Español).
- El primer lanzamiento es un tutorial: siempre sale PERFECT y Ptero-Pip.

## 3. Panel DEV (solo en Studio) para grabar vídeos

Abajo a la izquierda aparece el botón **🧪 DEV**. Permite:

- **+1M Ether** y **Max upgrades**: el Motor 12 llega al cráter y a la barrera.
- **Next launch:** fuerza la rareza, la especie, el tamaño (hasta Titanic) y la mutación (Aureate, Echo, Inverted, Prism, Rift) del siguiente lanzamiento.
- **Reset data:** vuelve a empezar desde el tutorial.

En los servidores publicados el panel no existe: el servidor rechaza esas órdenes fuera de Studio.

## 4. Capturas y vídeos para que ChatGPT revise la calidad visual

Graba con la herramienta de grabación de Studio o con OBS (gratuito), a 1920×1080 si puedes.

**Capturas:**

1. Pantalla de carga.
2. Plaza de lanzamiento con el portal de fondo (cámara por defecto).
3. Barra de potencia cargando, con la aguja dentro de la franja dorada.
4. Cápsula cruzando el portal.
5. Vuelo sobre Fern Jungle y sobre Steam River (con cascadas).
6. Volcano Slopes y Origin Crater.
7. Choque contra la barrera, con la vista previa de Buccaneer Seas detrás.
8. Tarjeta de revelación de una criatura **Común** y de una **Mítica** (Brontowhisper).
9. Una criatura **Colossal** o **Titanic** junto a una Normal de la misma especie.
10. Las 5 mutaciones, una captura cada una.
11. Tu base con los 6 pedestales llenos.
12. Bestiario, Mejoras, Probabilidades y Ajustes, en inglés y en español.

**Vídeos (de 15 a 40 s cada uno):**

- A. Tutorial completo desde *Play*.
- B. Lanzamiento normal con Common o Uncommon.
- C. Lanzamiento con Legendary forzado (Volcanorex: rugido y haz de luz).
- D. Mythic + Titanic + Rift forzado, el momento más espectacular.
- E. Lanzamiento con sobrecarga contra la barrera, tras pulsar *Max upgrades*.
- F. Paseo por la plaza mirando las bases de los pedestales.

Además de las capturas, hay que anotar:

- el FPS (*View → Stats* o Shift+F5);
- cualquier error de la ventana *Output*.

## 5. Estructura

```
default.project.json        proyecto Rojo
build/                      .rbxlx generado (abrir en Studio)
src/shared/                 Config, Formulas, Odds, Localization (en/es), Voxel, Net
src/shared/Generated/       modelos vóxel y mapa generados (no editar a mano)
src/server/                 DataService (guardado), GameService (lanzamiento autoritativo)
src/client/                 World, Hud, Flight, Reveal, Creatures, Display, Panels, CameraRig, UI, Sfx
tools/voxel/                fuente de los modelos vóxel en Python + vistas previas en Blender
tools/economy/              simulador y calibración de la economía (GDD v1.4, §4 y §10): python3 sim.py
tests/                      pruebas con Lune
previews/                   vistas previas en Blender (NO son capturas de Roblox)
```

- **Modelos:** las criaturas, los props y el mapa se definen en `tools/voxel/*.py`. Para regenerarlos: `python3 tools/voxel/build.py`.
- **Vistas previas:** se renderizan las mismas piezas en Blender con `preview_creatures.py`, `preview_map.py` y `preview_flythrough.py`. **Son vistas previas de Blender, no capturas de Roblox.**

## 6. Comprobaciones automáticas

```
lune run tests/compile.luau     # compila todos los .luau
lune run tests/run.luau         # 355 pruebas: probabilidades, fórmulas, Monte Carlo, idiomas
selene src                      # linter (configuración en selene.toml + tid.yml)
python3 tests/crossref.py       # cada Modulo.funcion usada existe en su módulo
```

## 7. Limitaciones conocidas de esta versión

- **Sonidos:** son provisionales, sonidos internos de Roblox. Los definitivos saldrán de la Creator Store gratuita.
- **Aún no existen:**
  - el lobby separado;
  - la tienda;
  - la decoración de la base;
  - las Anomalías;
  - la segunda dimensión. Buccaneer Seas solo se ve de fondo, tras la barrera.
- **Equilibrio:** los valores del GDD están sin ajustar con jugadores. Por ejemplo, con un PERFECT se llega al cráter en el nivel 8 de Motor.
- **Rendimiento:** el mapa tiene unas 16 400 piezas, construidas en el cliente. Hay que medir el FPS en un móvil de gama media antes de añadir más detalle.
