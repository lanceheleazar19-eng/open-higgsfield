# Throw into Dimensions! · Diseño v0.3: «que sea divertido»

> La v0.2 funcionaba, pero aburría. Este documento recoge el análisis fotograma a fotograma de los tres vídeos originales, lo que aprendemos de él y cómo se traduce en la v0.3.
>
> Todas las cifras de tiempo salen de medir los vídeos con `ffmpeg`:
> - detección de cortes de escena (umbral 0,25);
> - hojas de contacto a 3-4 fps;
> - envolvente de volumen y detección de golpes de sonido cada 50 ms.
>
> Hoja de contacto: una imagen con muchos fotogramas del vídeo en cuadrícula.
>
> No son estadísticas de mercado. Solo describen lo que se ve y se oye en esos tres clips.

## 1. Análisis fotograma a fotograma

### 1.1 Vídeo A: lanzamiento en la nieve (vertical, 37,8 s)

| Tiempo | Qué pasa | Detalle de game feel |
|---|---|---|
| 0,0-2,3 s | El personaje corre por un pasillo hacia la puerta «Crystal Ice Caves» | No hay tiempo muerto: el clip empieza en movimiento |
| 2,3-4,2 s | Aparece la barra vertical (verde, amarillo, naranja, rojo) y el texto **TAP TO THROW!** | La aguja sube y baja. Cada pulsación suma un número flotante (+4, +9, +13) junto a la barra |
| 4,2-5,0 s | **PERFECT! +20 POWER** con un primer plano del personaje | Corte a primer plano durante unos 0,6 s: el juego celebra el acierto antes de lanzar |
| 5,0-6,0 s | El personaje gira con el objeto y el cuerpo se tuerce exageradamente | Anticipación clara: carga hacia atrás y suelta |
| 6-12 s | Vuelo en tercera persona por un carril. Arriba en el centro, «**1.14X → 669KX → 59.85MX LUCK**» y el nombre de la zona debajo | El multiplicador de suerte **sube sin parar**, unas 10 veces por segundo, con escala que salta. El fondo cambia de zona cada 1-2 s |
| 12-13 s | Aterriza: partículas verdes y luego fundido a negro de ~0,5 s | La transición a la revelación es muy corta |
| 13-21 s | Cámara cenital fija. El contador «**1 in 1 → 1 in 7.946.318.718**» crece de forma geométrica, ×2 cada ~0,33 s | Encima del número aparece la palabra del nivel, que cambia de color: NICE (blanco), LUCKY (verde), SUPER LUCKY (azul o violeta), GODLY LUCK (arcoíris) |
| 13-21 s (a la vez) | El nombre se rellena **letra a letra** («F_ _-C_at M_ _ate_») mientras sube el contador | La escena se oscurece. Aparecen anillos orbitales y la **silueta negra** de la criatura parpadea |
| 21-28 s | Cinemática de rareza máxima: fondo negro y rojo, láseres cruzados, flechas metálicas que atraviesan la pantalla. Termina en un **flash blanco** y en dos barras diagonales que se abren como un corte | Unos 7 s de espectáculo puro, con golpes de sonido cada ~0,4-0,6 s (medido: 21,2 / 22,5 / 23,6 / 24,6 / 25,4 / 26,0 / 26,5 / 27,0 / 27,8 s) |
| 28-34 s | La criatura aparece en el centro, a tamaño grande. **Ruleta de mutación**: el color cambia cada ~0,25 s y se frena hasta **INFINITE RAINBOW**, con el ingreso «7.34B snowflakes/s» | El título, el contador final y la rareza quedan a la vista. La criatura no se tapa nunca |

### 1.2 Vídeo B: lanzamiento horizontal (16:9, 29,2 s)

| Tiempo | Qué pasa | Detalle |
|---|---|---|
| 0-5 s | Barra con +14 / +20 PERFECT y un pase **100x LUCK** | El jugador ve sus multiplicadores **antes** de lanzar |
| 5-9 s | Vuelo. «52.76X → 57.98X LUCK» arriba y el nombre de la zona («Cursed Carnival», «Eclipse Kingdom») | Cada zona tiene su propia arquitectura y color. El cambio de zona es instantáneo |
| 9-10 s | Aterrizaje con partículas verdes. Negro de 0,5 s | — |
| 10-22 s | El contador sube por niveles: **LUCKY! → INSANE LUCK! → LEGENDARY LUCK!! → GODLY LUCK!!! → IMPOSSIBLE!!!** | **Cada cambio de nivel tiñe todo el fondo** (verde, rojo, violeta, blanco) durante un instante, lanza un anillo que se expande y suena un golpe (medido: 14,2 / 14,7 / 15,3 / 15,7 / 16,25 / 16,65 / 17,1 s) |
| 12-16 s | La cámara vuela sobre el castillo y las letras del ahorcado se van rellenando | Movimiento continuo: nunca hay un plano quieto sin información |
| 22-25 s | **Golpe final**: flash blanco, anillos concéntricos, tréboles cayendo, «RUBY / CROWNBREAKER AUROCHS / INFINITE / $15.50cd/s (x2)» | El resultado se lee en tres líneas: mutación pequeña arriba, nombre enorme y luego tamaño e ingresos |

### 1.3 Vídeo C: «Snipe» (vertical, 38,0 s)

| Tiempo | Qué pasa | Detalle |
|---|---|---|
| 0-1 s | Mira telescópica con bandas de rareza | — |
| 1-2 s | Disparo: **flash blanco** que llena la pantalla y un rayo de color | El impacto se siente gracias a 2-3 fotogramas blancos |
| 2-5 s | «**Luck x1**» y unos dados saltan sobre el texto: ×5, ×25, ×625, ×3.125… hasta **562,500** | El número **crece de tamaño** con cada multiplicación y acaba ocupando media pantalla, en arcoíris |
| 5-8 s | Viaje rapidísimo por un túnel con cortes cada ~0,3 s | Detección de cortes: 2,27 / 2,3 / 2,7 / 3,4 / 3,87 / 3,9 / 4,23 s |
| 8-30 s | La criatura queda en el centro sobre un **fondo de rayos de sol** que gira. Las palabras de tamaño entran desde un lateral, cada vez más grandes y de otro color: **BIG! → LARGE! → HUGE! → MASSIVE! → GIGANTIC! → COLOSSAL!** | Cada paso: el texto golpea, la criatura crece, el contador «1 in 6 → 24 → 41 → 59…» se actualiza y la cámara se aleja un poco. Golpes de audio cada ~0,6-0,8 s (medido: 9,5 / 12,35 / 18,65 / 23,25 / 27,85 / 32,4 s) |

### 1.4 Sonido (medido en los tres vídeos)

- **Música constante** de fondo, alegre y con mucho ritmo, a un volumen alto y estable. Medido: entre −11 y −20 dB de media por segundo en el vídeo C.
- **Los golpes de la revelación son lo más fuerte del clip.** En el vídeo A, la cinemática máxima sube de −30 dB a −9 dB.
- Justo antes de la cinemática hay **casi silencio** (−74 dB en el segundo 8 del vídeo A). El contraste silencio → golpe es parte del efecto.
- Los golpes del contador siguen un **ritmo regular**, cada 0,4-0,6 s. El jugador «siente» que sube aunque no lea el número.

### 1.5 Patrones que la v0.2 no tenía

1. **El número que crece**, primero la suerte y luego el «1 in N»: es el motor del suspense. Crece de forma geométrica, con saltos de escala y palabras de nivel que cambian de color.
2. **La pantalla entera reacciona a cada subida de nivel**: color del fondo, anillo, golpe de sonido y partículas.
3. **La criatura es el centro absoluto** sobre un fondo propio (rayos, color sólido o espacio) y el resultado se lee en tres líneas grandes. La v0.2 usaba una tarjeta negra lateral y la cámara del terreno, que a veces tapaba la criatura.
4. **Contraste**: silencio u oscuridad antes del golpe, y flash blanco en el golpe.
5. **Transiciones de 0,3-0,5 s**, sin esperas.
6. **Celebrar el acierto** (PERFECT con primer plano) **antes** del lanzamiento.
7. **El tamaño y la mutación son mini-revelaciones** con su propio ritmo: golpe, texto y crecimiento cada ~0,7 s, y ruleta de colores que se frena.

## 2. Especificación de game feel de la v0.3

### 2.1 Reglas generales

- **Toda acción tiene respuesta en menos de 100 ms**: sonido, escala del botón (0,92 → 1,06 → 1) y partícula o número flotante.
- Los números suben con **contador animado** (tween de 0,4 s) y un «pop» de escala. Nunca saltan de golpe.
- **Ninguna espera mayor de 0,5 s sin información nueva en pantalla.**
- La cámara de revelación **nunca** se sitúa detrás de un obstáculo: la revelación ocurre en un **escenario propio** («Reveal Stage»).
- Todo es acelerable: tocar = ×2.5. El botón **SKIP ⏩** está siempre visible en repeticiones.

### 2.2 Lanzamiento

| Fase | Duración | Qué ve y oye el jugador |
|---|---|---|
| Carga | mantener pulsado | Aura de energía que crece en el personaje y en la cápsula: chispas, anillos que suben, temblor creciente. El sonido sube de tono con la potencia y la cámara se acerca despacio (FOV 70 → 62) |
| Zona perfecta | al soltar | **PERFECT!** gigante con contorno, «+20 % POWER», flash blanco de 2 fotogramas, cámara lenta de 0,25 s, golpe grave y racha 🔥 |
| Lanzamiento | 0,35 s | Pose de lanzamiento exagerada (torsión), onda expansiva en el suelo, golpe y «whoosh» |
| Portal | 0,6 s | La cápsula entra en el vórtice, la pantalla se dobla (FOV 100), flash del color de la dimensión y nombre de la dimensión |
| Vuelo | variable | **Multiplicador de suerte** gigante arriba en el centro, que sube de forma continua de ×1 hasta la suerte final (zona × racha × Power). Banner de zona con color propio. Contador de distancia animado y velocidad |
| Cruce de zona | instantáneo | Flash del color de la zona, anillo, el multiplicador da un salto (+escala) y suena un golpe con tono creciente |
| Aterrizaje | 0,4 s | Impacto, polvo o salpicadura, temblor de cámara. Fundido a negro de 0,3 s hacia el Reveal Stage |

### 2.3 Revelación: el «Reveal Stage»

Es un escenario 3D propio, construido por el cliente lejos del mundo. Tiene:

- un fondo con gradiente y rayos que giran (SurfaceGui);
- un suelo circular;
- iluminación propia;
- la cámara fija de frente.

La criatura se muestra a una escala de presentación que **siempre cabe en pantalla**. El tamaño real se comunica con el crecimiento, el texto y la regla en metros.

Secuencia común:

1. **Contador de probabilidad.** «1 in 1 → 1 in N», con crecimiento geométrico, palabras de nivel y cambios de color.
2. **Ahorcado.** Las letras del nombre se rellenan mientras sube el contador.
3. **Golpe.** La silueta se ilumina, flash, la criatura salta a escena y aparecen la placa de rareza y el nombre completo.
4. **Tamaño.** Si no es Normal: BIG! → HUGE! → … con un golpe por paso.
5. **Mutación.** Si tiene: ruleta de colores que se frena.
6. **Resultado.** Tres líneas grandes (mutación, NOMBRE, tamaño e ingresos), «NEW!» y el botón «CONTINUE».
7. **Salida.** Un rayo lleva la criatura a tu parcela y aparece el aviso.

| Rareza | Duración | Exclusivo de la rareza |
|---|---|---|
| Common | ~1,6 s | Contador corto, «pop» con rebote y confeti gris |
| Uncommon | ~2,2 s | Fondo verde, remolino de **partículas verdes** y hojas |
| Rare | ~3,2 s | **Destello azul**, la silueta se rompe en cristales azules y anillo eléctrico |
| Epic | ~4,5 s | Fondo violeta con nebulosa, **la cámara orbita 90°** y entra con zoom; relámpagos violetas |
| Legendary | ~6,5 s | Silencio de 0,4 s, **rayos dorados** que caen del cielo y la criatura **desciende** envuelta en luz y ruge. Lluvia de chispas doradas. Fanfarria propia |
| Mythic | ~9 s | **El escenario se transforma**: eclipse, el fondo pasa a negro y rosa, láseres cruzados y fragmentos de cristal que atraviesan la pantalla. Cuenta atrás de latidos, flash blanco y **corte diagonal** que abre la imagen. Música propia |
| Anomaly | ~10 s | **Falso error**: la UI se descoloca, el texto se corrompe y aparece «SIGNAL LOST». Barras RGB desplazadas, el fondo pasa a estática y el sonido se corta. La cámara gira y la criatura aparece **donde no estaba la cámara**. Se oye un sonido invertido |

**Contador y palabras de nivel.** Se usan las palabras propias del juego, no las de los vídeos:

| Probabilidad | Palabra | Color |
|---|---|---|
| < 1/10 | — | blanco |
| ≥ 1/10 | NICE! | blanco |
| ≥ 1/50 | LUCKY! | verde |
| ≥ 1/250 | SUPER LUCKY! | azul |
| ≥ 1/1.500 | EPIC LUCK!! | violeta |
| ≥ 1/10.000 | LEGENDARY LUCK!! | dorado |
| ≥ 1/100.000 | MYTHICAL!!! | rosa |
| ≥ 1/1.000.000 | IMPOSSIBLE!!! | arcoíris |

Cada nivel nuevo:

- tiñe el fondo durante 0,15 s;
- lanza un anillo;
- suena un golpe con tono creciente;
- añade confeti.

**Saltar y acelerar.**

- Tocar la pantalla acelera ×2.5.
- **SKIP** termina la secuencia y muestra el resultado directamente. Aparece tras 0,5 s si la especie ya era conocida, y siempre en Common y Uncommon.
- Con la opción «Skip repeats» activada, las repeticiones Common y Uncommon sin tamaño ni mutación duran ~0,8 s.

### 2.4 Entrenamiento

- **Cada aparato tiene identidad.** Pull-up Bar: barra de bambú con cuerdas y piedras. Bone Kettlebell: pesa de hueso y ámbar. Cada uno tiene su color de efectos, sonido de golpe y pose propia.
- **Las placas se ven.** Discos de piedra en el aparato (0-10) y número «×1.2ⁿ» visible.
- **La fuerza se ve.** Venas de energía en los brazos al hacer Perfect, ondas de choque en el suelo cada 5 de combo y «+X 💪» que sale volando hacia el contador.
- **Combo con niveles**: ×1, ×1.5 (5), ×2 (15) y **FRENZY** (30) con música acelerada y efectos dorados. El combo multiplica la ganancia.
- **Para que no sea una obligación:**
  - **Auto-entreno**: si no pulsas, haces repeticiones «Good» automáticas al 40 %. Puedes dejar el personaje entrenando mientras miras el santuario.
  - **Desafío de potencia** cada 25 repeticiones: 3 s de pulsaciones rápidas con premio ×5.
  - Las misiones diarias dan objetivos concretos («20 Perfects seguidos»).
  - Cada lanzamiento también entrena de forma pasiva (ya existía).

### 2.5 UI

Reglas del kit v2:

- **Tipografía**: Luckiest Guy para títulos y números grandes; Fredoka One para textos. **Contorno negro de 3-4 px en todo.**
- **Botones** con «bisel»: cara con gradiente vertical, sombra inferior de 6 px más oscura y contorno negro. Al pulsar: escala 0,92, la sombra se reduce y suena un clic.
- **Iconos originales.** Atlas de iconos vóxel renderizados en Blender (`assets/icons/atlas.png`). Mientras no se suba, se usan emojis como respaldo.
- **Colores por sistema**:

  | Sistema | Color |
  |---|---|
  | Lab | azul o violeta |
  | Gym | rojo o naranja |
  | Santuario | verde |
  | Portal | violeta |
  | Misiones | dorado |

- **Móvil**:
  - todo escala con el tamaño de la pantalla (UIScale);
  - botones de al menos 56 px;
  - el botón LAUNCH está abajo a la derecha, al alcance del pulgar;
  - las ventanas ocupan el 92 % del ancho en pantallas estrechas.

## 3. El primer recorrido del jugador

Los objetivos de la v0.3 se resumen en la tabla siguiente. Los tiempos se validan con `tools/economy/sim.py` (ver el README).

| Momento | Qué hace | Por qué sigue jugando |
|---|---|---|
| **0-30 s** | Aparece frente al portal. Una flecha y el botón LAUNCH palpitan. El primer lanzamiento tiene la zona perfecta ancha (tutorial) y está **garantizado**: Ptero-Pip Rare, con revelación azul | Gratificación inmediata y la primera misión completada («Launch your first capsule»), con recompensa |
| **30 s-5 min** | 5-10 lanzamientos. Las misiones le llevan al Gym («Do 10 reps») y al Lab («Upgrade Power»). Coloca criaturas en su parcela y ve el Éter subir | Objetivos claros, cada uno con recompensa garantizada y una barra de progreso |
| **5-15 min** | Compra la Bone Kettlebell y las primeras placas. Supera los 400 m (Steam River). Primer Epic garantizado por el **contador de garantía** | Nueva zona, nueva música, primer Epic con cámara orbital. Logros «Steam River» y «Epic» |
| **15-30 min** | Mejora Power y Range. Amplía el santuario. Primer Legendary (mediana simulada: unos 25 min; la garantía salta a los 400 lanzamientos sin Legendary) | Fanfarria legendaria. Sube posiciones en la clasificación del servidor y desbloquea el primer título |
| **30-60 min** | Llega a Volcano Slopes (600 m) y luego a Origin Crater. Completa las 3 misiones diarias. Desbloquea un rastro de cápsula y un color nuevo | Personalización visible para los demás, competición del servidor y la cuenta atrás hacia el Mítico |
| **1-3 h** | Barrier (1.000 m), llave de la D2 y **primer Mítico** (objetivo: mediana entre 2 y 3 h) | La cinemática más espectacular y un anuncio a todo el servidor |

## 4. Sistemas nuevos para no depender solo del azar

| Sistema | Diseño |
|---|---|
| **Misiones de tutorial** (cadena de 16) | Lanzar, entrenar, comprar la kettlebell, mejorar Power, colocar 3 criaturas, llegar a 300, 400, 600, 800 y 1.000 m, etc. Cada una da Éter, Fuerza o lanzamientos con suerte garantizados |
| **Misiones diarias** (3 al día, reinicio a las 00:00 UTC) | Elegidas de un catálogo de 12 (lanzamientos, Perfects, combo, distancia, rareza, repeticiones, Éter). La recompensa crece con tu progreso |
| **Logros** (38) | Distancia, descubrimientos, rarezas, tamaños, mutaciones, fuerza, combo y santuario; y desde la revisión de progresión, entradas del bestiario (colección) y lanzamientos PERFECTOS (habilidad). **Recompensas garantizadas**: Éter, títulos, rastros y colores de cápsula |
| **Contador de garantía** (pity, transparente) | Epic garantizado como máximo cada 60 lanzamientos sin Epic o superior; Legendary cada 400. Visible en la ventana de probabilidades. **No incluye el Mítico** (se mantiene el objetivo de 2-3 h con la suerte) |
| **Personalización** | Rastros de cápsula (6 + el básico), colores de cápsula (7 + el básico) y títulos (10 + «Rookie»), todos **ganados** con logros, nunca comprados. Se ven en el lanzamiento y sobre la cabeza |
| **Competición amistosa** | Clasificación del servidor de «mejor lanzamiento de la sesión». Récord personal con aviso «NEW RECORD!». Aviso al servidor cuando alguien supera a otro o consigue un Legendary o mejor |

**Sin Robux ni segunda moneda en la v0.3.** La pregunta sigue abierta: decide tú cuándo y si se añaden.

## 5. Audio

Todo el audio es **original**, sintetizado por código (`tools/audio/compose.py`, numpy, sin muestras de terceros). Así la licencia es nuestra y apta para la explotación comercial.

- **Música** (bucles sin cortes; la cola de reverberación se envuelve al inicio):

  | Pista | Duración y tempo | Carácter |
  |---|---|---|
  | `lobby` | 32 compases, 112 BPM, Do mayor | Marimba, bajo, batería y melodía de flauta |
  | `gym` | 120 BPM | Batería contundente y bajo sintético |
  | `lab` | 100 BPM | Arpegios brillantes, «tecnológico» |
  | `sanctuary` | 90 BPM | Kalimba y pájaros, tranquilo |
  | `flight` | 140 BPM | Épica y acelerada; capas que entran por zona |
  | `reveal_build` | — | Pulso que sube durante el contador |
  | `legendary` / `mythic` / `anomaly` | — | Secuencias exclusivas |

- **Efectos** (en un único archivo atlas con mapa de tiempos, para subir menos archivos):
  - carga, lanzamiento, whoosh, portal, cruce de zona y aterrizaje en tierra o agua;
  - golpe del contador (12 tonos), sello de rareza ×7 y crecimiento de tamaño;
  - ruleta y golpe de mutación;
  - repetición Good o Perfect, combo, frenzy y flex;
  - moneda de Éter, compra, error y misión o logro;
  - apertura y cierre de UI, clic, hover y glitch.
- **Ambiente**:

  | Lugar | Sonidos |
  |---|---|
  | Lobby | brisa y pájaros |
  | Santuario | grillos y agua |
  | Portal | zumbido |

- **Mezcla**:
  - tres grupos (`Music`, `SFX`, `Ambience`) con volumen propio en Ajustes, guardado en el perfil;
  - fundido cruzado de 1,5 s al cambiar de zona;
  - **ducking**: al empezar el contador la música baja al 60 % en 0,3 s; en Legendary, Mythic y Anomaly se silencia del todo (0,05-0,2 s) y suena la secuencia exclusiva, que nunca se atenúa; al cerrar la revelación la música vuelve en 1,5 s.
- **Subida**: el script genera los archivos en `assets/audio/` y la tabla `AudioIds.luau`. Tú subes los archivos desde Studio (Asset Manager → Bulk Import, gratis) y pegas los IDs. Mientras falten, el juego usa los sonidos que incluye Roblox de serie.
