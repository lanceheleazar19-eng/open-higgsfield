# THROW INTO DIMENSIONS! (prototipo jugable 0.3.0)

La v0.3 es una **revisión profunda de la experiencia de juego** en **Primordial Isle**. Se conserva todo lo de la v0.2 y se añade lo siguiente:

- **Lanzamiento:**
  - carga de energía con zumbido y anillos;
  - golpe PERFECT con *hit-stop*;
  - ondas expansivas, estelas y viento;
  - multiplicador de suerte animado;
  - transición de portal y avisos de zona;
  - NEW RECORD.
- **Revelación a pantalla completa** (un escenario propio):
  - contador de probabilidad con palabras de nivel (*NICE!* → *IMPOSSIBLE!!!*);
  - una animación distinta por rareza (Uncommon verde, Rare azul, Epic violeta con cámara orbital, Legendary dorada, Mythic con transformación del escenario, Anomaly con glitch);
  - pasos de tamaño y ruleta de mutación;
  - botón **SKIP** y toque para acelerar ×2,5.
- **Entrenamiento:**
  - combos ×1 / ×1,5 / ×2 / ×3 (**FRENZY**);
  - modo **AUTO**;
  - **Power Challenge** cada 25 repeticiones;
  - estilo propio por máquina;
  - nuevas poses de dominadas, cinturón de discos y pesa rusa que crece.
- **Progresión sin depender del azar:**
  - 16 misiones de tutorial;
  - 3 misiones diarias de un catálogo de 12, más un bono diario;
  - 38 logros con recompensa garantizada, incluidos objetivos de **colección** (entradas del bestiario) y de **habilidad** (lanzamientos PERFECTOS);
  - contador de garantía (Epic a los 60 lanzamientos, Legendary a los 400). La criatura garantizada es una especie que **aún no tienes**, si queda alguna;
  - personalización (rastros, colores de cápsula y títulos sobre la cabeza);
  - récord del servidor.
- **Audio original con instrumentos reales (samples):**
  - 5 músicas en bucle con arreglos propios: lobby (ukelele, marimba, flauta de pan, steel drums), gym (guitarras, metales, taikos), lab (sintetizadores, vibráfono), santuario (kalimba, arpa, ocarina) y vuelo (orquesta);
  - un **tema principal** original que aparece en todas las pistas;
  - 3 secuencias exclusivas sincronizadas con las cinemáticas (Legendary con fanfarria, Mythic con coro y orquesta, Anomaly con caja de música desafinada);
  - 4 ambientes (pájaros, olas y agua) y 54 efectos, 18 de ellos con instrumentos reales;
  - *ducking*;
  - volumen independiente de Música, Efectos y Ambiente.
- **UI:**
  - 37 iconos originales en un atlas;
  - ventanas con tema e icono propios;
  - ventanas nuevas *Quests* y *Style*.
- **Lobby** rehecho con las referencias de ChatGPT:
  - monumento de cristal;
  - portal con escalinata, marco y título;
  - Training Zone roja y naranja;
  - Capsule Lab azul y violeta con tubos;
  - arcos del santuario en verde;
  - estandartes y cerezos;
  - sin islas flotantes en el lobby.

Todo es **original**, hecho con herramientas gratuitas y sin recursos de pago. Sigue habiendo **una sola dimensión jugable**: las otras cinco no se han tocado.

> **Aviso honesto:** este código se ha escrito y comprobado **fuera de Roblox**:
> - todo compila;
> - pasa el linter sin avisos;
> - las referencias entre módulos son correctas;
> - pasan **2230 pruebas** de lógica;
> - el `.rbxl` se ha generado y revisado con Lune.
>
> Pero **todavía no se ha ejecutado dentro de Roblox Studio**. Además:
> - la música y los efectos se han medido (volumen, picos, empalmes de los bucles, sincronía con las cinemáticas y choques armónicos), pero **ninguna persona los ha escuchado todavía**. Puedes escucharlos ya en `assets/audio/preview/`;
> - las imágenes de `previews/` son renders de Blender, **no capturas de Roblox**.
>
> Si sale un error rojo en *Output*, copia el texto tal cual (script y línea) y lo corrijo.

## 0. Novedades de la rama `claude/post-v0.3-polish` (sin probar en Studio)

La v0.3 aprobada sigue intacta en la rama `claude/kind-sagan-ixgiys`.

- **Mapa optimizado:** de 45 600 a unas 36 700 piezas (−20 %), con el lobby nuevo incluido.
  - El terreno lejos de la línea de vuelo usa bloques más grandes.
  - Los árboles y rocas a más de 60 studs de la línea usan una copia simplificada.
  - El lobby y el pasillo de vuelo conservan todo el detalle.
- **Criaturas en las parcelas lejanas:** a más de 85 studs de la cámara se cambian por una copia ligera (una quinta parte de las piezas). Conservan la mutación, pero no el aura.
- **Instalaciones del lobby rediseñadas** según la referencia de ChatGPT: arenisca, madera, musgo y una runa luminosa por zona.
  - Training Zone: braseros, mancuerna de hueso, suelo de arena y muñecos.
  - Capsule Lab: taller con tejado de teja violeta, chimenea de cristal y pedestales redondos.
  - Arcos de piedra del Sanctuary.
  - Caminos con bordillo, farolas nuevas y plataformas de piedra y latón.
  - Vistas previas en `previews/v04-*.jpg`.
- **Criaturas épicas, legendarias y míticas** con silueta y personalidad propias:
  - Thunderhorn: gran gorguera eléctrica; baja la cabeza en guardia.
  - Prismaback: espalda arqueada y placas de cristal; es tímido y se esconde.
  - Volcanorex: orgulloso; saca pecho, sacude la cabeza y pisotea.
  - Brontowhisper: colosal, con cuello en S y velas de aurora; se balancea con calma.
  - Vista previa en `previews/criaturas-raras-v2.png`.
- **Cuarto marcador: MEJOR PUNTERÍA** (mejor racha de dianas), junto a fuerza, distancia e ingresos.
- **Música del lobby:** el bucle pasa de 66 s a 2 min 12 s.
  - Nueva sección C con una segunda melodía (ocarina y kalimba, después steel drums).
  - Luego vuelve la banda poco a poco y un final con trompeta y flauta en octavas.
  - Hay que **volver a subir `TID_Music.ogg`** (ver `IMPORTAR.md`).
- **Diana de precisión (reto de habilidad):** un disco rojo con un haz de luz marca una distancia en el recorrido. Si aterrizas dentro del margen, es **BULLSEYE**: Éter (12 s de ingresos como mínimo, multiplicado por la racha, hasta ×3) y racha de dianas. La franja roja de la barra de potencia indica la potencia necesaria. Obliga a dosificar la potencia en lugar de lanzar siempre al máximo. Incluye 1 misión diaria, 4 logros, el título *Marksman* y, en el panel DEV, el botón *New target* (pestaña LAUNCH).
- **Pestaña RÉCORDS** en la ventana de misiones: 10 récords personales.
- **Buccaneer Seas (sin integrar):** 10 criaturas vóxel (`tools/voxel/creatures_d2.py`), una vista previa en `previews/d2-buccaneer-criaturas.png` y la estructura del mapa (`tools/world/d2_buccaneer_layout.py`).
- **Corrección:** una pequeña fuga de memoria en el servidor (el limitador de la tienda no se limpiaba al salir un jugador).

**Qué comprobar en Studio de esta rama:**

1. **Instalaciones del lobby:**
   - Comprueba que los materiales (arenisca, teja, yeso) se ven bien.
   - Comprueba que el mostrador del Capsule Lab y las 6 cápsulas quedan apoyados sobre los pedestales nuevos.
   - Comprueba que nadie se queda atascado en los bordillos de los caminos y las parcelas.
2. **Animaciones de las criaturas raras:**
   - DEV → revelación de Thunderhorn, Prismaback, Volcanorex y Brontowhisper.
   - Espera unos 10 s en reposo para ver su gesto propio.
3. **Copias ligeras de las parcelas:**
   - Aléjate más de 85 studs de una parcela con criaturas.
   - Deben cambiar a la copia ligera sin saltar de sitio y volver al acercarte.
4. **Marcador MEJOR PUNTERÍA:** consigue 2 dianas seguidas y comprueba que apareces en él.
5. **Música:** vuelve a subir `TID_Music.ogg` y escucha el lobby completo (2 min 12 s).

## 1. Abrirlo en Roblox Studio

1. Descarga **`build/ThrowIntoDimensions.rbxl`** del repositorio.
2. Haz doble clic en el archivo, o en Studio ve a *File → Open from File…* y elígelo.
3. El mundo ya está dentro del archivo, unas 36 700 piezas: lo ves **sin pulsar Play**.
4. Pulsa **Play (F5)**. El agua se rellena con *Terrain* al empezar, **por eso no se ve en modo edición**.

**Guardado:** solo funciona si el juego está publicado y tiene activado *Game Settings → Security → Enable Studio Access to API Services*. Sin eso se juega igual, pero el progreso se reinicia. Lo que cambies con el panel DEV no se guarda nunca.

**Varios jugadores:** en *Test → Clients and Servers*, elige 2 o 3 jugadores. Así se prueban:

- los rastros y colores de las cápsulas de los demás;
- los títulos sobre la cabeza;
- el aviso de récord del servidor.

### 1.1 Subir el audio y los iconos (gratis, unos 10 minutos)

Sigue la guía paso a paso de **[`IMPORTAR.md`](IMPORTAR.md)**. Son 3 archivos:

- `assets/audio/TID_Music.ogg`: toda la música, las secuencias y los ambientes (7 min 18 s);
- `assets/audio/TID_Sfx.ogg`: los 54 efectos (65 s);
- `assets/icons/TID_Icons.png`: los 37 iconos en una sola imagen. **En la v0.4 el atlas cambió de tamaño: hay que subirlo de nuevo y pegar el nuevo ID en `IconAtlas.luau`.**

Sin este paso el juego funciona, pero sin música y con emojis en lugar de iconos. Puedes escuchar las pistas antes de subirlas en `assets/audio/preview/`.

## 2. Lista de pruebas

Marca cada punto. Si algo no coincide, anota qué ves y copia el error de *Output*. Los puntos marcados **(v0.3)** son nuevos.

### A. Primeros 30 segundos (perfil nuevo: panel DEV → *Reset data*)

- [ ] Apareces en la plaza, junto al **monumento de cristal morado**, frente al portal con escalinata y el cartel **THROW INTO DIMENSIONS!** encima **(v0.3)**.
- [ ] A la derecha, bajo los botones, la tarjeta de misión dice *«Launch your first capsule»*.
- [ ] El primer lanzamiento tiene una franja dorada ancha y siempre da una **Ptero-Pip Rare**, con revelación azul.
- [ ] Al terminar, aviso *«Quest complete…»*, punto rojo en 📜 y botón para reclamar la recompensa.

### B. Lanzamiento (v0.3)

- [ ] Al mantener **Espacio**, clic o **LAUNCH**:
  - zumbido que sube de tono;
  - anillos de energía que suben por la cápsula;
  - columna de aura;
  - sonido «listo» al entrar en la franja dorada.
- [ ] Al soltar en la franja dorada:
  - destello dorado y texto **PERFECT!**;
  - golpe de sonido;
  - micro-pausa (*hit-stop*).
- [ ] **Despegue:** doble onda expansiva, nube de polvo y sonido de lanzamiento. Empieza la música de vuelo y el viento sube con la velocidad.
- [ ] **Portal:** destello, sonido de portal, sacudida de cámara y el texto *Primordial Isle*.
- [ ] **Durante el vuelo:**
  - la suerte (🍀 ×…) sube sin parar;
  - en cada cambio de zona hay anillo, sonido y salto de suerte;
  - si tienes lanzamientos con doble suerte, aparece *«🍀 Double luck: N launches left»*.
- [ ] **Aterrizaje:** cámara lenta con la música más grave, y sonido de tierra, agua o choque con la Barrera.
- [ ] Si superas tu mejor marca: **NEW RECORD!** con sonido propio. Con más jugadores, aviso 👑 del récord del servidor.

### C. Revelación (v0.3, lo más importante)

Usa el panel DEV → *Force rarity* para ver cada una.

- [ ] La pantalla pasa a un **escenario propio**:
  - fondo con rayos giratorios;
  - disco de suelo;
  - la cápsula temblando en el centro.
- [ ] El contador **1 in …** sube:
  - en los umbrales salta una palabra (*NICE!*, *LUCKY!*, *SUPER LUCKY!*, *EPIC LUCK!!*, *LEGENDARY LUCK!!*, *MYTHICAL!!!*, *IMPOSSIBLE!!!*), con destello y sacudida;
  - el nombre se descubre letra a letra.
- [ ] Animación de cada rareza:
  - [ ] **Common:** rápida.
  - [ ] **Uncommon:** remolino verde.
  - [ ] **Rare:** destello azul y rugido.
  - [ ] **Epic:** la cámara gira 90° alrededor de la criatura, con rayos violetas.
  - [ ] **Legendary:** silencio, secuencia musical propia y haces dorados.
  - [ ] **Mythic:** el escenario se vuelve negro y rosa, con láseres, 4 latidos, fragmentos y corte en diagonal.
  - [ ] **Anomaly:** *SIGNAL LOST*, barras de glitch y cámara inclinada. La criatura aparece descentrada y la cámara la busca.
- [ ] Siempre: la criatura aparece de golpe y crece con rebote, y cae un **sello de rareza**.
- [ ] **Tamaño** (DEV → *Size*): cada paso (Big…Titanic) agranda la criatura y la cámara se aleja. **La criatura nunca queda tapada.**
- [ ] **Mutación** (DEV → *Mutation*): ruleta con brillo y luego se aplica el color o efecto.
- [ ] El panel final muestra:
  - mutación y nombre;
  - tamaño, altura y Éter/s;
  - **NEW!** si es nueva;
  - **CONTINUE**.
- [ ] El botón **SKIP** aparece en criaturas repetidas y en rarezas bajas. Tocar la pantalla o pulsar Espacio acelera ×2,5.
- [ ] La música baja durante el contador y vuelve suavemente al cerrar.

### D. Entrenamiento (v0.3)

- [ ] **Dominadas:** impulso (*kip*), balanceo y respiración. La subida es explosiva y la bajada lenta.
- [ ] **Combo y multiplicador:**
  - etiqueta de combo con barra hasta el siguiente nivel: ×1,5 a 5, ×2 a 15 y ×3 a 30;
  - a 30 sale **FRENZY!**, con marco dorado palpitante y música de vuelo;
  - si fallas, aparece *COMBO LOST*.
- [ ] Cada repetición:
  - anillos y chispas alrededor del avatar;
  - el número vuela hasta el contador 💪;
  - sonido distinto para PERFECT, GOOD y MISS.
- [ ] **AUTO:** entrena solo (×0,4) mientras te quedas en la estación.
- [ ] **Power Challenge** cada 25 repeticiones: 3 segundos para tocar todo lo que puedas.
- [ ] Al comprar discos, se ven en el **cinturón de lastre** (dominadas) o la **pesa rusa crece**. Los demás jugadores también lo ven.
- [ ] El medidor ⚡ Pump sigue funcionando como en la v0.2.

### E. Misiones, logros y estilo (v0.3)

- [ ] 📜 **Quests**, pestaña *QUESTS*:
  - misión principal con barra y botón **GO**;
  - 3 misiones diarias con su cuenta atrás;
  - bono diario.
- [ ] Pestaña *ACHIEVEMENTS*: 38 logros, ordenados *listo → pendiente → reclamado*, con lo que desbloquea cada uno.
- [ ] Al reclamar: aviso, monedas volando y sonido.
- [ ] 🎨 **Style:**
  - rastros, colores de cápsula y títulos;
  - los bloqueados muestran qué logro los da;
  - **EQUIP** cambia tu cápsula en la plataforma y el título sobre tu cabeza (*« Título »*).
- [ ] Panel DEV → pestaña *QUESTS* → *Finish quests* completa las misiones actuales, para probar las recompensas.
- [ ] 📖 **Bestiario:** arriba pone *Entries X/121* (especies, tamaños y mutaciones encontrados).

### F. Audio (v0.3, después de subir los audios)

- [ ] Cada zona tiene su música, con fundido de unos 1,5 s al cambiar:
  - plaza: `lobby` y brisa con pájaros;
  - Training Zone: `gym`;
  - Capsule Lab: `lab`;
  - parcelas: `sanctuary` con grillos y agua;
  - junto al portal: zumbido.
- [ ] Los bucles no tienen cortes audibles. **Escucha al menos 2 vueltas de cada uno** (DEV → pestaña *AUDIO*).
- [ ] La música te gusta y encaja con el estilo del juego. Si alguna pista no te convence, dime cuál y qué cambiarías (más alegre, más épica, otro instrumento…).
- [ ] ⚙️ **Ajustes:** tres barras (Música, Efectos, Ambiente) que cambian el volumen al momento y se guardan.
- [ ] Junto a tus criaturas suena un «tic» suave al generar Éter y, a veces, su voz.
- [ ] Abrir y cerrar ventanas, pestañas y compras tienen sonido.

### G. Lobby (v0.3)

- [ ] Hay **carteles grandes** en el portal, la Training Zone, el Capsule Lab y los santuarios.
- [ ] La **Training Zone** tiene puerta roja y naranja, y estandartes rojos.
- [ ] El **Capsule Lab** tiene toldo azul y violeta, 2 tubos de cristal brillantes y estandartes azules.
- [ ] Hay **arcos de madera** con hoja en el paso hacia las parcelas, con estandartes verdes.
- [ ] La clasificación tiene un **trofeo dorado** encima.
- [ ] Los cerezos rodean la plaza **sin tapar** el gimnasio, el laboratorio ni el portal.
- [ ] Ninguna isla flotante tapa las instalaciones.
- [ ] El rendimiento es aceptable. Mira el FPS con Shift+F5, y si puedes pruébalo con el emulador de móvil (*Test → Device*).

### H. Lo que ya existía (v0.2), y debe seguir funcionando

- [ ] Las parcelas, el Éter por segundo y la ventana *Welcome back!* (DEV → *Offline 1 h*).
- [ ] 🚀 **Lab:** Potencia, Alcance y Estabilidad, con ×1, ×10 y MAX; cambiar de cápsula.
- [ ] 🏋️ **Gym:** comprar equipo y discos.
- [ ] 🌀 **Portal:** la llave de la D2 se compra, pero la dimensión aún no se juega.
- [ ] 📖 **Bestiario** y 🍀 **Probabilidades**, que ahora también muestra el contador de garantía.
- [ ] Idioma inglés, español o automático. **Todos** los textos cambian, también los carteles del mundo.
- [ ] Las 3 clasificaciones se rellenan.

## 3. Controles

| Acción | PC | Móvil / mando |
|---|---|---|
| Cargar y lanzar | Mantener **Espacio** o clic cerca de tu plataforma | Botón **LAUNCH** / R2 |
| Acelerar la revelación | Clic o **Espacio** (×2,5); botón **SKIP** | Tocar la pantalla; **SKIP** |
| Entrenar | **E** junto a la estación; **Espacio** o clic en cada repetición; **Q** para salir | Tocar el aviso, tocar 💪 / A, B |
| Power Challenge | Pulsar lo más rápido posible | Tocar lo más rápido posible |
| Misiones / Estilo | Botones 📜 y 🎨 de la izquierda | Igual |

## 4. Panel DEV (solo en Studio)

Botón **🧪 DEV**, abajo a la izquierda. En los servidores publicados no existe: el servidor rechaza esas órdenes fuera de Studio. Lo que cambies con él **no se guarda nunca**.

| Pestaña | Qué permite probar |
|---|---|
| **REVEALS** | Elige rareza, especie, tamaño y mutación, y marca *NEW* o *Guaranteed*. **▶ PLAY REVEAL** reproduce la cinemática ahí mismo, sin lanzar y sin añadir nada al perfil. También hay botones para ver **todas las rarezas**, **todos los tamaños** o **todas las mutaciones** seguidas. |
| **LAUNCH** | Fuerza la rareza, especie, tamaño o mutación del **siguiente lanzamiento real** (cuenta para misiones, garantía y bestiario). Incluye **Anomaly** y **The Watcher**. *Random* quita lo forzado. |
| **AUDIO** | Estado de la subida (✔ / ✖). Las 6 pistas en bucle, las 3 secuencias de rareza, los 4 ambientes y los **54 efectos**, cada uno con su botón. *STOP* para la música. |
| **CAPSULES** | Tener todas las cápsulas, equipar cualquiera (con su vista previa), mejoras al máximo o reiniciarlas, y abrir el Lab. |
| **TRAINING** | Pump al máximo; *Next rep: FRENZY* y *Next rep: CHALLENGE* (mientras entrenas en una estación); cualquier equipo con 0, 3, 5 o 10 discos; quitar todo el equipo; abrir el Gym. |
| **QUESTS** | Completar las misiones actuales, reiniciarlas, simular **un día nuevo** (nuevas diarias), poner **todos los logros listos para reclamar**, reiniciar logros y estilo, desbloquear todo el estilo y +10 lanzamientos con doble suerte. |
| **PROFILE** | +1M / +100M de Éter, simular 1 hora fuera, perfil nuevo, y fuerza suficiente para el cráter o la Barrera. |

## 5. Cómo se genera el archivo

```
rojo build default.project.json -o build/scripts.rbxlx     # scripts
python3 tools/world/worldgen.py                             # mundo -> build/world.json + CourseData.luau
lune run tools/world/build_place.luau .                     # une todo -> build/ThrowIntoDimensions.rbxl
python3 tools/voxel/build.py                                # (solo si cambian criaturas o cápsulas)
python3 tools/audio/compose.py                              # (solo si cambia el audio) -> assets/audio + AudioMap.luau
python3 tools/icons/render_icons.py                         # (solo si cambian los iconos) -> assets/icons + IconAtlas.luau
lune run tools/ui/snap.luau build/ui                        # simula la UI real en Lune y comprueba solapes en 4 pantallas
python3 tools/ui/render_ui.py draw build/ui/hud_pc.json out.jpg  # vista previa aproximada de la UI (NO es captura de Roblox)
```

- **El mundo:** `tools/world/worldgen.py` y `tools/world/worldprops.py`.
- **Vista previa en Blender:** `tools/world/preview_world.py OUT tomas…`. Ver `previews/LEEME.md`.
- **El audio:** se sintetiza por código con numpy (`tools/audio/compose.py`). No usa muestras de terceros, así que la licencia es nuestra.

## 6. Estructura

```
build/ThrowIntoDimensions.rbxl   abrir en Studio (mundo + scripts)
assets/audio/                    TID_Music.ogg, TID_Sfx.ogg (para subir) y preview/ (pistas sueltas)
assets/icons/                    TID_Icons.png (para subir) y preview.png
src/shared/                      Config, Formulas, Odds, Progress, Localization (en/es), AudioIds, IconAtlas
src/shared/Generated/            modelos vóxel, recorrido y AudioMap (no editar a mano)
src/server/                      DataService, LaunchService, TrainingService, ShopService, ProgressService,
                                 SanctuaryService, LobbyService
src/client/                      Main, Hud, Panels, Flight, Reveal, Training, Sanctuary, Poses, Audio,
                                 WorldFx, Creatures, CameraRig, UI, State
tools/                           world/, voxel/, audio/, icons/, economy/ (simulador)
tests/                           pruebas con Lune y comprobaciones cruzadas
docs/DISENO-v0.3.md              análisis de los vídeos y diseño de la v0.3
previews/                        renders de Blender (NO son capturas de Roblox)
```

## 7. Comprobaciones automáticas

```
lune run tests/compile.luau     # compila los 39 archivos .luau
lune run tests/run.luau         # 2343 pruebas: probabilidades, garantía, diana, misiones, logros, economía, 445 textos en/es
selene src                      # linter: 0 errores, 0 avisos
python3 tests/crossref.py       # cada Modulo.funcion, texto y nombre de sonido usado existe
```

## 8. Equilibrio (simulador, no son datos de jugadores reales)

Resultado de `python3 tools/economy/sim.py 60 12`: 60 jugadores simulados, hasta 12 h, solo Primordial Isle, ciclo de lanzamiento de 13 s. Son **estimaciones de un modelo**, no medidas: hay que confirmarlas con jugadores reales.

| Hito (mediana) | Entrena | No entrena |
|---|---|---|
| Primer Epic | 8 min | 8 min |
| Primer Legendary | 29 min | 34 min |
| Llave de la D2 | 31 min | 47 min |
| **Primer Mítico** | **2,0 h** | **2,2 h** |

Las cifras cambian un poco respecto a la versión anterior del README solo porque el simulador ahora también elige la especie, y eso cambia la secuencia de números aleatorios. Las reglas del juego no han cambiado.

- El primer Mítico queda **dentro del objetivo de 2-3 h**, por eso la probabilidad del Mítico se mantiene en 1 entre 25 000.
- El contador de garantía no incluye el Mítico.
- La Anomaly es fija: 1 entre 1 000 000, y la suerte no la afecta.
- Detalle completo en `tools/economy/sim_result.txt`.
- **Garantías y progresión:** revisión completa en [`docs/REVISION-progresion-v0.3.md`](docs/REVISION-progresion-v0.3.md). En resumen:
  - la garantía casi nunca se activa (como mucho el 17 % de las Épicas en los primeros 15 minutos, y ninguna Legendaria), así que **no hace el juego repetitivo**;
  - lo que sí lo hace es que la suerte llega a su **máximo hacia la primera hora**. Desde entonces las probabilidades no cambian y las Comunes desaparecen. **Queda pendiente de tu decisión** antes de la v0.4.

## 9. Decisiones aplicadas tal como se propusieron

Si alguna no te convence, se cambia en `src/shared/Config.luau` o `src/shared/Progress.luau`.

- **D12:** la Fuerza sustituye al Motor (`alcance máx. = 2,5 × √Fuerza`).
- **D13:** Potencia, Alcance y Estabilidad pasan a la cápsula.
- **D14:** offline al 25 %, con tope de 2 h.
- **D15 (v0.3):** primer Mítico con una mediana de entre 2 y 3 h.
- **Garantía transparente (v0.3):** se ve en la ventana de probabilidades.
- **La personalización solo se gana con logros:** no se compra.
- **Sin Robux ni segunda moneda** (confirmado por ti): la monetización se hará cuando el juego esté suficientemente pulido.

## 10. Limitaciones conocidas

- **Sin probar en Studio:** es lo más importante.
- **El audio no lo ha escuchado ninguna persona:**
  - se ha comprobado el volumen, los picos, los empalmes de los bucles, la sincronía con las cinemáticas y que no haya notas que choquen con los acordes;
  - puede que alguna pista o efecto no guste y haya que retocarlo. Es fácil: cada pista es una partitura en `tools/audio/soundtrack.py`.
- **Suerte al máximo hacia la primera hora** (ver sección 8): después, las probabilidades ya no cambian.
- **Rendimiento:**
  - unas 45 800 piezas en el mundo, más las criaturas de las parcelas;
  - la revelación crea su escenario y lo destruye al terminar.

  Hay que medir el FPS en un móvil de gama media.
- **Iconos y audio:** hay que subirlos a mano (secciones 1.1 y 1.2). Hasta entonces se usan emojis y sonidos internos.
- **Aún no existen:**
  - clasificaciones globales;
  - visitas a parcelas;
  - el Silo de Éter;
  - ver volar las cápsulas de los demás;
  - las dimensiones 2 a 6.
- **Criaturas:** siguen hechas de bloques (Parts). Pasarlas a mallas (MeshPart) reduciría piezas, pero necesita exportar desde Blender y subir cada malla. Queda para la siguiente versión.
- **Poses:** pensadas para avatares **R15**.
