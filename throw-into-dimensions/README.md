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
  - 30 logros con recompensa garantizada;
  - contador de garantía (Epic a los 60 lanzamientos, Legendary a los 400);
  - personalización (rastros, colores de cápsula y títulos sobre la cabeza);
  - récord del servidor.
- **Audio original:**
  - 5 músicas en bucle (lobby, gym, lab, santuario, vuelo);
  - 3 secuencias exclusivas (Legendary, Mythic, Anomaly);
  - 4 ambientes y 54 efectos;
  - *ducking*;
  - volumen independiente de Música, Efectos y Ambiente.
- **UI:**
  - 34 iconos originales en un atlas;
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
> - pasan **2047 pruebas** de lógica;
> - el `.rbxl` se ha generado y revisado con Lune.
>
> Pero **todavía no se ha ejecutado dentro de Roblox Studio**. Además:
> - la música y los efectos solo se han medido (volumen y picos), **nadie los ha escuchado todavía**;
> - las imágenes de `previews/` son renders de Blender, **no capturas de Roblox**.
>
> Si sale un error rojo en *Output*, copia el texto tal cual (script y línea) y lo corrijo.

## 1. Abrirlo en Roblox Studio

1. Descarga **`build/ThrowIntoDimensions.rbxl`** del repositorio.
2. Haz doble clic en el archivo, o en Studio ve a *File → Open from File…* y elígelo.
3. El mundo ya está dentro del archivo, unas 45 800 piezas: lo ves **sin pulsar Play**.
4. Pulsa **Play (F5)**. El agua se rellena con *Terrain* al empezar, **por eso no se ve en modo edición**.

**Guardado:** solo funciona si el juego está publicado y tiene activado *Game Settings → Security → Enable Studio Access to API Services*. Sin eso se juega igual, pero el progreso se reinicia. Lo que cambies con el panel DEV no se guarda nunca.

**Varios jugadores:** en *Test → Clients and Servers*, elige 2 o 3 jugadores. Así se prueban:

- los rastros y colores de las cápsulas de los demás;
- los títulos sobre la cabeza;
- el aviso de récord del servidor.

### 1.1 Subir la música y los efectos (gratis, unos 5 minutos)

Sin este paso el juego funciona, pero **sin música**, y los efectos usan los pocos sonidos internos de Roblox.

1. En Studio, abre *View → Asset Manager → Bulk Import*. También vale *Creator Hub → Creations → Audio → Upload*.
2. Sube los dos archivos:
   - **`assets/audio/TID_Music.ogg`**: 6 min 2 s, toda la música y los ambientes;
   - **`assets/audio/TID_Sfx.ogg`**: 70 s, todos los efectos.

   Son 2 subidas en total. Roblox revisa los audios y pueden tardar unos minutos en estar disponibles.
3. Clic derecho en cada audio → *Copy Asset ID*.
4. Pega los IDs en **`src/shared/AudioIds.luau`**:
   ```lua
   return {
   	Music = "rbxassetid://TU_ID_DE_MUSICA",
   	Sfx = "rbxassetid://TU_ID_DE_EFECTOS",
   }
   ```
   Hay dos formas de hacerlo:
   - **Con Rojo:** edita el archivo y regenera el `.rbxl` (sección 5).
   - **Sin Rojo:** en Studio, edita el ModuleScript `ReplicatedStorage → Shared → AudioIds` directamente.
5. Si publicas el juego en un **grupo**, sube los audios a ese mismo grupo, porque Roblox no deja usar audios de otro propietario.

Para escuchar las pistas sueltas antes de subirlas, están en `assets/audio/preview/` (lobby, gym, lab, santuario, vuelo, secuencias y ambientes).

### 1.2 Subir los iconos (gratis, 1 minuto)

Sin este paso la UI usa emojis en lugar de los iconos originales.

1. Ve a *Asset Manager → Images → Import* y elige **`assets/icons/TID_Icons.png`** (768×768).
2. Clic derecho → *Copy Asset ID*.
3. Pégalo en `src/shared/IconAtlas.luau`, en el campo `image = "rbxassetid://…"`. En Studio, el módulo es `ReplicatedStorage → Shared → IconAtlas`.

`assets/icons/preview.png` muestra los 34 iconos.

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
- [ ] Pestaña *ACHIEVEMENTS*: 30 logros, ordenados *listo → pendiente → reclamado*, con lo que desbloquea cada uno.
- [ ] Al reclamar: aviso, monedas volando y sonido.
- [ ] 🎨 **Style:**
  - rastros, colores de cápsula y títulos;
  - los bloqueados muestran qué logro los da;
  - **EQUIP** cambia tu cápsula en la plataforma y el título sobre tu cabeza (*« Título »*).
- [ ] Panel DEV → *Finish quests* completa las misiones actuales, para probar las recompensas.

### F. Audio (v0.3, después de subir los audios)

- [ ] Cada zona tiene su música, con fundido de unos 1,5 s al cambiar:
  - plaza: `lobby` y brisa con pájaros;
  - Training Zone: `gym`;
  - Capsule Lab: `lab`;
  - parcelas: `sanctuary` con grillos y agua;
  - junto al portal: zumbido.
- [ ] Los bucles no tienen cortes audibles. **Escucha al menos 2 vueltas de cada uno.**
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

Botón **🧪 DEV**, abajo a la izquierda. En los servidores publicados no existe: el servidor rechaza esas órdenes fuera de Studio.

| Botón | Qué hace |
|---|---|
| +1M Ether / +100M Ether | Éter para probar las tiendas |
| Full Pump | Pump al máximo |
| Offline 1 h | Simula volver tras 1 hora fuera |
| Reset data | Perfil nuevo (para probar el tutorial) |
| **Finish quests (v0.3)** | Completa la misión de tutorial y las diarias actuales |
| **+10 lucky launches (v0.3)** | 10 lanzamientos con doble suerte |
| Reach Crater / Reach Barrier | Fuerza suficiente para llegar al cráter o a la Barrera |
| Random | Quita lo forzado |
| Rareza / especie / tamaño / mutación | Fuerza el resultado del siguiente lanzamiento. Incluye **Anomaly** y la especie **The Watcher** |

## 5. Cómo se genera el archivo

```
rojo build default.project.json -o build/scripts.rbxlx     # scripts
python3 tools/world/worldgen.py                             # mundo -> build/world.json + CourseData.luau
lune run tools/world/build_place.luau .                     # une todo -> build/ThrowIntoDimensions.rbxl
python3 tools/voxel/build.py                                # (solo si cambian criaturas o cápsulas)
python3 tools/audio/compose.py                              # (solo si cambia el audio) -> assets/audio + AudioMap.luau
python3 tools/icons/render_icons.py                         # (solo si cambian los iconos) -> assets/icons + IconAtlas.luau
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
lune run tests/run.luau         # 2047 pruebas: probabilidades, garantía, misiones, logros, economía, 361 textos en/es
selene src                      # linter: 0 errores, 0 avisos
python3 tests/crossref.py       # cada Modulo.funcion, texto y nombre de sonido usado existe
```

## 8. Equilibrio (simulador, no son datos de jugadores reales)

Resultado de `python3 tools/economy/sim.py 60 12`: 60 jugadores simulados, hasta 12 h, solo Primordial Isle, ciclo de lanzamiento de 13 s. Son **estimaciones de un modelo**, no medidas: hay que confirmarlas con jugadores reales.

| Hito (mediana) | Entrena | No entrena |
|---|---|---|
| Primer Epic | 12 min | 11 min |
| Primer Legendary | 25 min | 39 min |
| Llave de la D2 | 31 min | 48 min |
| **Primer Mítico** | **1,9 h** | **2,4 h** |

- El primer Mítico queda **dentro del objetivo de 2-3 h**, por eso la probabilidad del Mítico se mantiene en 1 entre 25 000.
- El contador de garantía no incluye el Mítico.
- La Anomaly es fija: 1 entre 1 000 000, y la suerte no la afecta.
- Detalle completo en `tools/economy/sim_result.txt`.

## 9. Decisiones aplicadas tal como se propusieron

Si alguna no te convence, se cambia en `src/shared/Config.luau` o `src/shared/Progress.luau`.

- **D12:** la Fuerza sustituye al Motor (`alcance máx. = 2,5 × √Fuerza`).
- **D13:** Potencia, Alcance y Estabilidad pasan a la cápsula.
- **D14:** offline al 25 %, con tope de 2 h.
- **D15 (v0.3):** primer Mítico con una mediana de entre 2 y 3 h.
- **Garantía transparente (v0.3):** se ve en la ventana de probabilidades.
- **La personalización solo se gana con logros:** no se compra.
- **Sin Robux ni segunda moneda en la v0.3.** Las referencias de ChatGPT muestran una moneda dorada y botones «+». **Queda pendiente de tu decisión** si se añaden y cuándo.

## 10. Limitaciones conocidas

- **Sin probar en Studio:** es lo más importante.
- **El audio no se ha escuchado:**
  - solo se ha comprobado el volumen (ebur128) y que los bucles empalman;
  - puede que alguna pista o efecto no guste y haya que retocarlo.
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
