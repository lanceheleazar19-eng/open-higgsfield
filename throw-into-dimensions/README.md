# THROW INTO DIMENSIONS! (prototipo jugable 0.2.0)

Segunda versión jugable de **Primordial Isle**. Incluye:

- **Lobby completo:**
  - portal;
  - 8 plataformas de lanzamiento;
  - 8 parcelas personales (Creature Sanctuary);
  - Training Zone con dominadas y pesas rusas;
  - Capsule Lab;
  - 3 clasificaciones.
- **Recorrido de 1000 m sobre terreno real:**
  - playa;
  - selva;
  - río con cascadas;
  - macizo volcánico;
  - cráter.
- **Progresión v1.4:** Fuerza → alcance, mejoras de cápsula, criaturas que generan Éter en tu parcela, ganancias offline y llave de D2.

Todo es original, está hecho con herramientas gratuitas y no usa recursos de pago.

> **Aviso honesto:** este código se ha escrito y comprobado **fuera de Roblox**:
> - todo compila;
> - pasa el linter;
> - las referencias entre módulos son correctas;
> - pasan 647 pruebas de lógica;
> - el archivo `.rbxl` se ha abierto y revisado con Lune.
>
> Pero **todavía no se ha ejecutado dentro de Roblox Studio**. La primera sesión en Studio sirve para encontrar los fallos que solo aparecen allí. Si sale un error rojo en la ventana *Output*, cópialo tal cual (con el nombre del script y la línea) y lo corrijo.

## 1. Abrirlo en Roblox Studio

1. Descarga **`build/ThrowIntoDimensions.rbxl`** del repositorio.
2. Haz doble clic en el archivo, o en Studio ve a *File → Open from File…* y elígelo.
3. El mundo ya está construido dentro del archivo, así que lo ves **sin pulsar Play**: unas 44 700 piezas.
4. Pulsa **Play (F5)**. El agua del mar, del río y de los estanques se rellena con *Terrain* al empezar la partida, **por eso no se ve en modo edición**.

**Guardado:** solo se guarda si el juego está publicado y tiene activado *Game Settings → Security → Enable Studio Access to API Services*. Sin eso se juega igual, pero el progreso se reinicia al salir. Lo que cambies con el panel DEV no se guarda nunca.

**Varios jugadores:** en *Test → Clients and Servers* elige 2 o 3 jugadores. Así ves:

- las parcelas y las plataformas de los demás;
- sus poses al entrenar y al lanzar;
- las clasificaciones.

## 2. Lista de pruebas

Marca cada punto. Si algo no coincide, anota qué ves y copia el error de *Output*.

### A. Lobby

- [ ] Apareces en la plaza, frente al portal giratorio, con 2 anillos flotantes encima.
- [ ] Las 8 plataformas forman un arco alrededor del portal. En la tuya está tu cápsula **Amber Pod**.
- [ ] Tu parcela (a izquierda o derecha del lobby) tiene un cartel con tu nombre: *«Tu nombre's Sanctuary»*. Las demás dicen *«Free plot»*.
- [ ] Los botones de arriba a la derecha te llevan a cada sitio: 🏡 *My Plot*, 🎯 *My Pad*, 🏋️ *Gym* y 🧪 *Lab*.
- [ ] Hay pterosaurios volando en círculos.
- [ ] El Capsule Lab muestra 6 cápsulas girando en sus vitrinas.
- [ ] Las 3 clasificaciones (*STRONGEST*, *FURTHEST THROW*, *TOP ETHER / S*) se rellenan con los jugadores.

### B. Lanzamiento

- [ ] En tu plataforma, mantén **Espacio**, clic o el botón **LAUNCH**:
  - la cámara se coloca detrás de ti;
  - tu avatar toma impulso;
  - la cápsula tiembla, brilla y suelta chispas;
  - la barra de potencia **vertical** sube y baja.
- [ ] Al soltar dentro de la franja dorada sale **PERFECT!**.
- [ ] **Despegue:** la cápsula arranca lenta y acelera, y cruza el portal con un destello morado.
- [ ] **Vuelo:**
  - el FOV se abre y aparecen líneas de velocidad;
  - se oye una onda sónica;
  - arriba se ven los metros, la velocidad y la barra de zonas.
- [ ] La cápsula **sigue el terreno**: sube sobre las colinas y el volcán, y baja sobre el río.
- [ ] **Aterrizaje:** los últimos metros van a cámara lenta, con polvo y un anillo al tocar suelo (o salpicadura en el agua).
- [ ] La revelación muestra el aura de las Épicas, Legendarias y Míticas.
- [ ] Al final, un haz de luz y un aviso: *«X now lives on your plot!»*.
- [ ] Recibes el aviso *«+Éter del vuelo · +💪 por tu lanzamiento»*.

### C. Entrenamiento

- [ ] Acércate a una barra de dominadas y pulsa **E** (*Train*).
- [ ] Tu avatar se cuelga de la barra y la cámara se pone de lado.
- [ ] Pulsa Espacio, clic o toca la pantalla cuando el anillo blanco toque el dorado. Cada repetición muestra:
  - *PERFECT!*, *GOOD* o *MISS*;
  - el texto «+X 💪»;
  - tu avatar subiendo.
- [ ] Cada 10 PERFECT seguidos sale *BEAST MODE!*: confeti y pose de fuerza, que **ven también los demás jugadores**.
- [ ] El medidor **⚡ PUMP** baja con cada repetición. Sin Pump, aparece *«No Pump: reps give ×0.25»*.
- [ ] **Q** o el botón *Leave* te sacan de la estación.
- [ ] La pesa rusa dice *«Buy the Bone Kettlebell (1.5K 💎)…»* y abre la tienda del gimnasio.
- [ ] Al comprarla, tu avatar la balancea.
- [ ] Las 5 estaciones del fondo dicen que necesitan la llave de otra dimensión.

### D. Criaturas y parcela

- [ ] Botón 🏡: tus criaturas pasean por la parcela, se paran, saltan (las Comunes y Poco comunes) y rugen (de Épica en adelante).
- [ ] Sobre tus criaturas aparece de vez en cuando «+X 💎», y el contador 💎 sube cada segundo.
- [ ] Las criaturas Colossal o Titanic se ven más pequeñas en la parcela, con la etiqueta «📏 Real size: X m».
- [ ] Menú 🦖 **Sanctuary**:
  - lista de criaturas, con *Place* y *Store*;
  - *Best on plot*;
  - *Auto-place ON/OFF*;
  - comprar huecos, entre 6 y 30.
- [ ] Panel DEV → *Offline 1 h*: aparece *«Welcome back!»* con el Éter ganado y el botón *COLLECT*.

### E. Progresión

- [ ] 🚀 **Lab:**
  - Potencia, Alcance y Estabilidad, con ×1, ×10 y MAX;
  - el nivel máximo depende de tu mejor cápsula (*«Needs a better capsule»*);
  - cambiar de cápsula cambia el modelo de tu plataforma.
- [ ] 🏋️ **Gym:**
  - comprar equipo y discos (10 por equipo, ×1,2 cada uno);
  - la cifra «+X 💪 per rep» sube.
- [ ] Con más Fuerza sube el alcance máximo (*«Max reach»* bajo la Fuerza) y lanzas más lejos.
- [ ] 🌀 **Portal:** la llave de *Buccaneer Seas* cuesta 100K. Sin haber llegado a la Barrera dice *«Reach the Barrier (1,000 m) first!»*.
- [ ] Tras llegar a la Barrera y comprar la llave:
  - se desbloquean el *Anchor Hoist* y la cápsula *Tide Runner*;
  - la dimensión aún no se puede jugar.
- [ ] ⚙️ **Ajustes:** inglés, español o automático. **Todos** los textos cambian, incluidos los carteles del mundo y los títulos de las clasificaciones.

## 3. Controles

| Acción | PC | Móvil / mando |
|---|---|---|
| Cargar y lanzar | Mantener **Espacio** o clic, cerca de tu plataforma | Botón **LAUNCH** (te lleva a tu plataforma) / R2 |
| Entrenar | **E** junto a la estación; **Espacio** o clic en cada repetición; **Q** para salir | Tocar el aviso, tocar 💪 / A, B |
| Tabla de probabilidades | Clic en la píldora 🍀 de arriba | Igual |

## 4. Panel DEV (solo en Studio)

Botón **🧪 DEV**, abajo a la izquierda. En los servidores publicados no existe: el servidor rechaza esas órdenes fuera de Studio.

| Botón | Qué hace |
|---|---|
| +1M Ether / +100M Ether | Éter para probar las tiendas |
| Full Pump | Pump a 20 |
| Offline 1 h | Simula volver tras 1 hora fuera (ventana de ganancias) |
| Reset data | Perfil nuevo |
| Reach Crater | Fuerza 100K: con un buen lanzamiento llegas a Origin Crater |
| Reach Barrier | Fuerza 175K y Alcance nivel 4: puedes chocar contra la Barrera y ver la Sobrecarga |
| Random | Quita lo forzado |
| Rareza / especie / tamaño / mutación | Fuerza el resultado del siguiente lanzamiento |

## 5. Cómo se genera el archivo

```
rojo build default.project.json -o build/scripts.rbxlx     # scripts
python3 tools/world/worldgen.py                             # mundo -> build/world.json + src/shared/Generated/CourseData.luau
lune run tools/world/build_place.luau .                     # une todo -> build/ThrowIntoDimensions.rbxl
python3 tools/voxel/build.py                                # (solo si cambian criaturas o cápsulas)
```

- **El mundo:** sale de `tools/world/worldgen.py` (terreno por ruido, volcán, río, cráter, lobby) y `tools/world/worldprops.py` (árboles, helechos, fósiles, ruinas, rocas, equipo del gimnasio).
- **Vista previa en Blender:** `tools/world/preview_world.py OUT tomas…`. Ver `previews/LEEME.md`.

## 6. Estructura

```
build/ThrowIntoDimensions.rbxl   abrir en Studio (mundo + scripts)
src/shared/                      Config, Formulas, Odds, Localization (en/es), Voxel, Net
src/shared/Generated/            modelos vóxel y perfil del recorrido (no editar a mano)
src/server/                      DataService, Sync, LaunchService, TrainingService, ShopService,
                                 SanctuaryService, LobbyService
src/client/                      WorldFx, Hud, Panels, Flight, Reveal, Training, Sanctuary, Poses,
                                 Creatures, CameraRig, UI, Sfx, State
tools/world/                     generador del mundo, constructor del .rbxl y vista previa
tools/voxel/                     criaturas y cápsulas vóxel
tools/economy/                   simulador de la economía (python3 sim.py)
tests/                           pruebas con Lune
previews/                        vistas previas en Blender (NO son capturas de Roblox)
```

## 7. Comprobaciones automáticas

```
lune run tests/compile.luau     # compila todos los .luau
lune run tests/run.luau         # 647 pruebas: probabilidades, fórmulas, economía, idiomas
selene src                      # linter
python3 tests/crossref.py       # cada Modulo.funcion usada existe
```

## 8. Decisiones aplicadas tal como se propusieron

Estas decisiones del GDD v1.4 seguían marcadas como *pendientes de tu visto bueno*. Se han implementado **tal como se propusieron** para que puedas probarlas. Si alguna no te convence, se cambia en `src/shared/Config.luau`.

- **D12:** la Fuerza sustituye al Motor (`alcance máx. = 2,5 × √Fuerza`).
- **D13:** Potencia, Alcance y Estabilidad pasan a la cápsula.
- **D14:** offline al 25 %, con tope de 2 h. El Silo de 8 h aún no existe.
- **D15:** ritmo del primer Mítico, unas 4 h de mediana.
- **L3:** nombres propios en inglés (*Training Zone*, *Pull-up Bar*, *Amber Pod*…), con los textos traducidos.

## 9. Limitaciones conocidas

- **Sin probar en Studio:** es lo más importante. Ver el aviso del principio.
- **Rendimiento:** unas 44 700 piezas en el mundo, más las criaturas de las parcelas. El cliente:
  - oculta las parcelas a más de 190 studs;
  - solo anima las criaturas cercanas.

  Hay que medir el FPS en un móvil de gama media (*View → Stats* o Shift+F5).
- **Aún no existen:**
  - clasificaciones globales (solo cuentan los jugadores del servidor);
  - visitas y «me gusta» a parcelas, y ampliaciones de parcela;
  - el Silo de Éter;
  - fichas de información al tocar una criatura;
  - ver volar las cápsulas de los demás jugadores;
  - la jugabilidad de D2 (Buccaneer Seas solo se ve tras la Barrera).
- **Sonidos:** provisionales, son sonidos internos de Roblox.
- **Equilibrio:** sin ajustar con jugadores reales.
- **Poses:** pensadas para avatares **R15**. En R6 se mueven brazos y piernas, pero sin codos ni rodillas.
