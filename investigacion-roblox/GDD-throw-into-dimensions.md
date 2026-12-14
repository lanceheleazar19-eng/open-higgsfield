# THROW INTO DIMENSIONS: Game Design Document v1.4

> **Estado:**
> - Dirección general aprobada (v1.0), con los cambios de la v1.1.
> - v1.2: presupuesto actual de 0 € y promoción orgánica.
> - **v1.3: estética definitiva VÓXEL** (decisión del propietario, §18.0). El estilo «Faceted Vinyl» de la v1.2 queda como referencia de concepto, color y composición.
> - **v1.4: tres instalaciones nuevas en el lobby: Training Zone, Creature Sanctuary y Capsule Lab** (§8). La economía se ha recalculado con un simulador nuevo (§4 y §10).
> - **Desarrollo iniciado (G1):** prototipo jugable 0.1.0 de Primordial Isle en `throw-into-dimensions/` (§19.0). Claude no genera imágenes de referencia.
> **Fecha:** 14 de diciembre de 2026 · **Autor del documento:** Claude Code (desarrollador principal) · **Aprueba:** el propietario y director del proyecto · **Dirección de arte:** ChatGPT
> **Documentos relacionados:** `INFORME.md` (mercado y 24 competidores), `INFORME-2-tres-conceptos.md` (estudio de los tres conceptos) y **`RECURSOS-VISUALES-chatgpt.md`** (lista definitiva de imágenes para ChatGPT).
>
> **Cambios de la v1.1 (decididos por el propietario):**
> - 3 dimensiones en el prototipo interno y **6 en el lanzamiento público**; se añaden Pharaoh's Curse, Olympus Heights y Starfall Void.
> - **65 criaturas originales** (60 y 5 Anomalías).
> - **Inglés como idioma principal y español completo** desde el lanzamiento, con un sistema de localización centralizado (§13.4).
> - Nombre, logo y marca en inglés.
> - ChatGPT genera **todas** las referencias visuales.
> - Economía recalculada para 6 dimensiones (§3.5 y §10); plan y alcance actualizados (§19 y §20).
>
> **Cambios de la v1.2 (decididos por el propietario):**
> - Estilo **híbrido de *low-poly* y vinilo**: análisis de la ronda A, biblia de estilo y técnicas de reproducción en Roblox (§18).
> - **Prueba de Conversión 3D** (cápsula, Chomplet y Aurelion) antes de producir las 65 criaturas (§18.7).
> - **Presupuesto actual: 0 €**, solo con herramientas gratuitas (§22).
> - Plan de diciembre para llegar a un prototipo jugable (§19).
> - Promoción **orgánica** en TikTok y Shorts, primero en inglés (§21).
> - L1 y L2 aprobadas.
>
> **Cambios de la v1.3 (decididos por el propietario):**
> - **Estilo vóxel definitivo**, siguiendo los tres vídeos de referencia y las imágenes vóxel de ChatGPT. Las imágenes *low-poly* y de vinilo solo sirven para conceptos, colores, distribución de mapas y composición (§18.0).
> - **G1 concedido:** empieza el desarrollo por Primordial Isle, su mapa, sus 10 criaturas y el ciclo completo de lanzamiento y descubrimiento (§19.0).
> - Referencias visuales organizadas por categorías en `referencias-visuales/` con su `INDEX.md`.
> - La PC3D se simplifica: en vóxel, la conversión es directa (§18.0.4).
>
> **Cambios de la v1.4 (pedidos por el propietario tras jugar a uno de los juegos de referencia):**
> - **Training Zone** (§8.1):
>   - barra de dominadas y 6 equipos más, uno por dimensión;
>   - estadística de **Fuerza** visible;
>   - repeticiones rítmicas con Bombeo;
>   - entrenamiento pasivo en cada lanzamiento, para que no sea obligatorio.
> - **Creature Sanctuary** (§8.2): sustituye a la Estación. Parcela propia con criaturas vivas en 3D, Éter fuera de línea con tope, ampliaciones, decoración y visitas.
> - **Capsule Lab** (§8.3): 6 niveles de cápsula con Éter y tres mejoras (Potencia, Alcance y Estabilidad), vista previa y animación de equipamiento.
> - **Sin duplicados:**
>   - el **Motor se elimina**: la distancia sale solo de la Fuerza;
>   - el Sintonizador pasa a ser la **Potencia** de la cápsula;
>   - el Estabilizador pasa a ser la **Estabilidad**;
>   - los expositores pasan a ser los **huecos del santuario**;
>   - el **Alcance** (nuevo) limita la Sobrecarga.
> - Nuevo simulador de economía (`throw-into-dimensions/tools/economy/sim.py`): los hitos de la §4 se mantienen y el primer Mítico se retrasa (§4).

## Leyenda de fiabilidad

| Marca | Significado |
|---|---|
| ✅ | Verificado en una fuente oficial (Roblox Docs, DevForum oficial o Newsroom) o visto directamente en los vídeos |
| 🟡 | Dato de terceros (trackers o guías). Puede no coincidir entre fuentes |
| 🔶 | Estimación o decisión de diseño mía. **No es un dato.** Hay que validarla con el *playtest* o el simulador |

**Sobre los números de economía:** las cifras de ritmo (por ejemplo, «D2 a los ~30 min») salen de una **simulación Monte Carlo propia** (40 jugadores virtuales, lanzamiento cada 10 s). Es una herramienta de análisis, no código del juego 🔶. Sirve para que las curvas tengan sentido en el papel; los valores definitivos se ajustarán con jugadores reales.

---

## 0. Resumen ejecutivo

**Qué es:** lanzas una **cápsula dimensional** con una barra de potencia y precisión. La cámara la persigue a través de **portales entre mundos** y, donde aterriza, un **descifrado de señal** cinematográfico revela la criatura que has capturado, con su rareza, su tamaño exacto en metros y su mutación. La criatura va a vivir a tu **Creature Sanctuary**, donde genera Éter (también, con límites, mientras no juegas), cuenta para el **Bestiario** y se puede visitar.
En el lobby, la **Training Zone** aumenta tu **Fuerza**, que decide la distancia, y el **Capsule Lab** fabrica y mejora tus cápsulas: Potencia (suerte), Alcance (Sobrecarga) y Estabilidad (franja Perfecto). Todo se consigue jugando y nada de esto se vende (§8 y §11).

**Por qué puede funcionar** 🔶:
1. Usa una fórmula validada por el mercado: TFFA tiene un pico de ~2,4 M de jugadores simultáneos 🟡 y Snipe For Animals llegó a ~164-860 K 🟡.
2. Le añade tres cosas que la competencia directa no tiene:
   - **mundos completos** en lugar de franjas de color;
   - **ancla y sobrecarga**, para que ningún mundo quede obsoleto;
   - **cero suerte de pago**, explicada abiertamente como argumento de confianza.
3. Encaja con el algoritmo de Roblox, que desde junio de 2026 premia la **retención a 28 días** ✅, gracias a la colección con sentido (bestiario, récords, base y primeros descubrimientos mundiales). Con 6 dimensiones, un jugador de 1 h al día tarda **unas 5 semanas** en llegar a la última 🔶, justo la ventana que mide Roblox.

### Alcance aprobado por el propietario (v1.1)

| | Prototipo interno | Lanzamiento público |
|---|---|---|
| Dimensiones | 3: Primordial Isle, Buccaneer Seas y Dragonhold | **6:** las 3 anteriores más **Pharaoh's Curse**, **Olympus Heights** y **Starfall Void** |
| Criaturas | 30 y 3 Anomalías | **60 y 5 Anomalías = 65 criaturas originales**, sin contar tamaños ni mutaciones |
| Idiomas | Inglés y español desde el primer día (sistema centralizado) | **Inglés (principal y por defecto) y español completo**; preparado para añadir más |
| Arte | ChatGPT genera **todas** las referencias visuales originales; Claude las implementa | — |
| Plazo 🔶 | Greybox jugable a finales de diciembre de 2026; prototipo de 3 dimensiones hacia febrero | **Finales de marzo-mediados de abril de 2027** (§19) |
| Presupuesto | **0 €** (solo herramientas gratuitas) | Se decidirá según las necesidades reales cuando haya presupuesto (§22) |
| Futuras actualizaciones | — | Neon Grid, Toxic Fallout Fields, Glacier Realm (evento) y dimensiones nuevas por diseñar |

**Terminología:** en este documento, **«MVP» = el lanzamiento público** (6 dimensiones). El «prototipo interno» es el hito previo de 3 dimensiones (§20).

**Siguiente puerta:** la **revisión visual en Roblox Studio** del prototipo 0.1.0 (capturas y vídeos del propietario, revisados por ChatGPT). Hasta aprobarla no se modelan en serie las criaturas de las demás dimensiones (§18.0.4).

### Estado de las decisiones (v1.3)

| # | Decisión | Estado |
|---|---|---|
| D1 | Ancla + Sobrecarga | ✅ Aprobada |
| D2 | 3 dimensiones en el prototipo y 6 en el lanzamiento | ✅ Aprobada (§5) |
| D3 | 5 Anomalías transversales | ✅ Aprobada (§6.6) |
| D4 | Renombrar dimensiones (con **Pharaoh's Curse**) | ✅ Aprobada |
| D5 | Mutaciones propias | ✅ Aprobada |
| D6 | Sin intercambio en el lanzamiento | ✅ Aprobada |
| D7 | Estilo artístico | ✅ **Vóxel definitivo (v1.3, §18.0).** Criaturas cúbicas como en los vídeos de referencia; el *low-poly* y el vinilo solo como referencia de concepto, color y composición |
| D8 | Nombre, logo y marca en inglés: «Throw into Dimensions!» | ✅ Aprobada (el subtítulo «RIFT» sigue siendo opcional) |
| D9 | No vender Éter; sin suerte de pago ni *pay-to-win* | ✅ Aprobada |
| D10 | Repositorio privado solo para el juego | ✅ Aprobada (se crea al empezar a programar) |
| D11 | Rewarded Video para el Éter de vuelo | ⏳ Pendiente (no bloquea; se decide antes de la Fase 4) |
| L1 | Nombres propios de criaturas y dimensiones en inglés | ✅ **Aprobada** (§13.4) |
| L2 | Español neutro | ✅ **Aprobada** (§13.4) |
| S1 | Plan B: lanzar con 4 dimensiones si las 4-6 se retrasan más de 2 semanas | ⏳ Pendiente (no bloquea) |
| **B0** | **Presupuesto actual: 0 €.** Solo herramientas y recursos gratuitos, sin publicidad y sin comprar modelos, animaciones, sonidos ni plugins. Cuando haya presupuesto, se decidirá en qué invertir según las necesidades reales (§22) | ✅ **Nueva condición del propietario** |
| **P1** | **Promoción orgánica** en TikTok y YouTube Shorts, primero en inglés (§21) | ✅ **Nueva condición del propietario** |
| **G1** | **Permiso para programar** | ✅ **Concedido (v1.3).** Prototipo 0.1.0 de Primordial Isle en marcha (§19.0) |
| **I1** | **Training Zone, Creature Sanctuary y Capsule Lab** (§8) | ✅ **Pedido por el propietario (v1.4)** |
| D12 | La Fuerza sustituye al Motor, con `AlcanceMáx = 2,5 × √Fuerza` (§8.1.1) | ⏳ Propuesta, pendiente de tu visto bueno |
| D13 | Sintonizador y Estabilizador pasan a la cápsula (Potencia y Estabilidad) y se añade el Alcance (§8.3) | ⏳ Propuesta, pendiente de tu visto bueno |
| D14 | Éter fuera de línea: 25 % de la producción, tope de 2 h ampliable a 8 h con el Silo (§8.2.2) | ⏳ Propuesta, pendiente de tu visto bueno |
| D15 | Ritmo del primer Mítico: mediana de ~4 h (antes ~2 h). Si se prefiere antes, se sube la Potencia por nivel (§4) | ⏳ Pendiente (no bloquea) |
| L3 | Nombres de instalaciones, equipos y cápsulas en inglés como nombres propios (como L1); estadísticas y textos traducidos (§13.4) | ⏳ Propuesta, pendiente de tu visto bueno |

## 1. Visión, pilares y público

**Frase de venta (EN):** *«Throw your capsule through the dimensions. Discover what's waiting on the other side.»*
**Frase de venta (ES):** «Lanza tu cápsula a través de las dimensiones y descubre qué te espera al otro lado».

### Pilares de diseño (todo lo que no sirva a un pilar, se corta)

1. **Cada lanzamiento es un pequeño tráiler.** Un viaje con cámara de cine, portales e identidad audiovisual propia en cada mundo.
2. **La revelación es el producto.** Suspense escalonado y honesto, con una probabilidad real, exacta y visible.
3. **Coleccionar tiene sentido.** Bestiario, récords en metros, sets, la base exhibible y «Descubierto por primera vez por…».
4. **Justo y transparente.** No se vende suerte, las probabilidades están publicadas y lo que se compra se conoce antes de pagar.
5. **Hecho para compartir.** Modo cine, captura de clips y momentos «1 en 75 millones».

**Público objetivo 🔶:** jugadores de Roblox de 9 a 16 años, con mayoría en móvil. Mercados principales: EE. UU., Latinoamérica, España, Brasil y Filipinas, según la audiencia que mostraron los TikTok del primer informe 🟡.
**Idiomas:** **inglés** (principal y por defecto) y **español completo** desde el lanzamiento, con detección automática y selector en Ajustes. Un sistema centralizado permite añadir más idiomas, con el portugués de Brasil como candidato. Detalle en el §13.4.

---

## 2. Revisión crítica de tu propuesta (lo que cambio y por qué)

Me pediste que fuera crítico. Estos son los puntos de la propuesta original que, tal como estaban, **harían daño al juego**, y la alternativa que propongo.

### 2.1 «Más lejos = más dimensiones» deja obsoletos los mundos anteriores ❌ → Ancla + Sobrecarga ✔️
- **Problema:** si lo mejor siempre está más lejos, Primordial Isle deja de importar a la media hora. Es justo el diseño de TFFA ✅ (zonas lineales). Con 10 mundos, el 90 % del arte que pagamos con tiempo de desarrollo se vería unos minutos y se olvidaría.
- **Alternativa:**
  - **Ancla dimensional.** El jugador elige su **destino** entre las dimensiones desbloqueadas, y la cápsula siempre atraviesa en vuelo los mundos anteriores.
  - **Sobrecarga.** Si tu motor es más potente de lo que necesita esa dimensión, la distancia sobrante se convierte en **suerte extra allí**.
  - **Efecto:** volver a un mundo antiguo con un motor de nivel alto completa su bestiario, sus tamaños y sus mutaciones muy rápido. Todo el contenido sigue siendo útil y el jugador siempre tiene una decisión que tomar: ¿más dinero en el mundo nuevo o completar colecciones en el antiguo?

### 2.2 Diez dimensiones de salida es inviable ❌ → 3 en el prototipo y 6 en el lanzamiento ✔️ (decisión del propietario)
- **v1.0 proponía 3 dimensiones en el lanzamiento.** El propietario ha decidido **3 para el prototipo interno y 6 para el lanzamiento público**. Es un buen punto medio:
  - el prototipo valida la diversión con poco contenido;
  - el lanzamiento llega con **mucho más contenido** que la competencia directa en su estreno, lo que encaja con la retención a 28 días.
- **Coste de la decisión (para que conste):**
  - 30 criaturas y 3 dimensiones de entorno más, y unas **3-4 semanas** extra hasta el lanzamiento público.
  - Si la ola de tendencia «Throw…» se enfría, llegamos más tarde. Por eso propongo el plan B **S1** (§19).
- **Las otras 4 propuestas de v1.0** (Neon Grid, Toxic Fallout Fields, Glacier Realm y la Desconocida, ahora Anomalías) y las dimensiones nuevas que diseñemos forman el **calendario de actualizaciones**. *Throw Lucky Blocks for Brainrots* demostró que un juego sin contenido nuevo muere en semanas 🟡.

### 2.3 La «Dimensión Desconocida» como mundo ❌ → 5 Anomalías transversales ✔️
- Un mundo «secreto» al final de la cola lo vería solo el 1 % de los jugadores.
- **Alternativa:** las **5 Anomalías** pueden aparecer en **cualquier** dimensión con una probabilidad fija y pública (§6.6). Así cualquier jugador, incluso en su primer minuto, *puede* encontrar un secreto, y eso es lo que genera clips («mi primer lanzamiento y me sale ESTO»).
- **Identidad separada de Starfall Void:**
  - **Starfall** es belleza cósmica: estrellas, nebulosas y colores cálidos.
  - **La Grieta** es la realidad rota: estática, *glitch*, negro y rojo-magenta.

### 2.4 Solapamientos y riesgos de nombre ❌ → renombrar ✔️ (§5.3)
- «Nuclear Wasteland» ya es el nombre de una zona de TFFA 🟡.
- «Frozen Kingdom» evoca a Disney.
- «Jurassic» evoca Jurassic Park.
- Medieval y Olimpo comparten grifos; el Vacío Cósmico y la Desconocida se pisan entre sí.

### 2.5 La barra como única habilidad es poco profunda ❌ → habilidad = tamaño y racha ✔️
- En TFFA, la habilidad apenas importa ✅ (solo la barra) y la potencia se consigue con un *grind* repetitivo de dominadas 🟡.
- **Alternativa:**
  - El **Perfecto** mejora la **probabilidad de tamaño** y alimenta una **racha** (hasta suerte ×1,25).
  - El motor se mejora con Éter, **sin minijuego de grind**.
  - La habilidad **premia, pero no bloquea**: en la simulación, el ritmo de progresión casi no cambia entre un jugador con un 15 % de Perfectos y otro con un 70 % 🔶. Así los niños más pequeños no se quedan atrás.

### 2.6 Física real para la cápsula ❌ → vuelo determinista ✔️
- Una cápsula con física real de Roblox a 30 km de distancia provoca errores de coma flotante, desincronización y *exploits*.
- **Alternativa:** el **servidor calcula el resultado** y el cliente **anima una trayectoria** con un escenario que se desplaza («cinta de correr», §17.4). Se ve igual o mejor y no se puede trucar.

### 2.7 Cosas de la competencia que NO copiaremos
- El texto de interfaz típico de TFFA («GODLY LUCK», «IMPOSSIBLE!!!») y su revelación de ahorcado (letras que aparecen una a una). La nuestra es un **descifrado de glifos** propios de cada dimensión (§12.5).
- Las mutaciones «Gold/Diamond/Rainbow/Dark Matter» de *Throw An Egg Into Space* 🟡 (§6.4).
- Los packs de suerte o potencia de pago (TFFA: +3 de suerte por 11 R$ hasta +60 por 199 R$ 🟡).
- Las franjas de color planas como «zonas». Nuestras zonas son **lugares** dentro de cada mundo.

---

## 3. Mecánica definitiva

### 3.1 Bucle principal (unos 10 s por ciclo)

```
[1] Elegir destino (ancla) → [2] Cargar y soltar (barra) → [3] Vuelo cinematográfico entre portales
        ↑                                                                    ↓
[6] Mejorar: Fuerza (Training Zone), cápsula (Capsule Lab), huecos del santuario, llaves ← [5] La criatura va al Sanctuary ← [4] Aterrizaje + REVELACIÓN
```

**Bucle secundario (opcional, v1.4):** cuando la barra de **Bombeo** se llena (unos 20 lanzamientos o unos 10 minutos), el HUD sugiere una **ráfaga de 20-30 s** en la Training Zone. Después se vuelve a lanzar (§8.1.2).

| Fase | Duración | Qué hace el jugador | Qué se siente |
|---|---|---|---|
| Carga | 1-2 s | Mantiene pulsado y suelta | Tensión y habilidad |
| Vuelo | 3-7 s (más lejos = más largo) | Mira (y en una fase posterior puede tocar el «Impulso de portal», §3.4) | Viaje y espectáculo |
| Aterrizaje | 0,5 s | — | Impacto |
| Revelación | 1,2 s (Común) a 12 s (Anomalía) | Mira; puede pulsar para acelerar | Suspense y recompensa |
| Decisión | 1-2 s | La criatura va al santuario (automático) o a la Contención; se puede Liberar | Propiedad |

### 3.2 La barra de potencia y precisión
- **Potencia:** una aguja recorre la barra de 0 a 100 % y vuelve («ping-pong»), a unas 1,1 vueltas por segundo 🔶.
- **Precisión:** en cada lanzamiento aparece una **franja dorada** en una posición aleatoria entre el 70 y el 95 %. Su anchura base es el 6 % de la barra y la **Estabilidad** de la cápsula la amplía hasta el 14 % (§8.3).
- **Fórmula de distancia** 🔶 (v1.4): `distancia = AlcanceMáx × (0,55 + 0,45 × potencia) × (1,08 si Perfecto)`, con `AlcanceMáx = 2,5 × √Fuerza` metros (§8.1.1). Sustituye a `MotorMax`.
  - Un Perfecto en la franja (por ejemplo, al 85 %) ≈ la misma distancia que el 100 % de potencia, **más** sus bonus. Por eso siempre conviene buscar la franja: no es un dilema confuso.
- **Perfecto** da tres cosas:
  1. +8 % de distancia.
  2. Probabilidad de tamaño ×1,5.
  3. +1 a la racha. Cada Perfecto seguido suma ×1,05 de suerte, hasta 5 (×1,25), y la racha se pierde al fallar.
- **Respuesta al jugador:** la franja «late» y, en mando, hay una vibración cuando la aguja entra. En un Perfecto suena un acorde propio y aparece un anillo de luz en la mano del avatar.
- **Controles:**

| Plataforma | Cargar/soltar | Extra |
|---|---|---|
| PC | Mantener **clic izquierdo** o **Espacio** | Q/E para cambiar el ancla; R para repetir el último ancla |
| Móvil/tableta | Botón grande **LANZAR** abajo a la derecha (mantener y soltar) | Gestos mínimos; todo se hace con un pulgar |
| Mando | Mantener **RT/R2** | LB/RB para el ancla; vibración en la franja |

### 3.3 Lanzamiento automático (gratis, no se vende)
- **Desbloqueo:** al llegar a la segunda dimensión, o tras 150 lanzamientos.
- **Cómo funciona:** lanza con una potencia aleatoria del 60-90 % y **nunca** consigue Perfecto ni racha. Jugar a mano siempre es mejor, pero quien quiera descansar puede hacerlo.
- **Por qué no lo vendemos:** en el género, el «auto» es un pase de pago habitual. Venderlo sería vender progreso.

### 3.4 Vuelo
- El avatar hace un lanzamiento exagerado (preparación, giro y suelta) y la cápsula sale disparada.
- La cámara la persigue: arranca alejada, se acerca y, en los portales, hace un barrido lateral.
- La cápsula atraviesa cada dimensión anterior al destino en un **montaje rápido** de 1-1,5 s por mundo, con portal, cambio de cielo y un sonido distintivo.
- **Dentro de la dimensión de destino**, la cámara aminora la velocidad y se ven las **5 zonas** del mundo pasar por debajo. La distancia alcanzada marca la zona de aterrizaje.
- **Barrera:** si la cápsula llega al final de la última dimensión desbloqueada, **choca contra la Barrera** del siguiente mundo. La Barrera se agrieta, se entrevé el mundo siguiente durante medio segundo y la cápsula rebota al Núcleo con Sobrecarga. Es el **anuncio visual** de lo que viene, y motiva a comprar la llave.
- **«Impulso de portal»** (experimento de la Fase 1; **no** forma parte del MVP salvo que el *playtest* lo pida). Al cruzar un portal aparece un anillo que se cierra; tocarlo en el momento justo da +5 % de distancia. Sirve para que el vuelo no sea pasivo. Si molesta o confunde, se elimina.

### 3.5 Zonas, distancia y sobrecarga

Cada dimensión es un tramo de distancia con 5 zonas iguales:

| Zona | Nombre (ej. Primordial Isle) | Suerte de zona |
|---|---|---|
| 1 | Amber Beach | ×1 |
| 2 | Fern Jungle | ×1,5 |
| 3 | Steam River | ×2,5 |
| 4 | Volcano Slopes | ×4 |
| 5 | **Núcleo**: Origin Crater | ×6 |

| Dimensión | Tramo (metros) 🔶 | Multiplicador de ingreso 🔶 | Llave 🔶 (requiere haber llegado a su Barrera) | En el prototipo |
|---|---|---|---|---|
| D1 Primordial Isle | 0 – 1.000 | ×1 | — | ✅ |
| D2 Buccaneer Seas | 1.000 – 6.000 | ×15 | 100 K Éter | ✅ |
| D3 Dragonhold | 6.000 – 36.000 | ×200 | 60 M | ✅ |
| D4 Pharaoh's Curse | 36.000 – 216.000 | ×3.000 | 5 B (5.000 millones) | — |
| D5 Olympus Heights | 216.000 – 1.296.000 | ×50.000 | 100 B | — |
| D6 Starfall Void | 1.296.000 – 7.776.000 | ×800.000 | 6 T (6 billones) | — |

**Orden de las dimensiones (por qué este):**
1. Las tres primeras siguen una escalada de poder: dinosaurios, monstruos marinos y dragones.
2. **Pharaoh's Curse** abre la segunda mitad con terror suave y un cambio de paleta fuerte (arena y oro).
3. **Olympus Heights** es el clímax mitológico, la «tierra de los dioses».
4. **Starfall Void** es el final cósmico: lo más lejos que se puede lanzar.

**Sobrecarga:** si la distancia supera el final de la dimensión de destino, se aterriza en el Núcleo con `Sobrecarga = min(TopeAlcance, 1 + log2(distancia / fin_de_la_dimensión))`. El tope lo pone el **Alcance** de la cápsula: va de ×1,5 a ×5 (§8.3) 🔶.

### 3.6 Suerte total (fórmula pública, visible en el juego)

`Suerte = Zona × Potencia (cápsula) × Sobrecarga × Racha × Evento`, con un **tope de ×50** en el MVP 🔶.

El panel «ℹ Probabilidades» muestra **siempre** el valor actual y la tabla resultante (§7).

### 3.7 Los primeros 10 minutos (FTUE)

| Tiempo | Qué pasa | Objetivo |
|---|---|---|
| 0:00 | Aparece en su plataforma, frente a su **Creature Sanctuary** (vacío, con 6 huecos). Un NPC holográfico, **Dr. Vex** (original), dice una sola frase: «Mantén y suelta». Una flecha apunta al botón LANZAR | Jugar en menos de 10 s, sin texto largo |
| 0:10 | **Primer lanzamiento guiado:** la franja dorada es muy ancha y está garantizado un Perfecto. Revelación completa | Primer «wow» |
| 0:30 | **El primer lanzamiento siempre da un Raro** (Ptero-Pip), y **se dice abiertamente** en el tutorial («Tu primera señal está calibrada») | Enganche honesto: no es azar falso, es tutorial anunciado |
| 0:45 | La criatura sale de la cápsula, **entra andando en su santuario** y empieza a dar Éter/s | Entender la economía |
| ~2:00 | Dr. Vex señala la **Training Zone**: 10 dominadas guiadas en la Pull-up Bar. La Fuerza sube en el HUD y el Alcance máximo pasa de 250 m a más | Entender la Fuerza |
| 1:00-3:00 | Lanzamientos libres; aparece la primera criatura Grande | Variedad |
| ~3:00 | **Capsule Lab:** primera mejora de Estabilidad o de Potencia (está iluminada); vista previa de la Tide Runner, que «se desbloquea en Buccaneer Seas» | Bucle de mejora y meta visible |
| ~6:00 | Compra el Bone Kettlebell con Éter | El equipo acelera la Fuerza |
| ~4:00 | Llega a la zona 3 y «suerte ×2,5» se ve en la barra | Entender la zona |
| 5-8 min | Primer Épico probable (la simulación da un mediana de ~7 min) | Pico de emoción |
| ~8 min | Se abre el Bestiario: «Has descubierto 6/10 en Primordial Isle» | Objetivo de colección |
| ~10 min | Primer choque con la **Barrera** de Buccaneer Seas (se ve el mar al otro lado) | Promesa del siguiente mundo |
| ~29 min | Desbloquea la segunda dimensión (mediana de la simulación) | Primera gran meta |

---

## 4. Ritmo objetivo de la progresión (simulación 🔶)

> **v1.4:** la tabla de abajo es la nueva simulación, con Training Zone, Capsule Lab y Sanctuary. La de la v1.1 queda reemplazada.

Datos de la simulación v1.4 (`throw-into-dimensions/tools/economy/sim.py`, con 40 jugadores virtuales):
- **Jugador virtual:** un lanzamiento cada 10 s y entre un 15 y un 70 % de Perfectos (más con Estabilidad).
- **Dos perfiles:**
  - **«Entrena»:** hace una ráfaga cuando el Bombeo está lleno. Pasa en el gimnasio el **12 % del tiempo**.
  - **«No entrena nunca»:** solo gana Fuerza por los lanzamientos.
- **Compras:** voraces, ahorrando para la llave al llegar a la Barrera.
- **No incluye** las ganancias fuera de línea ni los Me gusta: las sesiones son seguidas.

| Hito | Entrena (mediana) | No entrena nunca | Objetivo de diseño |
|---|---|---|---|
| Primer Épico | ~7 min | ~6 min | < 10 min |
| Primer Legendario | ~26 min | ~40 min | 15-30 min |
| Desbloquear D2 Buccaneer Seas | ~30 min | ~37 min | 25-35 min |
| Desbloquear D3 Dragonhold | ~2,5 h | ~3,2 h | 2,5-3,5 h |
| Primer Mítico | ~4,3 h (lo consigue el 48 % en 4 h) | ~5,7 h | Un acontecimiento, no rutina (ver D15) |
| Desbloquear D4 Pharaoh's Curse | ~7,4 h | ~9,3 h | 7-9 h |
| Desbloquear D5 Olympus Heights | ~14,2 h | ~18,1 h | 15-20 h |
| Desbloquear D6 Starfall Void | ~32,4 h | ~43,8 h | 30-40 h |

**Lecturas de la v1.4:**
- **Entrenar es recomendable, no obligatorio:** quien no entra nunca al gimnasio llega a cada dimensión entre un 23 y un 35 % más tarde, pero llega.
- **El primer Mítico llega más tarde que en la v1.1** (mediana de ~4,3 h frente a ~2 h). Ahora la suerte depende de los topes de la cápsula.
  - Si se prefiere antes, se sube la Potencia por nivel: con +0,15 por nivel salió ~3,7 h (D15).
  - Es un número muy variable: con pocas tiradas raras, cada jugador virtual cuenta mucho.
- Estos números son una **estimación del diseño** 🔶, que se ajustará con jugadores reales.

<details><summary>Simulación v1.1 (histórico)</summary>

Datos de la simulación v1.1:
- **Partidas:** 6 dimensiones; 20 jugadores virtuales para los hitos iniciales y 8 para los largos.
- **Jugador virtual:** un lanzamiento cada 10 s y entre un 15 y un 70 % de Perfectos.
- **Economía:** compra voraz de mejoras con las curvas de la §10.

| Hito | Mediana simulada | Objetivo de diseño |
|---|---|---|
| Primer Épico | ~7-8 min | < 10 min |
| Primer Legendario | ~20 min | 15-30 min |
| Desbloquear D2 Buccaneer Seas | ~30 min | 25-35 min |
| Desbloquear D3 Dragonhold | ~2,7 h | 2,5-3,5 h |
| Primer Mítico | ~2 h (lo consigue el 70-85 % en 4 h) | Un acontecimiento, no rutina |
| Desbloquear D4 Pharaoh's Curse | ~8 h | 7-9 h |
| Desbloquear D5 Olympus Heights | ~15 h | 15-20 h |
| Desbloquear D6 Starfall Void | ~34 h | 30-40 h |
| Bestiario al 100 % (60 criaturas, sin Anomalías) | ~60-100 h (estimado) | Cola larga: tamaños, mutaciones, récords y Anomalías |

**Lecturas:**
- **La habilidad apenas cambia la velocidad.** Con un 15 % de Perfectos, la D2 llega a los 32 min; con un 70 %, a los 31. Es intencionado: la habilidad se nota en **tamaños, rachas y récords**, que es lo que se presume en TikTok.
- **El prototipo de 3 dimensiones usa las mismas curvas.** Un probador llega a Dragonhold en una sesión larga (~2,7 h) y puede valorar los tres mundos.
- **Con 1 h de juego al día**, la D6 llega hacia el día 30-35. Encaja con la retención a 28 días que mide Roblox ✅.

</details>

## 5. Dimensiones: prototipo, lanzamiento y actualizaciones

### 5.1 Plan aprobado

| Orden | Dimensión (nombre oficial EN) | Traducción descriptiva (solo referencia; L1 aprobada: en el juego se usa el nombre en inglés) | Prototipo | Lanzamiento | Temática |
|---|---|---|---|---|---|
| D1 | **Primordial Isle** | Isla Primordial | ✅ | ✅ | Dinosaurios y prehistoria |
| D2 | **Buccaneer Seas** | Mares Corsarios | ✅ | ✅ | Piratas y monstruos marinos |
| D3 | **Dragonhold** | Reino de los Dragones | ✅ | ✅ | Fantasía medieval y dragones |
| D4 | **Pharaoh's Curse** | La Maldición del Faraón | — | ✅ | Antiguo Egipto con terror suave |
| D5 | **Olympus Heights** | Cumbres del Olimpo | — | ✅ | Mitología griega |
| D6 | **Starfall Void** | Vacío Estelar | — | ✅ | Cosmos |
| Transversal | **The Rift** (Anomalías) | La Grieta | 3 Anomalías | 5 Anomalías | Realidad rota (*glitch*) |

### 5.2 Calendario de actualizaciones tras el lanzamiento 🔶

| Actualización | Contenido | Nota |
|---|---|---|
| +2-3 semanas | **Neon Grid** (mundo ciberdigital) | Barato de producir (geometría con brillo) |
| +5-6 semanas | **Toxic Fallout Fields** (el «Nuclear Wasteland» renombrado) | El nombre evita la zona homónima de TFFA 🟡 |
| Invierno de 2027 | **Glacier Realm** (evento de temporada) | Era el «Frozen Kingdom» de v1.0 |
| Cada 2-3 semanas | Dimensiones nuevas por diseñar (candidatas: islas de faroles espirituales, cielo de relojería, selva de cristal) y eventos | Se decidirá con los datos del lanzamiento |

### 5.3 Reglas de nombres
- **Nombres oficiales en inglés.** Siguen la decisión de marca en inglés y la recomendación L1 (§13.4).
- **Se evitan los nombres de franquicias:**
  - «Primordial» en lugar de «Jurassic»;
  - «Glacier» en lugar de «Frozen»;
  - «Toxic Fallout Fields» en lugar de «Nuclear Wasteland», que ya es una zona de TFFA.
- **Comprobación antes de cerrarlos:** buscaré cada nombre en Roblox y en internet antes de la producción.

### 5.4 Identidad audiovisual de las 6 dimensiones

| | Primordial Isle | Buccaneer Seas | Dragonhold |
|---|---|---|---|
| Paleta | Verde helecho, naranja lava, ámbar | Turquesa, arena blanca, oro y madera | Púrpura nocturno, piedra gris, fuego y oro |
| Hora/clima | Amanecer cálido con neblina | Mediodía brillante; tormenta en el Núcleo | Anochecer con lunas dobles |
| Zonas | Amber Beach → Fern Jungle → Steam River → Volcano Slopes → **Origin Crater** | Coral Reef → Treasure Cove → Shipwreck Graveyard → Fog Sea → **Eye of the Maelstrom** | Village → Castle Walls → Thorn Forest → Fire Towers → **Dragon Throne** |
| Portal | Anillo de piedra con fósiles y lava | Timón gigante de coral que gira | Arco de castillo con runas encendidas |
| Partícula firma | Esporas y ceniza | Espuma y burbujas | Brasas y pétalos de hechizo |
| Música (original) | Tambores tribales y marimba | Acordeón, violín y saloma | Coro y metales épicos «de juguete» |
| Glifos | Huellas y marcas rupestres | Símbolos de mapa y nudos | Runas de escudo |
| Iluminación | Atmosphere densa y cálida, Bloom medio | Atmosphere limpia, sol fuerte | ColorCorrection fría, Bloom alto en el fuego |

| | Pharaoh's Curse | Olympus Heights | Starfall Void |
|---|---|---|---|
| Paleta | Arena dorada, lapislázuli, turquesa, negro y verde «maldición» | Mármol blanco, azul cielo, oro y verde oliva | Índigo profundo, violeta, magenta y oro estelar |
| Hora/clima | Atardecer abrasador; en el Núcleo, noche con antorchas | Mediodía sobre un mar de nubes; tormenta eléctrica en el Núcleo | Espacio, con islas de asteroides flotantes |
| Zonas | Oasis Gate → Dune Sea → Valley of Tombs → Sunken Temple → **Pharaoh's Sanctum** | Marble Stairs → Olive Groves → Cloud Agora → Temple of Storms → **Throne of Lightning** | Moon Dust → Comet Trail → Nebula Reef → Gravity Well → **Heart of the Galaxy** |
| Portal | Puerta de piedra de tumba con un escarabajo alado (sin símbolos religiosos reales) | Arco de mármol con columnas y laurel | Anillo de estrellas en órbita |
| Partícula firma | Arena, polvo dorado y volutas verdes de maldición | Plumas, hojas de laurel y chispas de rayo | Polvo estelar y estelas de cometa |
| Música (original) | Percusión e instrumentos de cuerda de inspiración oriental, con tensión | Arpa y metales heroicos | Sintetizadores de fondo, coro y caja de música |
| Glifos | Pictogramas **inventados**, de inspiración egipcia (no jeroglíficos reales, para no escribir algo sin querer) | Letras de inspiración griega | Constelaciones de puntos unidos |
| Iluminación | Neblina cálida y alto contraste; en el Núcleo, luces de antorcha | Bloom alto y nubes suaves | Fondo oscuro con todo emisivo |

## 6. Criaturas

### 6.1 Reglas de diseño de las criaturas
- **Silueta reconocible en negro** a 64 px: es la prueba que debe superar cada diseño de ChatGPT.
- Una **personalidad en una palabra** por criatura (glotona, tímida, orgullosa…) que dirige su animación y su sonido.
- Estética «**juguete coleccionable**»: proporciones *chibi* en Común/Raro, y más imponentes y detalladas en Legendario/Mítico.
- **Originales.** Nada de Pokémon, Jurassic Park ni *How to Train Your Dragon*. Inspiración en animales reales y mitología de dominio público.

### 6.2 Rarezas

| Rareza (ES/EN) | Color | Forma del icono (para daltonismo) | Probabilidad base 🔶 | Ingreso base (Éter/s) |
|---|---|---|---|---|
| Común / Common | Gris claro | ● círculo | 63,5 % | 1 |
| Poco común / Uncommon | Verde | ▲ triángulo | 31,8 % | 3 |
| Raro / Rare | Azul | ◆ rombo | 1 en 25 | 10 |
| Épico / Epic | Morado | ⬟ pentágono | 1 en 150 | 40 |
| Legendario / Legendary | Dorado | ★ estrella | 1 en 1.500 | 200 |
| Mítico / Mythic | Rosa-rojo con degradado | ✦ estrella de 8 puntas | 1 en 25.000 | 1.500 |
| **Anomalía** / Anomaly | Negro con borde roto | ⌀ glifo roto | 1 en 1.000.000 (fija) | 50.000 |

**Cómo se tira la rareza** (de la más rara a la más común, y lo explicamos así en el juego): primero Mítico con `Suerte / 25.000`; si falla, Legendario con `Suerte / 1.500`; luego Épico con `Suerte / 150` y Raro con `Suerte / 25`. Si todo falla, un tercio de las veces sale Poco común y el resto Común. La regla, en una frase: **«Tu suerte divide el "1 en N"»**.

| Suerte | Mítico | Legendario | Épico | Raro |
|---|---|---|---|---|
| ×1 | 1 en 25.000 | 1 en 1.500 | 1 en 150 | 1 en 25 |
| ×5 | 1 en 5.000 | 1 en 300 | 1 en 30 | 1 en 5 |
| ×10 | 1 en 2.500 | 1 en 150 | 1 en 15 | 1 en 2,5 |
| ×50 (tope) | 1 en 500 | 1 en 30 | 1 en 3 | el resto |

Dentro de cada rareza, todas las criaturas de esa dimensión tienen **la misma probabilidad**. Por ejemplo, en la Isla hay 2 Épicos, así que cada uno sale 1 en 300 con suerte ×1.

### 6.3 Tamaños (tirada independiente)

| Tamaño | Probabilidad 🔶 | Multiplicador de ingreso | Escala visual (rango continuo) |
|---|---|---|---|
| Normal | ~79,6 % | ×1 | 0,9 – 1,1 |
| Grande | 1 en 6 | ×1,5 | 1,3 – 1,7 |
| Enorme | 1 en 30 | ×2,5 | 2,0 – 2,8 |
| Gigante | 1 en 250 | ×5 | 3,2 – 4,5 |
| Colosal | 1 en 2.500 | ×12 | 5 – 7 |
| Titánico | 1 en 50.000 | ×40 | 8 – 12 |

- Un **Perfecto** multiplica estas probabilidades por 1,5.
- Cada ejemplar tiene una **altura exacta en metros** (altura base de la especie × escala aleatoria dentro del rango). Con ella hay **récords por especie** («El Volcanorex más grande del mundo: 48,3 m, de @usuario»).
- **En la base,** la escala se limita visualmente para que un dragón Titánico no tape el servidor. El tamaño real se ve en la revelación y en el «modo foto».

### 6.4 Mutaciones (tirada independiente; una por criatura en el MVP)

| Mutación (ES/EN) | Probabilidad 🔶 | Multiplicador | Efecto visual (barato y distintivo) |
|---|---|---|---|
| **Áurea** / Aureate | 1 en 40 | ×2 | Material metálico dorado con destellos (es la convención del género y el jugador la entiende al instante) |
| **Eco** / Echo | 1 en 120 | ×3 | 2-3 «copias fantasma» translúcidas que siguen sus movimientos con retardo. **Única** |
| **Invertida** / Inverted | 1 en 400 | ×5 | Paleta en negativo con contorno brillante y sonido al revés. **Única** |
| **Prisma** / Prism | 1 en 2.000 | ×10 | Degradado arcoíris animado (UIGradient o rotación de textura) |
| **Fractura** / Rift | 1 en 20.000 | ×25 | El cuerpo flota en trozos separados unidos por grietas de vacío, con partículas oscuras. **Firma del juego** |

Las mutaciones se aplican como un **cambio de material o paleta, un efecto o un script sobre el mismo modelo**: no hace falta modelar nada nuevo.

### 6.5 Fórmula de ingreso

`Éter/s = IngresoBase(rareza) × Tamaño × Mutación × Multiplicador de dimensión × (1 + bonus de investigación)`

Multiplicador de dimensión: D1 ×1 · D2 ×15 · D3 ×200 · D4 ×3.000 · D5 ×50.000 · D6 ×800.000 🔶 (§3.5).

**Probabilidad combinada visible en la revelación** (ejemplo real con suerte ×10):

> Volcanorex · Gigante · Prisma = (10/1.500) × (1/250) × (1/2.000) → **«1 en 75.000.000»**

Es un número enorme, ideal para TikTok, y **es verdad**: está calculado con las tablas publicadas.

### 6.6 Anomalías: el secreto transversal (*The Rift*)
- **Probabilidad:** antes de tirar la rareza se comprueba la Anomalía, **1 en 1.000.000** fija. **La suerte no la afecta.** Si sale, se elige **una de las 5 Anomalías con la misma probabilidad**, así que cada una es 1 en 5.000.000.
  - Si tienes el bestiario de esa dimensión completo, allí pasa a 1 en 250.000.
  - Durante una **Tormenta de la Grieta** (evento gratuito, §9.4) es 1 en 500.000.
- **Por qué es fija:** si la suerte la afectara, los veteranos la acabarían farmeando. Siendo fija, **cualquiera puede ser el afortunado**, y eso alimenta los clips de «mi primer lanzamiento».
- **Revelación propia:** la pantalla «falla», el HUD se desordena, el sonido se corta… y aparece.
- **Aviso global** en todos los servidores y en el idioma de cada jugador (§13.4), y nombre en el registro de **primeros descubrimientos**.
- **Las 5 Anomalías** (terror suave apto para todos los públicos; identidad «realidad rota», distinta de Starfall Void):

| # | Nombre | Concepto | En el prototipo |
|---|---|---|---|
| A1 | **The Watcher** | Ojo flotante rodeado de ojitos que parpadean a destiempo | ✅ |
| A2 | **Glitchmaw** | Su silueta cambia cada segundo entre formas de otras criaturas, con *glitch* de píxeles | ✅ |
| A3 | **Staticpuff** (era Voidpuff) | Bola de pelusa negra con estática de televisión dentro. Se cambia el cielo estrellado de v1.0 para no pisar a Starfall | ✅ |
| A4 | **Mirrormite** | Criatura de cristal que **copia los colores del avatar** de quien la encuentra (cada copia es única) | — |
| A5 | **Nullwing** | Pájaro que es un «hueco» en la realidad: silueta blanca plana con contorno que vibra y sin sombra | — |

### 6.7 Plantilla de lanzamiento (60 criaturas + 5 Anomalías = 65)

Reparto por dimensión: 2 Comunes, 2 Poco comunes, 2 Raras, 2 Épicas, 1 Legendaria y 1 Mítica.

Los nombres son **provisionales**. Antes de cerrarlos los buscaré uno por uno en Roblox y en internet, para evitar choques con marcas o juegos existentes. Según la recomendación L1, los nombres se mantienen en inglés en todos los idiomas, y la descripción y el lore se traducen.

**D1 Primordial Isle**

| ID | Rareza | Nombre | Concepto y personalidad | Arquetipo |
|---|---|---|---|---|
| C01 | Común | Chomplet | Mini raptor rechoncho; glotón | Bípedo |
| C02 | Común | Mossback | Anquilosaurio bebé con musgo; dormilón | Cuadrúpedo |
| C03 | Poco común | Pebblebeak | Ovirraptor que colecciona piedras; curioso | Bípedo |
| C04 | Poco común | Trikoko | Tricerátops con gola de coco; testarudo | Cuadrúpedo |
| C05 | Raro | Ptero-Pip | Pterosaurio cría; atolondrado | Volador |
| C06 | Raro | Spinosnap | Espinosaurio pescador; presumido | Bípedo |
| C07 | Épico | Thunderhorn | Ceratópsido con cresta eléctrica; protector | Cuadrúpedo |
| C08 | Épico | Prismaback | Estegosaurio con placas de cristal; tímido | Cuadrúpedo |
| C09 | Legendario | Volcanorex | Gran depredador de roca y lava; orgulloso | Bípedo grande |
| C10 | Mítico | Brontowhisper | Saurópodo colosal con auroras en el cuello; sereno | Cuadrúpedo grande |

**D2 Buccaneer Seas**

| ID | Rareza | Nombre | Concepto y personalidad | Arquetipo |
|---|---|---|---|---|
| C11 | Común | Barnacrab | Cangrejo cubierto de percebes; gruñón | Cuadrúpedo (lateral) |
| C12 | Común | Puffcannon | Pez globo que se infla como una bala de cañón; asustadizo | Flotante |
| C13 | Poco común | Gullbeard | Gaviota con «barba» de plumas; ladrona | Volador |
| C14 | Poco común | Sharkhook | Tiburón con una aleta en forma de garfio; chulo | Serpiente/nadador |
| C15 | Raro | Lanternjelly | Medusa farol; soñadora | Flotante |
| C16 | Raro | Anchor Turtle | Tortuga con caparazón de ancla; sabia | Cuadrúpedo |
| C17 | Épico | Sirenfish | Anguila con aletas de velo que «canta»; misteriosa | Serpiente |
| C18 | Épico | Bonewhale | Ballena fantasma esquelética; melancólica | Flotante grande |
| C19 | Legendario | Inkmaw | Kraken con tentáculos de tinta; teatral | Tentáculos |
| C20 | Mítico | Maelstrom Serpent | Leviatán que gira como un remolino; imponente | Serpiente grande |

**D3 Dragonhold**

| ID | Rareza | Nombre | Concepto y personalidad | Arquetipo |
|---|---|---|---|---|
| C21 | Común | Emberkit | Lagartija-gatito de fuego; juguetona | Cuadrúpedo |
| C22 | Común | Moatfrog | Rana del foso con yelmo; vaga | Cuadrúpedo (salto) |
| C23 | Poco común | Armordillo | Armadillo-caballero; leal | Cuadrúpedo (rodar) |
| C24 | Poco común | Gargoylet | Gárgola cría; traviesa | Volador |
| C25 | Raro | Wyrmling | Dragón recién nacido; torpe | Cuadrúpedo con alas |
| C26 | Raro | Gryphlet | Cría de grifo; valiente | Volador |
| C27 | Épico | Hearthdrake | Dragón de chimenea; amable | Cuadrúpedo con alas |
| C28 | Épico | Basilisk King | Serpiente coronada; arrogante | Serpiente |
| C29 | Legendario | Crownwing | Grifo real gigante; noble | Volador grande |
| C30 | Mítico | Aurelion, the Dragon Monarch | Dragón dorado y antiguo; majestuoso | Volador grande |

**D4 Pharaoh's Curse** (terror suave: maldiciones, momias, tumbas; siempre «cute-creepy»)

| ID | Rareza | Nombre | Concepto y personalidad | Arquetipo |
|---|---|---|---|---|
| C31 | Común | Scarablet | Escarabajo pequeño que empuja una bola de sol; trabajador | Cuadrúpedo (insecto) |
| C32 | Común | Dunehop | Jerbo saltarín con vendas en las patas; nervioso | Bípedo (salto) |
| C33 | Poco común | Camelump | Camello rechoncho con jorobas como vasijas apiladas; perezoso | Cuadrúpedo |
| C34 | Poco común | Cobrette | Cobra pequeña con un ojo dibujado en la capucha; dramática | Serpiente |
| C35 | Raro | Wrapkitten | Gato sagrado medio vendado como una momia; curioso | Cuadrúpedo |
| C36 | Raro | Ibisage | Ibis escriba con un pico como un cálamo; sabio | Volador |
| C37 | Épico | Sphinxling | Cría de esfinge (león alado con tocado); pone acertijos | Cuadrúpedo con alas |
| C38 | Épico | Wrapwraith | Espíritu flotante de vendas con ojos brillantes; travieso y un poco tétrico | Flotante |
| C39 | Legendario | Duskjackal | Gran chacal guardián de tumbas con collar de oro; solemne | Cuadrúpedo grande |
| C40 | Mítico | Sunbearer Scarab | Escarabajo dorado colosal que carga un sol en miniatura; eterno | Volador grande |

**D5 Olympus Heights** (mitología griega de dominio público, con diseños originales)

| ID | Rareza | Nombre | Concepto y personalidad | Arquetipo |
|---|---|---|---|---|
| C41 | Común | Olivowl | Mochuelo con una rama de olivo; estudioso | Volador |
| C42 | Común | Ramblet | Corderito de vellón dorado; presumido | Cuadrúpedo |
| C43 | Poco común | Pegapony | Potrillo alado; hiperactivo | Cuadrúpedo con alas |
| C44 | Poco común | Harpeep | Cría de arpía (pájaro con plumas alborotadas); chillona | Volador |
| C45 | Raro | Cerbepup | Cachorro de tres cabezas, cada una con su personalidad | Cuadrúpedo |
| C46 | Raro | Minotot | Ternero minotauro; cabezota | Bípedo |
| C47 | Épico | Chimeroo | Cría de quimera (león, cabra y cola de serpiente); caótica | Cuadrúpedo |
| C48 | Épico | Hydralet | Hidra cuyas cabezas se multiplican en su movimiento firma; competitiva | Serpiente (varias cabezas) |
| C49 | Legendario | Zephyrion | Pegaso de tormenta con alas de rayo; majestuoso | Volador grande |
| C50 | Mítico | Typhonix | Titán de las tormentas con patas de serpiente y nubes por melena; aterrador pero épico | Bípedo grande y serpiente |

**D6 Starfall Void** (belleza cósmica, nada de *glitch*)

| ID | Rareza | Nombre | Concepto y personalidad | Arquetipo |
|---|---|---|---|---|
| C51 | Común | Mooncrumb | Bichito de roca lunar con cráteres; dormilón | Cuadrúpedo |
| C52 | Común | Stardrop | Gota de estrella fugaz con cola; hiperactiva | Flotante |
| C53 | Poco común | Cometfox | Zorro con cola de cometa; travieso | Cuadrúpedo |
| C54 | Poco común | Orbitle | Escarabajo con lunitas en órbita a su alrededor; mareado | Cuadrúpedo (insecto) |
| C55 | Raro | Nebulynx | Lince con el pelaje de nebulosa; misterioso | Cuadrúpedo |
| C56 | Raro | Astrotoad | Sapo con piel de cráter que salta a cámara lenta; tranquilo | Cuadrúpedo (salto) |
| C57 | Épico | Cosmoray | Manta raya hecha de estrellas; elegante | Volador (planeador) |
| C58 | Épico | Quasarmoth | Polilla con alas de luz pulsante; tímida | Volador |
| C59 | Legendario | Novawhale | Ballena con una galaxia dentro; ancestral | Flotante grande |
| C60 | Mítico | Astraeon, the Constellation Beast | Bestia hecha de líneas de constelación y estrellas; legendaria | Cuadrúpedo grande |

**Anomalías:** A1-A5 (§6.6).

**Variedad de arquetipos en el lanzamiento** 🔶: 27 cuadrúpedos, 7 bípedos, 14 voladores, 7 serpientes o tentáculos y 10 flotantes, contando las Anomalías. **Los 5 rigs compartidos cubren todo el catálogo**, salvo dos casos especiales que se harán por código: las varias cabezas (Cerbepup, Hydralet) y las criaturas de piezas (Astraeon, Glitchmaw).

### 6.8 Animación por arquetipos (cómo animar 65 criaturas sin un animador)
> **v1.3 (vóxel):** ya no hay mallas con piel. Cada criatura es un conjunto de **grupos rígidos** (cuerpo, cabeza, mandíbula, cola, patas, alas…) unidos con **Motor6D**, y se anima por código con `Motor6D.Transform` (reposo, rugido y paseo). Los arquetipos, el presupuesto por cercanía y la animación completa en la revelación siguen igual. Los puntos de abajo sobre *skinned meshes* y huesos son de la v1.2 y no se aplican.

- **Estilo híbrido = mallas con piel y huesos.** Las criaturas son **MeshParts con esqueleto** (*skinned meshes* con objetos Bone en Roblox ✅ [Roblox Docs](https://create.roblox.com/docs/art/modeling/rigging)), no piezas rígidas. Las partes duras (cuernos, gemas, armadura) van pegadas a un hueso sin deformarse, como en un juguete articulado.
- **5 esqueletos plantilla:** Cuadrúpedo, Bípedo, Volador, Serpiente/Tentáculo y Flotante. Los creo yo en Blender y cada criatura **reutiliza su plantilla**, ajustada a sus proporciones. El pesado de la malla (*weights*) es automático, con retoques por código.
- **Animación procedural en Luau** (`Bone.Transform`): respirar, caminar, aletear, ondular, flotar, parpadear y mover la cola o el cuello con muelles (*springs*). Cada criatura lleva parámetros propios (amplitud, frecuencia, peso, «rebote»).
- **Movimiento firma y pose de revelación:** animaciones con fotogramas clave que creo en Blender mediante código, a partir de las hojas de poses de ChatGPT. Se importan en Studio con el editor de animación.
- **Presupuesto de huesos:**
  - Común o Poco común: ≤ 20.
  - Raro o Épico: ≤ 30.
  - Legendario, Mítico o Anomalía: ≤ 45.
- **Rendimiento:**
  - Solo se animan las criaturas **visibles y cercanas** (unos 30 m).
  - Las lejanas se quedan en pose estática o con un movimiento mínimo de respiración a baja frecuencia.
  - La revelación siempre usa la animación completa.
- **Coste estimado** 🔶: unas 4 h por esqueleto plantilla y de 1 a 3 h de animación por criatura. Se medirá en la Prueba de Conversión 3D.

### 6.9 Bestiario, sets y récords
- **Cada especie tiene una página** con:
  - silueta (si no se ha descubierto) o modelo en 3D giratorio;
  - lore (2 líneas);
  - rareza, probabilidad y zona más probable;
  - tamaños y mutaciones encontrados (casillas);
  - récord personal y récord mundial;
  - «Descubierto por primera vez por @usuario».
- **Investigación:** cada copia (también las liberadas) suma datos.

| Nivel | Copias | Recompensa |
|---|---|---|
| 1 | 1 | Ficha y silueta en la base |
| 2 | 5 | Lore completo |
| 3 | 15 | +5 % de ingreso de esa especie |
| 4 | 40 | +10 % y decoración de hábitat exclusiva |
| 5 | 100 | +15 % y marco dorado en el bestiario |

- **Sets por dimensión** (bonus permanentes y pequeños):
  - «Explorador»: todos los Comunes y Poco comunes → +5 % de Éter en esa dimensión.
  - «Cazador»: también los Raros y Épicos → +1 a la suerte base en esa dimensión.
  - «Maestro»: los 10 → título, skin de cápsula (ganada, no comprada) y Anomalía 1 en 250.000 allí.
  - «Coleccionista de tamaños»: los 6 tamaños de cualquier especie → insignia.
  - «Alquimista»: las 5 mutaciones → efecto de lanzamiento exclusivo.
- **Primeros descubrimientos mundiales:** la primera persona de todo Roblox que encuentra cada especie Legendaria, Mítica o Anomalía queda **grabada para siempre** en el bestiario. Es un gancho viral («fui el primero del mundo»).

---

## 7. Probabilidades transparentes (requisito)
- **Panel «ℹ Probabilidades»**, a un toque del HUD. Muestra:
  - la suerte actual, desglosada (Zona × Potencia × Sobrecarga × Racha × Evento), y el Alcance máximo que da tu Fuerza;
  - la tabla de rareza, tamaño y mutación con su «1 en N» **exacto** para el destino y la zona actuales;
  - una vista por especie: probabilidad de cada criatura de la dimensión.
- **Página pública de probabilidades** en la descripción del juego y en el grupo, actualizada en cada versión.
- **Tiradas en el servidor** con `Random.new()`. El cliente solo recibe el resultado.
- **El texto de la revelación** muestra la probabilidad combinada real («1 en 75.000.000»), nunca frases sin número como «IMPOSIBLE».
- **Sin mecánicas ocultas:** no hay «pity» (garantía tras X intentos) ni suerte variable escondida. Si en el futuro se añade una garantía, se anunciará y se mostrará en pantalla.
- **Única excepción, declarada:** el primer lanzamiento del tutorial da un Raro, y el juego lo dice abiertamente (§3.7).

---

## 8. El lobby y sus tres instalaciones (v1.4)

> **v1.4:** sustituye a la antigua «Estación Dimensional». Lo que valía de ella (expositores, contención, hábitats, bioma, personalización y visitas) pasa al **Creature Sanctuary** (§8.2).

### 8.0 Distribución del lobby e integración (sin mejoras duplicadas)

**Distribución del lobby** (un servidor de 8 jugadores). Se basa en la referencia `referencias-visuales/06-lobby-bases-tienda/` y se construye en vóxel:

```
                    [ Capsule Lab ]
                           |
 [Training Zone] —— [ Muelle de Lanzamiento + Portal ] —— [ Tablero de clasificaciones ]
                           |
   Anillo exterior: 8 parcelas del Creature Sanctuary (una por jugador)
```

- **Muelle de Lanzamiento:**
  - Es central y compartido.
  - Cada jugador tiene su plataforma, que mira a su parcela.
  - El portal está en el centro.
- **Desplazamiento:** las tres instalaciones están a menos de 15 s andando. Además, hay **atajos gratuitos** en el HUD («Ir al Laboratorio», «Ir a entrenar», «Mi santuario»), para que nadie tenga que caminar si no quiere.

**Una sola fuente para cada efecto.** Esta es la regla que evita duplicar mejoras:

| Qué mejora | **Única** fuente | Dónde | Cómo se consigue |
|---|---|---|---|
| **Distancia** (alcance máximo) | **Fuerza** (Strength) | Training Zone y **cada lanzamiento** (entrenamiento pasivo) | Repeticiones y lanzamientos. El equipo y los discos se compran con Éter |
| **Suerte** | **Potencia** del núcleo de la cápsula (Core Power) | Capsule Lab | Éter |
| **Sobrecarga máxima** | **Alcance** de la cápsula (Range) | Capsule Lab | Éter |
| **Franja Perfecto** | **Estabilidad** de la cápsula (Stability) | Capsule Lab | Éter |
| **Éter/s** | Criaturas que viven en el santuario (§6.5) y el bioma | Creature Sanctuary | Lanzando. Huecos y ampliaciones con Éter |
| **Probabilidad de tamaño** | Perfecto (habilidad) | Barra de lanzamiento | — |

**Qué pasa con las mejoras de la v1.3:**

| Antes (v1.3) | Ahora (v1.4) | Por qué |
|---|---|---|
| **Motor** (distancia, con Éter) | **Eliminado → Fuerza** | La distancia sale solo de la Fuerza. Motor y Fuerza serían la misma mejora con dos nombres |
| **Sintonizador** (suerte) | **Potencia** de la cápsula | El núcleo dimensional «atrae» criaturas raras. Tiene más sentido en la cápsula |
| **Estabilizador** (franja) | **Estabilidad** de la cápsula | Una cápsula más estable se controla mejor al soltar |
| **Expositores** (6 a 30 pedestales) | **Huecos del santuario** (6 a 30 criaturas vivas) | La misma economía, pero las criaturas están vivas en 3D |
| — | **Alcance** de la cápsula (nuevo) | Antes, la Sobrecarga llegaba a ×5 gratis. Ahora es una mejora que da sentido a volver a mundos antiguos |

### 8.1 Training Zone (zona de entrenamiento)

**Qué es:** un **gimnasio vóxel público** en el lobby, con 4 puestos por cada equipo. Todos ven a los demás entrenar y su Fuerza sobre la cabeza, lo que da ambiente social y presume.

#### 8.1.1 La estadística de Fuerza 💪
- **Fórmula** 🔶: `AlcanceMáx (m) = 2,5 × √Fuerza`. La Fuerza inicial es **10.000**, que equivale a 250 m.
- **Por qué la raíz cuadrada** (resultado de la simulación, §10.3):
  - Cada dimensión es 6 veces más larga que la anterior, así que pide **×36 de Fuerza**.
  - Así la Fuerza crece hasta cifras enormes (miles de millones), como es habitual en el género y como queda bien en TikTok.
  - La distancia sigue la curva aprobada.
- **Dónde se ve:**
  - En el **HUD**, junto al Éter.
  - En la **lista de jugadores** de Roblox (leaderstats).
  - En un **cartel sobre la cabeza**.
  - En el tablero del gimnasio.
  - **Encima de la barra de lanzamiento**, como «Alcance máx. 1.250 m».
- **Hitos de Fuerza:**

| Para llegar a la Barrera de… | Fuerza ≈ 🔶 |
|---|---|
| Buccaneer Seas (1.000 m) | 160 K |
| Dragonhold (6.000 m) | 5,8 M |
| Pharaoh's Curse (36 km) | 207 M |
| Olympus Heights (216 km) | 7,5 B |
| Starfall Void (1.296 km) | 269 B |
| Núcleo de Starfall Void (7.776 km) | 9,7 T |

  Al cruzar cada hito sale un cartel grande: «¡Ya llegas a Buccaneer Seas!».

#### 8.1.2 Cómo se entrena (satisfactorio y corto)
- **Repetición rítmica**, con un solo botón grande, **ENTRENAR**, o Espacio, clic o R2:
  - Un anillo se cierra sobre el botón a 1 repetición por segundo.
  - **Fallar** da ×0,5, **Bien** ×1 y **Perfecto** ×1,5.
  - No hay castigo: fallar también cuenta.
- **Bombeo (Pump):**
  - Una barra de 20 cargas.
  - Cada repetición con Bombeo vale **×2**.
  - Se recarga **+1 por cada lanzamiento** y +1 cada 30 s.
  - Sin Bombeo, el avatar está **«Cansado»** y cada repetición vale ×0,25. Aparece el aviso «¡Lanza para recuperar el Bombeo!».
  - **Resultado:** entrenar es una **ráfaga de 20-30 s entre lanzamientos**, no una sesión de clics. Entrenar sin Bombeo rinde menos que lanzar, así que nadie sale ganando si se queda horas clicando.
- **Entrenamiento pasivo:** cada lanzamiento cuenta como **5 repeticiones** del equipo actual, con valor ×1.
  - **Quien no entra nunca al gimnasio sigue progresando.** En la simulación llega a cada dimensión entre un 23 y un 35 % más tarde (§4).
- **Respuesta al jugador:**
  - Números que saltan («+3.000 💪») y un contador que sube en el HUD.
  - Golpe de cámara suave y sonido que sube de tono con el combo.
  - Gotas de sudor vóxel.
  - Cada 10 Perfectos seguidos: **pose de fuerza** del avatar y confeti.
  - El equipo brilla según el combo.
- **Sin AFK:** cada repetición necesita una pulsación. No se vende ni se regala un «autoentrenamiento». El servidor acepta como máximo 1,5 repeticiones por segundo (§17.3).

#### 8.1.3 Equipos desbloqueables (uno por dimensión, más la barra inicial)
Los nombres son propios, en inglés (L1). Requieren haber desbloqueado su dimensión. Cada equipo nuevo da **entre ×3 y ×27** más Fuerza por repetición que el anterior.

| # | Equipo | Dimensión | Precio (Éter) 🔶 | Fuerza por repetición 🔶 | Ritmo y animación |
|---|---|---|---|---|---|
| 1 | **Pull-up Bar** (barra de dominadas) | D1 | Gratis | 8 | Dominada: toque arriba |
| 2 | **Bone Kettlebell** | D1 | 1,5 K | 25 | Balanceo: doble toque |
| 3 | **Anchor Hoist** | D2 | 60 K | 180 | Tirar de la cuerda de un ancla: mantener y soltar arriba |
| 4 | **Dragon Egg Squat** | D3 | 25 M | 3.000 | Sentadillas con un huevo gigante que brilla con el combo |
| 5 | **Obelisk Pull** | D4 | 2,5 B | 80 K | Arrastrar un obelisco de runas: toques alternos |
| 6 | **Titan Column Press** | D5 | 60 B | 850 K | Empujar una columna de mármol hacia arriba |
| 7 | **Meteor Gravity Ring** | D6 | 3 T | 10 M | Girar un anillo de gravedad: ritmo circular |

- **Discos de peso** (Weight Plates):
  - Cada equipo admite **10 discos**. Cada disco da **×1,2** de Fuerza por repetición (×6,2 con los 10).
  - **Precio:** el primero cuesta el 1,25 % del equipo y cada siguiente ×1,6.
  - **Se ven:** los discos aparecen en el modelo vóxel del equipo cuando lo usas.
  - Al comprar el equipo siguiente, sus discos empiezan de 0, pero el equipo nuevo ya rinde más que el anterior con todos los discos.
- **Animaciones del avatar (R15):**
  - Las crea Claude con el Animation Editor de Studio (gratuito) y las publica el propietario: una animación en bucle y una de «flexión» por equipo.
  - Mientras dura la serie, el avatar queda fijado al equipo.
- **Relación con el lanzamiento:** el gesto de lanzar se vuelve más exagerado con la Fuerza. Hay un aura del color de la dimensión más lejana que alcanzas.

### 8.2 Creature Sanctuary (santuario de criaturas)

**Qué es:** la **parcela personal** de cada jugador, una de las 8 del servidor, asignada al entrar. Las criaturas **viven en ella en 3D**, se mueven, generan Éter y se pueden visitar.

#### 8.2.1 Criaturas vivas
- **Huecos activos:** se empieza con 6 y se amplía hasta 30, con un coste de `400 × 2,4^(s−6)`, igual que los antiguos expositores.
  - Solo las criaturas de los huecos generan Éter. El resto va a la **Contención** (100, ampliable a 300).
- **Comportamiento**, con la animación procedural del prototipo y sin PathfindingService, para que sea barato:
  - reposo y respiración, paseo a puntos al azar dentro de su hábitat, mirar alrededor y dormir;
  - **reaccionar al dueño**: cuando se acerca, saltan y lo miran.
  - Se pueden tocar para abrir su ficha: rareza, tamaño en metros, mutación, «1 entre N» y Éter/s.
- **Tamaños enormes:**
  - Una Brontowhisper Titanic mide 96-144 m y no cabe en una parcela. En el santuario, las Colossal y Titanic se muestran **a escala reducida, sobre un pedestal XXL**.
  - Al tocarlas, un holograma muestra su **tamaño real** junto al avatar. La ficha siempre da el tamaño real.
- **Selección automática** (como en el prototipo) de las 30 mejores por Éter/s, con opción de fijar o cambiar criaturas a mano.

#### 8.2.2 Éter con el tiempo y fuera de línea
- **En línea:** `Éter/s = Σ ingreso de las criaturas de los huecos` (§6.5) × bioma. Sobre cada criatura sale un número con un «pop».
- **Fuera de línea** 🔶:
  - Se gana el **25 % de la producción** hasta un tope de horas.
  - **El tope base es de 2 h.** El **Silo de Éter** del santuario lo amplía a 4, 6 y 8 h, con Éter.
  - El porcentaje nunca sube. Así se anima a volver sin premiar el abandono, y quien juega no queda por detrás de quien deja el juego abierto.
  - El servidor calcula el tiempo con su propia hora (`os.time()` al guardar y al entrar). Solo cuenta a partir de 5 minutos desconectado.
  - Al volver, las criaturas «traen» orbes de Éter a la puerta del santuario. El jugador ve una animación y la cifra, y recoge con un toque.

#### 8.2.3 Ampliar y personalizar
- **Ampliaciones de la parcela** (Éter) 🔶:
  - De 24×24 studs se pasa a 32×32, 40×40 y 48×48.
  - Cada ampliación añade espacio para decorar y un hábitat más. No dan Éter directamente, para que sean opcionales.
- **Hábitats temáticos** de cada dimensión: roca volcánica, arena con cofre, almena…
  - Con 3 o más criaturas de la misma dimensión en su hábitat se activa **Bioma: +10 % de Éter** para ellas.
- **Decoración:**
  - Suelo, valla, caminos y temas de iluminación.
  - Unos 20 objetos vóxel colocables en rejilla, la mayoría **ganables** con sets y logros.
  - Packs **solo decorativos** de pago (§11).
- **Nombre del santuario**, filtrado con TextService.
- **Modo edición:** rejilla, giro de 90° y deshacer.

#### 8.2.4 Visitas
- **En el mismo servidor**, andando o desde el menú «Visitar».
- **Botón «⭐ Me gusta»:**
  - Se puede dar una vez al día por santuario.
  - Al dueño le da el 1 % de su producción de 10 minutos.
  - Cuenta para la clasificación «Santuario más querido».
- **Modo foto** en cualquier santuario.
- Los visitantes **no pueden tocar** las criaturas ajenas ni recoger su Éter.
- **Fase 4:** visitar a amigos en otros servidores con TeleportService y un «Escaparate» semanal.

#### 8.2.5 Rendimiento (requisito técnico)
- **El problema:** 8 parcelas con 30 criaturas son 240 criaturas, unas **70.000 piezas** con el sistema actual de una pieza por bloque. No es viable.
- **Solución obligatoria antes de construir el santuario:**
  - **Convertir cada criatura vóxel en MeshParts**, una por cada grupo articulado (de 6 a 12 por criatura). Se hace en Blender, que es gratuito.
  - Los colores van en una textura de paleta pequeña por dimensión.
  - Así cada criatura queda en unas 10 piezas 🔶.
- **Nivel de detalle:**
  - Tu parcela: animación completa.
  - Parcelas a menos de 60 studs: animación a 15 Hz.
  - Parcelas lejanas: sin animación (pose fija).
- Las parcelas usan StreamingEnabled con streaming por modelo.

### 8.3 Capsule Lab (laboratorio de cápsulas)

**Qué es:** el edificio del lobby donde **Dr. Vex** fabrica las cápsulas. Hace de **tienda de cápsulas con Éter** (nunca con Robux, §11) y de taller de mejoras.

#### 8.3.1 Niveles de cápsula (6, uno por dimensión)
Los nombres son propios, en inglés (L1). Todas las cápsulas son vóxel, con el tema de su dimensión, y cada una tiene su estela, su sonido de despegue y su **animación de apertura en la revelación**.

| Nivel | Cápsula | Requiere | Precio (Éter) 🔶 | Tope de Potencia | Tope de Alcance | Tope de Estabilidad |
|---|---|---|---|---|---|---|
| Mk I | **Amber Pod** | — | Gratis | 12 | 4 | 5 |
| Mk II | **Tide Runner** | D2 | 30 K | 22 | 8 | 8 |
| Mk III | **Drake Shell** | D3 | 18 M | 30 | 12 | 11 |
| Mk IV | **Scarab Vessel** | D4 | 1,5 B | 38 | 15 | 14 |
| Mk V | **Aether Chariot** | D5 | 30 B | 45 | 18 | 17 |
| Mk VI | **Nova Seed** | D6 | 1,8 T | 50 | 21 | 20 |

- **El nivel solo sube los topes y cambia el aspecto.** Los niveles de mejora **se conservan** al cambiar de cápsula, así que no se pierde nada de lo invertido.

#### 8.3.2 Las tres mejoras de la cápsula

| Mejora | Efecto 🔶 | Coste del nivel n 🔶 | Máx. |
|---|---|---|---|
| **Potencia** (Core Power) | Suerte `1 + 0,12 × (n−1)` (nivel 50: ×6,88) | `300 × 1,7^(n−1)` | 50 |
| **Alcance** (Range) | Tope de Sobrecarga `1,5 + 0,175 × (n−1)` (de ×1,5 a ×5) | `1.000 × 1,75^(n−1)` | 21 |
| **Estabilidad** (Stability) | Franja Perfecto del 6 % al 14 % | `100 × 1,7^(n−1)` | 20 |

- Botones «Comprar ×1 / ×10 / Máx.».
- Cada mejora muestra el valor actual y el siguiente («Suerte ×2,32 → ×2,44»).

#### 8.3.3 Vista previa, equipamiento y lanzamiento
- **Vista previa antes de comprar:**
  - Carrusel 3D en un ViewportFrame, que se gira con el dedo o con el stick.
  - Tabla comparativa con la cápsula actual (topes, estela y nivel).
  - Botón **«Probar»**: reproduce en la vista previa un minilanzamiento con su estela y su apertura.
- **Animación de equipamiento:**
  1. La cápsula nueva baja a tu plataforma con un rayo tractor.
  2. Unas abrazaderas la fijan.
  3. Se encienden los anillos de su color.
  4. Suena su firma sonora.
  - La cápsula anterior sube y desaparece. Dura unos 2,5 s y se puede saltar.
- **Lanzamiento:** cada nivel tiene su **despegue**, su **estela** y su **apertura** propios, así el nivel se ve en los clips.
- **Skins de pago** (§11): cambian solo el aspecto. La **insignia del nivel** («Mk III») y el color de su anillo se ven siempre, para no confundir nivel con skin.

---

## 9. Multijugador y elementos sociales

| Función | MVP | Más adelante |
|---|---|---|
| Servidores de 8 jugadores con parcelas | ✅ | — |
| Ver las cápsulas de los demás (estela simple, sin su cámara) | ✅ | — |
| **Haz de señal**: un Épico o superior hace subir una columna de luz del color de su rareza desde el santuario del jugador | ✅ | — |
| Anuncios en el chat del servidor (Legendario o superior) | ✅ | — |
| Anuncios globales en todos los servidores (Mítico, Anomalía o primer descubrimiento mundial) | ✅ (MessagingService) | — |
| Clasificaciones globales | ✅ (§13) | Temporadas |
| Visitas y Me gusta (Creature Sanctuary, §8.2.4) | ✅ en el mismo servidor | Entre servidores |
| Ver a los demás entrenar en la Training Zone, con su Fuerza encima | ✅ | Récords de Fuerza semanales |
| **Intercambio** | ❌ | Quizá tras el lanzamiento, con sistema anti-estafa |
| Lanzamiento cooperativo («Doble cápsula» con un amigo: ambos se quedan una copia) | ❌ | Actualización, si la retención lo pide |
| Eventos en vivo («Tormenta de la Grieta») | ✅ | Más tipos |

**Por qué no hay intercambio en el MVP:** las estafas, los duplicados de objetos y los mercados negros son la principal fuente de quejas y de moderación en estos juegos 🔶, y una economía con intercambio es mucho más difícil de equilibrar. Además, sin intercambio, **cada récord y cada colección son mérito propio**.

### 9.4 Eventos (todos gratuitos y anunciados)
- **Tormenta de la Grieta:** sábados (y en más momentos si crece el juego), 20-30 min.
  - Fractura ×5 (1 en 4.000) y Anomalía ×2.
  - Cielo y efectos especiales en todos los mundos.
  - **Se anuncia en TikTok y en el juego con una cuenta atrás.**
- **Dimensión destacada del día:** +50 % de suerte en una dimensión que rota cada día. Sirve para que la gente vuelva a los mundos antiguos.
- **Admin events** (en el lanzamiento): el desarrollador activa en directo efectos espectaculares. Snipe For Animals tuvo su pico de más de 860 K en uno de ellos 🟡.

---

## 10. Economía y progresión

### 10.1 Monedas
- **Éter (✦):** la moneda principal. Se gana con las criaturas expuestas (Éter/s), con el vuelo y con los Me gusta, y se gasta en equipo y discos de entrenamiento, cápsulas y sus mejoras, huecos y ampliaciones del santuario, y llaves. **No se vende con Robux** (§11).
- **Fuerza (💪)** (v1.4): **no es una moneda**, es una estadística. Se gana entrenando y lanzando, y no se gasta (§8.1).
- **Polvo de Estrellas** (solo cosmético, opcional en la Fase 3): se gana con logros, misiones diarias y el pase gratuito, y sirve para comprar cosméticos en la tienda rotativa. Es la vía gratuita para conseguir cosméticos.

### 10.2 Fuentes y sumideros de Éter

| Fuente | Fórmula 🔶 |
|---|---|
| Criaturas expuestas | Suma de los Éter/s (§6.5) |
| Vuelo | `2 × MultDim × (1 + zona)` por lanzamiento (rescata el principio de partida) |
| Fuera de línea | 25 % de la producción, hasta 2 h, ampliable a 8 h con el Silo de Éter del santuario (§8.2.2) |
| Liberar criatura | 5 s de su ingreso más datos de investigación |
| Me gusta recibido | 1 % de 10 min de producción |

| Sumidero (v1.4) | Fórmula de coste 🔶 | Efecto | Máx. |
|---|---|---|---|
| **Equipo de entrenamiento** (7) | 0 · 1,5 K · 60 K · 25 M · 2,5 B · 60 B · 3 T | Fuerza por repetición: 8 · 25 · 180 · 3.000 · 80 K · 850 K · 10 M | 1 por dimensión (§8.1.3) |
| **Discos de peso** | 1,25 % del equipo × `1,6^p` | ×1,2 de Fuerza por repetición | 10 por equipo |
| **Nivel de cápsula** (Mk II-VI) | 30 K · 18 M · 1,5 B · 30 B · 1,8 T | Sube los topes de las mejoras y cambia el aspecto | 6 (§8.3.1) |
| **Potencia** | `300 × 1,7^(n−1)` | Suerte `1 + 0,12 × (n−1)` | 50 (×6,88) |
| **Alcance** | `1.000 × 1,75^(n−1)` | Tope de Sobrecarga `1,5 + 0,175 × (n−1)` | 21 (×5) |
| **Estabilidad** | `100 × 1,7^(n−1)` | Franja Perfecto del 6 % al 14 % | 20 |
| **Huecos del santuario** | `400 × 2,4^(s−6)` | +1 criatura viva que genera Éter | 30 |
| **Ampliación de la parcela** | Por definir, sin efecto en el Éter (no está simulada) | Espacio y un hábitat más | 3 ampliaciones |
| **Silo de Éter** | Por definir (no está simulado) | Tope fuera de línea: 2 → 4 → 6 → 8 h | 3 niveles |
| **Llaves dimensionales** | 100 K · 60 M · 5 B · 100 B · 6 T | Desbloquear D2-D6 (§3.5) | — |
| Contención | Coste fijo escalonado | +50 de capacidad | 300 |

**Formato de números:** las cifras grandes de la economía usan los sufijos **K/M/B/T** en todos los idiomas, como es habitual en el género. En español, «billón» significa 10¹², y traducirlo literalmente crearía confusión. Las **probabilidades exactas** sí usan el formato de cada idioma: «1 in 75,000,000» en inglés y «1 en 75.000.000» en español (§13.4).

### 10.3 Por qué está equilibrado (análisis 🔶)

**v1.4: qué cambió y qué enseñó la simulación**

1. **Primer intento:** la Fuerza era igual a la distancia y había un equipo por dimensión.
   - Al quitar el Motor, desaparecía el gran sumidero de Éter: el Éter sobraba y las llaves marcaban todo el ritmo (D6 en ~10 h).
   - Una sola pieza por dimensión daba un crecimiento demasiado plano.
2. **Discos de peso:** vuelven a dar un sumidero de Éter continuo y visible.
   - Pero con la Fuerza lineal, cada equipo nuevo tenía que ser **más débil** que el anterior para cuadrar el ritmo. Eso no se puede vender a un jugador.
3. **Raíz cuadrada (`AlcanceMáx = 2,5 × √Fuerza`):** cada dimensión pide ×36 de Fuerza.
   - Con ella, la calibración da **saltos crecientes** entre equipos (×3, ×7, ×17, ×27, ×11 y ×12): cada equipo nuevo se nota mucho.
   - Los hitos de la §4 se cumplen.
4. **Potencia de +0,08 a +0,12 por nivel:** con los topes por nivel de cápsula, la suerte subía demasiado despacio y el primer Mítico tardaba más de 6 h.
5. **Herramientas:**
   - `tools/economy/calibrate.py` reajusta las ganancias de los equipos.
   - `tools/economy/sim.py` imprime la tabla de la §4.
   - Antes de cada cambio de equilibrio se vuelven a ejecutar.

**El análisis siguiente es de la v1.1** (Motor). Se conserva como histórico.
- **Hito a hito:** con el motor 10 se llega a la Barrera de D2 (1.000 m); con el 21, a la de D3; con el 31, a la de D4; con el 42, a la de D5; con el 53, a la de D6, y con el 64, al Núcleo de D6.
- **Ingresos frente a costes:**
  - Cada dimensión multiplica el ingreso entre ×13 y ×17 (de D4 a D6, ×15-17). Los costes de cada tramo de motor (unos 11 niveles por dimensión) crecen de forma parecida.
  - Así se crea una **meseta de 1-3 h en las dimensiones tempranas y de 6-19 h en las tardías**. En ella compensa mejorar la suerte, completar colecciones y volver a mundos antiguos con Sobrecarga.
- **Aprendizaje de la simulación:** en v1.0, la curva del motor (×1,65 por nivel) hacía casi imposible pasar de D4 (más de 40 h). En v1.1, el motor crece más por nivel (×1,18 de distancia) y sus costes crecen más despacio (×1,55), y las llaves marcan el ritmo de las dimensiones tardías.
- **El tope de suerte ×50** evita que el Mítico se vuelva trivial: con el tope, sigue siendo 1 en 500.
- **Sin inflación por intercambio**, porque no hay intercambio.
- **Herramienta:** en el sprint de diciembre pasaré el simulador a **Luau** (ejecutado con Lune). Las mismas tablas de configuración alimentarán el juego y el simulador, y cada cambio de balance se comprobará antes de publicarse.

### 10.4 Retención diaria y semanal (sin trampas de diseño)
- **Recompensa por conectarse:** 7 días con un cosmético el día 7. Perder la racha **no castiga**: se reinicia al día 1 y se conserva lo ganado.
- **3 encargos diarios del bestiario** (por ejemplo, «Encuentra un Grande en Buccaneer Seas») → Éter y Polvo de Estrellas.
- **Dimensión destacada del día** y **Tormenta de la Grieta** semanal.
- **Novedad cada 2-3 semanas** (§19).

---

## 11. Monetización (sin pagar por ganar y sin azar de pago)

### 11.1 Reglas
1. **Nunca** se vende suerte, potencia, Éter, mejoras ni tiradas. Tampoco **Fuerza, equipos o discos de entrenamiento, multiplicadores de entrenamiento («×2 Strength»), niveles de cápsula ni sus mejoras, huecos del santuario ni horas fuera de línea** (v1.4).
2. **Nunca** hay cajas, huevos ni packs con contenido aleatorio de pago. Todo lo que se compra se ve **antes** de comprarlo.
3. Todo lo que da ventaja (huecos del santuario, ancla, lanzamiento automático, atajos a las instalaciones, saltar animaciones o reducir efectos) es **gratuito**.
4. El dinero sale de: **expresión** (cosméticos), **comodidad social** (servidores privados) y **apoyo** (paquete de fundador).

### 11.2 Catálogo del MVP (precios orientativos 🔶; se probarán con la optimización de precios de Roblox)

| Producto | Tipo | Precio | Contenido (conocido) |
|---|---|---|---|
| Skins de cápsula (6 en el lanzamiento) | Producto de desarrollador | 49-249 R$ | Modelo, sonido de lanzamiento y apertura propios. **Solo aspecto:** el nivel Mk y sus topes no cambian, y la insignia del nivel se ve siempre (§8.3.3) |
| Estelas de lanzamiento (5) | Producto de desarrollador | 49-149 R$ | Estela y partículas del vuelo |
| Marcos de revelación (3) | Producto de desarrollador | 79 R$ | Marco animado alrededor de la tarjeta de revelación |
| Poses de lanzamiento y celebración (4) | Producto de desarrollador | 49 R$ | Animación del avatar |
| Packs de decoración de base (3) | Producto de desarrollador | 99-199 R$ | 5-8 decoraciones temáticas |
| Tema de santuario «Laboratorio Neón» | Producto de desarrollador | 199 R$ | Suelo, valla e iluminación (solo decorativo; no cuenta para el bioma) |
| **Paquete Fundador** (solo el primer mes) | Producto de desarrollador | 299 R$ | Skin «Prototipo 001», estela, título «Fundador» y estatua para la base |
| **Estudio de Creador** | Game pass | 149 R$ | Modo cine avanzado: cámara libre, recorridos de cámara, filtros y marcas de agua personalizadas. *El modo cine básico y la captura son gratuitos* |
| **Pase Dimensional** (temporada de ~6 semanas) | Producto de desarrollador | 299 R$ | Pista de cosméticos premium con su contenido visible. La pista gratuita existe y da Polvo de Estrellas y cosméticos |
| Servidor privado | Nativo de Roblox | 100 R$/mes (orientativo) | Jugar con amigos |
| Regalar | — | Precio del objeto | Comprar un cosmético para otro jugador del servidor |

**Más adelante (Fase 4):**
- **Suscripción de experiencia** «Club Dimensional», unos 4,99 USD al mes: cosmético mensual exclusivo, marco y nombre de color. Solo estética.
- **Rewarded Video ✅:** solo cuando el juego supere los 2.000 visitantes únicos mensuales ([oficial](https://devforum.roblox.com/t/rewarded-video-ads-are-now-available-to-all-ads-eligible-creators/4063278)). Propuesta: ver un anuncio → +50 % de Éter de **vuelo** durante 10 min, nunca suerte. **Decisión tuya** (D11): es la única concesión de progreso y no se paga con dinero.

### 11.3 Por qué no vender Éter (D9)
- Vender Éter es la vía de ingresos más fácil, pero cambiaría las clasificaciones y el récord de «Éter/s» por dinero. Rompería el pilar 4 y el mensaje de marketing «0 Robux de suerte».
- **Si los ingresos no bastan, se revisará con datos**, y nunca con suerte de pago.

### 11.4 Cuánto recibe el desarrollador ✅
- El creador recibe el **70 % de los Robux** de sus propios pases y productos vendidos dentro del juego ([Roblox Docs](https://create.roblox.com/docs/monetize-experiences)).
- **DevEx** (cambio de Robux a dinero): 0,0038 USD por Robux ganado, con un mínimo de 30.000 Robux ganados ([Roblox Docs](https://create.roblox.com/docs/production/monetization/developer-exchange)).
- **Creator Rewards:** 5 Robux por cada usuario que haya gastado al menos 9,99 USD en los últimos 60 días y juegue 10 minutos o más ([Roblox Docs](https://create.roblox.com/docs/production/earning-on-roblox)).

---

## 12. Animación, cámara y VFX (prioridad máxima)

### 12.1 Calidad mínima
Igual o mejor que los tres vídeos de referencia ✅: revelación escalonada, tamaños que crecen, mutación animada y cinemáticas por rareza. Además, **en cada lanzamiento debe haber algo en movimiento**: cámara, partículas o luz.

### 12.2 Secuencia de lanzamiento (clave por clave)

| t | Avatar | Cápsula | Cámara | VFX/SFX |
|---|---|---|---|---|
| Carga | Pose de preparación que se tensa con la potencia (*blend*) | Brilla más cuanto más se carga | Zoom lento hacia dentro y FOV que baja de 70 a 62 | Zumbido que sube de tono |
| Suelta | Lanzamiento con giro de cadera (0,25 s) | Sale con *squash & stretch* | Corte a la cámara de persecución; *FOV kick* a 85 y sacudida corta | «Whoosh» y anillo de onda; con Perfecto, acorde y destello dorado |
| Vuelo inicial | — | Estela y giro sobre sí misma | Persecución con anticipación y *spring* | Viento |
| Portal | — | Atraviesa el anillo | Barrido lateral de 90° y *motion blur* simulado (Beam) | Flash de color de la dimensión (reducible), cambio de cielo, Atmosphere y ColorCorrection en 0,3 s, y el «sting» sonoro del mundo |
| Destino | — | Desacelera; se ven las zonas | Plano cenital inclinado; las zonas pasan con su nombre en pantalla | Música del mundo |
| Barrera | — | Choca, la pared se agrieta y rebota | Sacudida, cámara lenta de 0,4 s y un vistazo al mundo siguiente | Cristal roto y graves |
| Aterrizaje | — | Impacto | Corte a un plano bajo | Cráter con polvo de la paleta del mundo |

### 12.2-bis Animaciones de las instalaciones (v1.4)

| Momento | Avatar | Objeto | Cámara | VFX/SFX |
|---|---|---|---|---|
| Repetición (Training Zone) | Bucle del equipo (dominada, balanceo…) | Los discos se mueven con el peso | Golpe suave en cada Perfecto | «+N 💪», sudor vóxel y un tono que sube con el combo |
| Combo de 10 | Pose de fuerza | El equipo brilla | Pequeño zoom | Confeti y acorde |
| Hito de Fuerza (llegas a una dimensión nueva) | Pose de victoria | — | Plano de la Barrera de esa dimensión | Cartel grande |
| Comprar un disco o un equipo | — | El disco aparece con un «pop»; el equipo cae del cielo y rebota | — | Golpe metálico y polvo |
| Equipar una cápsula (Capsule Lab) | Saludo | Rayo tractor, abrazaderas y anillos de su color | Plano de la plataforma | Firma sonora del nivel (2,5 s, se puede saltar) |
| Criatura llega al santuario | — | Sale de la cápsula y entra andando por la puerta | Plano breve de la parcela | Número de Éter/s con un «pop» |
| Volver tras estar fuera de línea | — | Las criaturas traen orbes a la puerta | Plano de la parcela | Contador de Éter recogido |

### 12.3 Revelación por niveles (el corazón del juego)

| Nivel | Duración | Pasos |
|---|---|---|
| Común/Poco común | 1,2-1,5 s | La cápsula se abre → *pop* de la criatura → tarjeta lateral (nombre, tamaño, «1 en N») |
| Raro | 2,5 s | Grieta de luz azul → **descifrado de glifos** (0,8 s) → silueta → revelación con pose |
| Épico | 3,5 s | El cielo se oscurece un poco → anillo morado → glifos → silueta que «respira» → revelación con movimiento firma |
| Legendario | ~6 s | Rayos dorados desde la cápsula, la cámara gira 180° a su alrededor, la música baja → los glifos se forman en el cielo → la silueta gigante se rellena de color → rugido o movimiento firma, confeti dorado y haz de señal visible para el servidor |
| Mítico | ~9 s | Eclipse: todo a negro salvo la cápsula → latido sonoro ×3 → la cápsula flota y se rompe en piezas → aparece primero un **ojo o un detalle** de la criatura → plano general → título con tipografía especial y fanfarria → anuncio global |
| Anomalía | ~12 s | Falso error: la UI se descoloca y el sonido se corta → texto con «ruido» → «SEÑAL DESCONOCIDA» → la criatura aparece **donde no está la cámara** y la cámara gira para encontrarla → registro mundial |

**Capas encadenadas tras la rareza:**
- **Tamaño:** la criatura aparece a escala normal y crece por pasos (Grande → Enorme → …) junto a una **regla holográfica** que mide los metros. Cada salto tiene un sonido «bum» más grave y una sacudida pequeña. Se detiene en el tamaño real; los Colosal y Titánico añaden un plano picado para que se note la escala.
- **Mutación:** un barrido de luz recorre el cuerpo y aplica el material (Áurea, Eco, Invertida, Prisma o Fractura), con un sonido propio de cada mutación.
- **Probabilidad final:** el contador «1 en N» sube rápido y se detiene en el número exacto. Si supera el millón, el número «tiembla».

**Saltar y acelerar:**
- Tocar la pantalla acelera ×2.
- Si la combinación especie + tamaño + mutación **ya está en el bestiario**, la revelación se reduce automáticamente a 1 s. Se puede desactivar.
- Ajuste «Saltar revelaciones repetidas», activado por defecto en Común y Poco común.

### 12.4 Cámara (técnica)
- **Cámara Scriptable propia**, con:
  - un objetivo con anticipación (mira hacia donde va la cápsula);
  - suavizado *spring* (crítico-amortiguado);
  - sacudida por ruido (`math.noise`) con escalas por evento;
  - *FOV kicks* y raíles (curvas Bézier o Catmull-Rom) para las tomas fijas de las revelaciones.
- **Todo está guiado por datos:** cada revelación es una **línea de tiempo** (una lista de eventos con su tiempo) que lee un «director». Así, añadir o retocar cinemáticas no exige programar de nuevo.

### 12.5 Descifrado de glifos (identidad propia)
- El nombre de la criatura aparece primero como una línea de **glifos de esa dimensión** (huellas, nudos, runas, pictogramas, letras griegas o constelaciones) que **se transforman** una a una en letras latinas, de izquierda a derecha y con un sonido «tic» de radio. El texto final sale del sistema de localización (§13.4), así que funciona igual en inglés y en español.
- Es la idea de «interceptar una señal desde otra dimensión». Cumple la misma función de suspense que el «ahorcado» de la competencia, pero **con nuestra temática**.

### 12.6 Accesibilidad y rendimiento de los efectos

| Ajuste | Opciones |
|---|---|
| Calidad de efectos | Baja / Media / Alta (automática según el dispositivo) |
| Reducir destellos (fotosensibilidad) | Activado o desactivado: sin flashes, y nunca más de 3 destellos por segundo en ningún modo |
| Sacudida de cámara | 0-100 % |
| Saltar revelaciones repetidas | Por rareza |
| Velocidad de revelación | ×1 / ×1,5 / ×2 |
| Desenfoque y profundidad de campo | Activado o desactivado |
| Vibración del mando o móvil | Activada o desactivada |
| Rarezas por forma y color | Siempre activo (iconos de la §6.2) |

**Presupuesto de partículas 🔶:**
- Móvil bajo: ≤ 300 partículas en pantalla.
- PC: ≤ 1.500.
- Los efectos de los demás jugadores siempre van en calidad «Baja».

---

## 13. Interfaz (UI)

### 13.1 Sistema visual
- **Estilo:** paneles redondeados con borde grueso (UIStroke de 3-4 px), cabeceras con degradado (UIGradient), sombras planas, botones que se aplastan al pulsarlos con TweenService, e iconos grandes.
- **Tipografía:** fuentes de Roblox redondeadas y gruesas (por ejemplo, Fredoka One o Luckiest Guy para los títulos y Gotham/Builder Sans para el texto). En el sprint de diciembre comprobaré que están disponibles y que **incluyen los caracteres del español** (á é í ó ú ü ñ ¿ ¡).
- **Colores:** uno de marca (violeta dimensional `#7B5CFF`) más cian (`#29E0FF`) para la energía. Las rarezas usan la tabla de la §6.2 y cada dimensión tiñe su panel.
- **Escala:** UIScale según el tamaño de pantalla, UIAspectRatioConstraint y respeto a las zonas seguras (notch y barra superior de Roblox).
- **Animaciones de UI:** entradas de 0,15-0,25 s y números que «cuentan». Respetan el ajuste de reducir movimiento.

### 13.2 Las pantallas (11 + 2 en la v1.4)

| # | Pantalla | Contenido clave | Notas para móvil y mando |
|---|---|---|---|
| 1 | **HUD** | Éter y Éter/s, botón LANZAR, barra de carga, selector de ancla, suerte actual (con ℹ), racha, accesos (Bestiario, Mejoras, Tienda, Base y Ajustes) y avisos | Botón LANZAR de ≥ 120 px en móvil, accesos en abanico; en mando, iconos con los botones correspondientes |
| 2 | **Inventario / Contención** | Rejilla de criaturas con filtros (dimensión, rareza, tamaño, mutación), orden, Exhibir, Liberar, liberación masiva con confirmación y **candado** | Selección con mando por rejilla; mantener pulsado para la selección múltiple en móvil |
| 3 | **Tienda** | Pestañas: Cápsulas, Estelas, Marcos, Base y Pase. **Vista previa en 3D antes de comprar**, el precio y un «Lo que recibes» explícito | Un solo botón de compra; nunca diseños engañosos |
| 4 | **Bestiario** | Pestañas por dimensión, rejilla de siluetas, ficha detallada (§6.9) y progreso de los sets | El modelo 3D gira con el dedo o el stick derecho |
| 5 | **Capsule Lab** (v1.4) | Carrusel de los 6 niveles con vista previa 3D, comparativa y «Probar»; 3 tarjetas de mejora (Potencia, Alcance y Estabilidad) con el efecto actual y el siguiente, el coste y «Comprar ×1 / ×10 / Máx.» | Sin compras con Robux aquí |
| 6 | **Selección de cápsula** | Nivel equipado y skins que tienes; la skin cambia solo el aspecto | — |
| 12 | **Training Zone** (v1.4) | Botón ENTRENAR con el anillo de ritmo, barra de Bombeo, Fuerza y Alcance máximo, combo; lista de equipos (bloqueado, comprar o usar) y sus discos | Botón ≥ 120 px; R2 en mando |
| 13 | **Creature Sanctuary** (v1.4) | Huecos usados (n/30), Éter/s, Silo (horas fuera de línea), ampliar, modo edición, Visitar y Me gusta; ficha al tocar una criatura | Modo edición con rejilla y mando |
| 7 | **Índice de dimensiones (ancla)** | Tarjetas de cada mundo: progreso del bestiario, mejor zona alcanzada, Sobrecarga actual, «Destacada hoy» y llave/coste de las bloqueadas, con un vistazo a las futuras («Próximamente») | Es también el selector de destino |
| 8 | **Estadísticas** | Lanzamientos, Perfectos, mejor racha, distancia máxima, tiempo jugado, descubrimientos por rareza y criatura más rara | — |
| 9 | **Clasificaciones** | Pestañas: Éter/s, **Fuerza**, % de bestiario, criatura más grande (m), santuario más querido y descubrimientos de la semana. Global y del servidor | Datos con caché (§17) |
| 10 | **Descubrimientos** | Feed en vivo de grandes hallazgos (servidor y global), primeros descubrimientos mundiales y «Tus mejores momentos» (grabar o compartir el clip) | Botón «Compartir» = PromptShareCapture |
| 11 | **Ajustes** | Gráficos, efectos y accesibilidad (§12.6), audio por canal, **selector de idioma (Automático / English / Español)**, controles, privacidad (ocultar mi nombre en los anuncios globales) y códigos | El cambio de idioma se aplica al momento, sin reiniciar |

Además: modo edición de la base, ventana de visita, panel de probabilidades, notificaciones y el **modo cine** (oculta la UI, con una barra mínima para grabar).

### 13.3 Entrada unificada
- **Una sola capa de acciones** (ContextActionService o el sistema de *input actions*) que asigna teclado, táctil y mando.
- **Mando:**
  - navegación por GuiService.SelectedObject;
  - en cada pantalla, el foco inicial está definido y nunca queda atrapado;
  - las ayudas de botones cambian automáticamente al último dispositivo usado.
- **Pruebas** con el emulador de dispositivos de Studio: iPhone SE (pequeño), iPad, 1080p y 4K, más un mando real en la Fase 2.

### 13.4 Localización: inglés principal y español completo (decisión del propietario)

**Requisitos aprobados:**
- **Idiomas:** inglés como idioma principal y por defecto, y **español completo desde el lanzamiento**.
- **Elección de idioma:** detección automática y selector en Ajustes.
- **Alcance:** se traducen **todas** las interfaces, tutoriales, descripciones, notificaciones y cinemáticas.
- **Sistema centralizado,** pensado para añadir idiomas.

#### 13.4.1 Arquitectura (sistema propio y centralizado)
- **Catálogo de textos en el repositorio:**
  - `shared/Locale/en.luau` es la **fuente de verdad**; `shared/Locale/es.luau` contiene las traducciones.
  - Cada texto tiene una **clave estable** (por ejemplo, `ui.shop.title`, `reveal.odds_line`, `creature.C09.lore`, `tutorial.step3`), y nunca se escribe texto literal en la UI.
- **Módulo `Localization.luau`:**
  - `T(clave, parámetros)` con variables (`{name}`, `{odds}`), **plurales** (reglas de inglés y español), formato de números y de fechas por idioma.
  - Si falta una clave en español, **se usa el inglés y se registra el aviso**.
- **Cambio de idioma en caliente:** toda la UI está ligada a claves. Al cambiar de idioma se emite un evento y las pantallas se redibujan sin reiniciar.
- **Mensajes del servidor** (anuncios globales, avisos del chat, notificaciones): el servidor envía **la clave y los parámetros**, no texto. **Cada cliente lo muestra en su idioma**, así que en un mismo servidor cada jugador ve el anuncio de un Mítico en su idioma.
- **Relación con el sistema de Roblox:**
  - Nuestras ScreenGui llevan `AutoLocalize = false`, para que la traducción automática de Roblox no sobrescriba nuestros textos revisados.
  - El catálogo se puede **exportar a CSV o LocalizationTable** para usar el Translator Portal o la traducción automática de Roblox en idiomas futuros ✅ ([Roblox Docs](https://create.roblox.com/docs/production/localization)).
- **Pruebas automáticas (Lune), que fallan si:**
  - falta en español una clave que existe en inglés;
  - los parámetros `{...}` no coinciden;
  - hay claves que no se usan.
- **Modo de pseudolocalización (solo en desarrollo):** alarga todos los textos un 35 % y les añade acentos (por ejemplo, «[Ŝĥóp ŵíñðóŵ ···]»). Sirve para detectar textos cortados antes de traducir.

#### 13.4.2 Detección y selector
1. **Primera sesión:** se lee el idioma de la cuenta de Roblox del jugador (`Player.LocaleId` ✅). Si empieza por `es` (es-es, es-mx…), se usa español; en cualquier otro caso, inglés.
   - Roblox advierte que `LocaleId` puede ser un idioma que no admite internamente ✅ ([Roblox Docs](https://create.roblox.com/docs/reference/engine/classes/LocalizationService)). Por eso **cualquier valor desconocido usa el inglés**.
2. Se muestra una notificación breve: «Language: Español · Change in Settings / Cambiar en Ajustes».
3. **Selector en Ajustes:** «Automático / English / Español». La elección **se guarda en el perfil** y prevalece sobre la detección.
4. El selector muestra cada idioma **en su propio idioma** («English», «Español») y en la tipografía normal, nunca con banderas (el español no es un solo país).

#### 13.4.3 Contenido que se traduce

| Contenido | Se traduce | Nota |
|---|---|---|
| Toda la UI, botones, tutoriales, ayudas y avisos | ✅ | — |
| Descripciones y lore de criaturas y dimensiones | ✅ | — |
| Rarezas, tamaños y mutaciones | ✅ | Common/Común, Giant/Gigante, Aureate/Áurea… |
| Textos de las cinemáticas (títulos de revelación, «SEÑAL DESCONOCIDA», cuenta atrás de eventos) | ✅ | El **descifrado de glifos** termina en el nombre que corresponda en el idioma del jugador |
| Notificaciones del servidor y anuncios globales | ✅ | Por clave, en el cliente |
| Tienda: nombres y descripciones de los productos | ✅ | Los nombres de los productos de Roblox (MarketplaceService) también se localizan en la ficha |
| Ficha del juego en Roblox | Descripción ✅; nombre ❌ (marca) | Iconos y miniaturas **sin texto**, así sirven en los dos idiomas |
| **Nombres propios** (dimensiones, criaturas, Anomalías, Dr. Vex, skins) | ❌ si se aprueba **L1** | Ver abajo |
| Texto escrito por los jugadores (nombre del santuario) | ❌ | Solo pasa por el filtro de TextService |
| Voces | No hay voces en el lanzamiento | **Decisión deliberada:** evita doblar y deja todo el juego localizable con texto, efectos de sonido y música |

#### 13.4.4 Decisiones aprobadas (v1.2)
- **L1 ✅. Nombres propios en inglés en todos los idiomas:** dimensiones, criaturas, Anomalías, Dr. Vex y cápsulas. Se traduce todo lo demás, incluidas descripciones, lore, rarezas, tamaños y mutaciones. Así la comunidad comparte los mismos nombres en TikTok, en las búsquedas y en las wikis.
- **L2 ✅. Español neutro:** tuteo, sin «vosotros» y sin regionalismos. Un único texto para España y Latinoamérica.

#### 13.4.4-bis Términos nuevos de la v1.4 (propuesta L3)

| Inglés (fuente) | Español | Tipo |
|---|---|---|
| Training Zone · Creature Sanctuary · Capsule Lab | **Igual en inglés**, con un subtítulo descriptivo en el panel: «Zona de entrenamiento», «Santuario de criaturas», «Laboratorio de cápsulas» | Nombre propio (L3) |
| Pull-up Bar, Bone Kettlebell, Anchor Hoist… | Igual en inglés; la descripción se traduce («Barra de dominadas…») | Nombre propio (L3) |
| Amber Pod, Tide Runner, Drake Shell… · Mk I-VI | Igual en inglés | Nombre propio (L1) |
| Strength | Fuerza | Estadística |
| Max range | Alcance máx. | Estadística |
| Core Power · Range · Stability | Potencia · Alcance · Estabilidad | Mejora |
| Pump · Tired | Bombeo · Cansado | Estado |
| Rep · Weight plate · TRAIN | Repetición · Disco · ENTRENAR | UI |
| Slot · Habitat · Expansion · Ether Silo | Hueco · Hábitat · Ampliación · Silo de Éter | UI |
| Offline earnings | Ganancias sin conexión | UI |
| Visit · Like | Visitar · Me gusta | UI |

#### 13.4.5 Reglas de diseño para que quepa el español
- **El español ocupa un 20-30 % más** que el inglés 🔶. Todos los botones y paneles usan `AutomaticSize` y `TextScaled` con un tamaño mínimo legible, o un ancho reservado para el texto más largo.
- **Tipografías:** deben incluir **á é í ó ú ü ñ ¿ ¡**. Lo verificaré en el sprint de diciembre con las fuentes candidatas; si alguna de títulos falla, se cambia.
- **Probabilidades y números exactos con el formato de cada idioma:** «1 in 75,000,000» en inglés y «1 en 75.000.000» en español. La economía usa K/M/B/T en los dos (§10.2).
- **Ninguna imagen de la UI lleva texto incrustado** (regla para ChatGPT). Todo el texto es TextLabel y se traduce.

#### 13.4.6 Proceso de traducción
1. Yo escribo los textos en inglés (fuente) y en español a la vez, con contexto para cada clave (dónde aparece y cuál es su longitud máxima).
2. **Tú revisas el español** en la Fase 4, con una lista que se puede leer en el propio juego.
3. **Idiomas futuros:** el portugués de Brasil sería el siguiente candidato natural (mercado grande en Roblox 🟡), mediante el Translator Portal, traducción profesional o traducción automática revisada. No requiere cambiar el código.

---

## 14. Audio
- **Presupuesto 0 €:** solo audio con licencia de uso gratuito de la Creator Store de Roblox (revisando cada licencia) y efectos de sonido sintetizados por mí con Python. No se compran sonidos.
- **Música:** un tema por dimensión (≈60-90 s en bucle) más estratos de tensión para las revelaciones.
  - Fuentes: la **biblioteca de audio de Roblox** (con licencia para usar en Roblox) y, si el presupuesto lo permite, composiciones propias del propietario con herramientas gratuitas.
- **SFX propios:**
  - Generaré proceduralmente con Python (síntesis) subidas de tensión (*risers*), campanas, *whooshes*, «tics» de radio y graves.
  - Los sonidos de criaturas se crearán transformando grabaciones (cambio de tono, recortes) de la biblioteca de Roblox o de grabaciones propias. **Hay que verificar cada licencia.**
- **Límite de subida ✅:** 2.000 audios gratuitos cada 30 días con la cuenta verificada con ID y 100 sin verificar ([Roblox Docs](https://create.roblox.com/docs/audio/assets)). Algunos posts del foro dan cifras distintas, así que habrá que comprobarlo en la cuenta real. **Recomendación:** verificar la cuenta del propietario o del grupo.
- **Mezcla:** SoundGroups (Música, SFX, UI y Criaturas) con control independiente. La música se atenúa durante la revelación.

---

## 15. Identidad diferenciadora frente a la competencia

| | TFFA ✅🟡 | Snipe For Animals 🟡 | Throw An Egg Into Space 🟡 | Fall down a hole 🟡 | **Throw into Dimensions** 🔶 |
|---|---|---|---|---|---|
| Acción | Lanzar comida | Disparar con visor | Lanzar un huevo hacia arriba | Caer | Lanzar una cápsula **entre mundos** |
| Progresión de espacio | Zonas por color | Franjas de distancia | Capas de cielo | Anillos de suerte | **Mundos completos** con zonas-lugar, portales y Barrera |
| ¿Los mundos antiguos importan? | No | No | No | No | **Sí:** Ancla + Sobrecarga |
| Revelación | Ahorcado, contador y cinemáticas | Dados, tamaños y mutación | — | — | **Descifrado de glifos**, escalado con regla en metros, Eco/Invertida/Fractura y Anomalías «glitch» |
| Habilidad | Barra | Puntería | Barra | — | Barra con franja móvil, **racha de Perfectos** y tamaño |
| Colección | Corral con $/s | Corral con $/s | Mascotas | — | **Bestiario con investigación**, sets, récords en metros, **primeros descubrimientos mundiales** y base con hábitats y visitas |
| Monetización | **Suerte y potencia de pago** | Pase x2 de alcance y supuestos «Dice Upgrades» | ? | ? | **Solo cosméticos y comodidad social; probabilidades públicas** |
| Grind | Dominadas | Maniquí de entrenamiento | ? | ? | Sin minijuego de *grind*; mejoras con Éter |
| Para creadores | — | — | — | — | **Modo cine y compartir clips integrados** |

**Honestidad:** el bucle base es el del género (lanzar, revelar, coleccionar y mejorar). Eso es **bueno**, porque el jugador lo entiende en 3 s. La diferencia está en la **ejecución, la temática y la justicia**, no en reinventar el género. El riesgo de que se perciba como «otro clon» se combate con la presentación: tráiler, icono y TikTok deben enseñar **portales y mundos**, no una barra.

---

## 16. Nombre, marca e idioma de la marca

**Decisión del propietario:** el nombre oficial, el logotipo y la identidad de marca van **en inglés**, también para los jugadores hispanohablantes.

| Elemento | Valor |
|---|---|
| Nombre oficial | **Throw into Dimensions!** (idéntico en todos los idiomas) |
| Subtítulo de marca (propuesta) | «RIFT» en el logo. Opcional: lo decide el propietario al ver las propuestas de logo de ChatGPT |
| Logo | Solo en inglés. Es el **único texto incrustado en imágenes** permitido en todo el proyecto (§13.4) |
| Términos de marca (no se traducen) | Throw into Dimensions, The Rift, Dimensional Station, Ether (✦), los nombres de dimensiones, criaturas y Anomalías, y Dr. Vex. Así quedan si se aprueba L1 |
| Ficha de Roblox | Nombre en inglés en todos los idiomas; **la descripción se traduce al español** (la ficha admite nombre, descripción, icono y miniaturas por idioma ✅ ([Roblox Docs](https://create.roblox.com/docs/production/localization/manual-translations))) |
| Comprobación | Mi búsqueda web no encontró ningún juego de Roblox con ese nombre 🟡; hay que confirmarlo dentro de Roblox antes de publicar |

## 17. Arquitectura técnica

### 17.1 Entorno de trabajo
- **Repositorio nuevo y privado** (por ejemplo, `throw-into-dimensions`). El actual (`open-higgsfield`) es un proyecto Next.js que no tiene nada que ver; ahí solo guardo esta investigación.
- **Rojo** sincroniza el código del repositorio con Roblox Studio, y **Wally** gestiona los paquetes. Todo el código va en Git, con revisión antes de fusionar.
- **Limitación importante:** yo trabajo en un contenedor Linux en la nube, y **Roblox Studio solo funciona en Windows/Mac**. El flujo es este:
  1. Yo escribo y pruebo la lógica pura.
  2. Tú (o quien haga las pruebas) abres Studio con el plugin de Rojo, sincronizas, juegas y me mandas tus impresiones o vídeos.
  3. La importación de modelos y audio, y la publicación, se hacen desde Studio o con Open Cloud (opcional, con clave API).
- **Pruebas:** **Lune** ejecuta Luau fuera de Studio, así que puedo probar automáticamente en el contenedor las fórmulas, las probabilidades (que sumen 1), la economía y la serialización de datos.

### 17.2 Estructura del código (propuesta)

```
src/
  shared/                  (ReplicatedStorage)
    Config/                → Dimensions, Creatures, Rarities, Sizes, Mutations, Upgrades, Products, Events (SOLO datos)
    Odds.luau              → tiradas puras (testables) y cálculo de «1 en N»
    Formulas.luau          → distancia, suerte, ingreso, costes
    Net.luau               → definición de remotos
    Locale/en.luau, es.luau → catálogo de textos (EN = fuente de verdad)
    Localization.luau      → T(clave, parámetros), plurales, formato de números, idioma activo (§13.4)
  server/                  (ServerScriptService)
    PlayerDataService      → ProfileStore: carga, guardado y migraciones
    LaunchService          → valida la barra y calcula el resultado completo
    RollService            → RNG en el servidor (Random.new)
    EconomyService         → Éter/s, fuera de línea (con tope del Silo), compras
    SanctuaryService       → parcelas, huecos, ampliaciones, decoración, visitas y Me gusta (v1.4; sustituye a BaseService)
    TrainingService        → repeticiones, Bombeo, Fuerza, equipos y discos (v1.4)
    CapsuleService         → niveles de cápsula, Potencia, Alcance y Estabilidad, equipar (v1.4)
    BestiaryService        → investigación, sets, récords
    DiscoveryService       → primeros descubrimientos mundiales, feed global (MessagingService y MemoryStore)
    LeaderboardService     → OrderedDataStore con caché
    ShopService            → MarketplaceService y ProcessReceipt idempotente
    EventService           → Tormenta de la Grieta, dimensión destacada
    AnalyticsService       → embudo y eventos personalizados (API por verificar en el sprint de diciembre)
  client/                  (StarterPlayerScripts)
    InputController, LaunchController (barra), FlightDirector (trayectoria + cinta + cámara),
    RevealDirector (líneas de tiempo), UIController, SanctuaryController (criaturas que pasean, LOD),
    TrainingController (ritmo y animaciones), CapsuleLabController (vista previa y equipar), SettingsController,
    AudioController, CaptureController (modo cine y CaptureService)
assets/ (modelos, mallas y audio importados en Studio; referencias por ID en Config)
tools/  (simulador de economía y validadores de Config con Lune; script de vóxeles para el arte)
```

### 17.3 Autoridad del servidor y anti-trampas
1. El cliente pide `IniciarLanzamiento`. El servidor guarda la hora `t0`, la posición de la franja y la semilla, y responde.
2. El cliente suelta y envía `Soltar(potencia_vista)`. El servidor calcula **el rango de potencias posibles** a partir del tiempo transcurrido (con una tolerancia de latencia de unos 250 ms). Si la potencia enviada cae dentro del rango, la acepta; si no, la ajusta al valor válido más cercano.
3. El servidor calcula **todo**: distancia, dimensión, zona, suerte, rareza, especie, tamaño, metros y mutación. **Lo guarda en el perfil antes de responder**, para que no se pierda aunque el jugador se desconecte durante la animación.
4. El cliente solo **reproduce** el resultado.
5. **Límites:**
   - Un lanzamiento activo por jugador y un ritmo mínimo controlado por el servidor.
   - Límite de peticiones por remoto.
   - Cualquier valor del cliente se trata como sospechoso.
- **Entrenamiento (v1.4):**
  - El servidor guarda el Bombeo y la Fuerza y acepta como máximo 1,5 repeticiones por segundo.
  - La valoración del ritmo (Fallo, Bien o Perfecto) se comprueba con la hora de inicio de la serie que da el servidor, con la misma tolerancia que la barra.
  - Las compras de equipos, discos, cápsulas y mejoras se validan en el servidor.
- **Fuera de línea (v1.4):** el tiempo se calcula solo con la hora del servidor al guardar y al cargar. El cliente no envía ninguna hora.
- **Riesgo residual aceptado:** un bot podría acertar siempre el Perfecto. Su ventaja se limita a tamaños y rachas, y el patrón es detectable con estadísticas (por ejemplo, 100 % de Perfectos durante horas).

### 17.4 Vuelo sin física («cinta de correr»)
- El escenario de vuelo es **local de cada cliente**, en una zona aislada del mapa (por ejemplo, a gran altura).
- La cápsula se queda cerca del origen y **los módulos del mundo se desplazan** hacia ella, reciclándose con un *pool* de 6 módulos por dimensión.
- **Así se evitan** los errores de coma flotante a 36 km y la carga de mundos gigantes en memoria, y el vuelo dura lo que diga el servidor.
- Los demás jugadores solo ven una estela que sale del Muelle (barato).

### 17.5 Datos
- **ProfileStore:** perfiles con bloqueo de sesión.
- **Datos guardados:**
  - Éter, mejoras, dimensiones y ancla.
  - Criaturas: identificador, especie, tamaño, metros, mutación y fecha. Las expuestas y la contención, con tope.
  - Bestiario por especie: copias, mejor tamaño y mutaciones (máscara de bits).
  - Cosméticos y equipados, disposición de la base, ajustes y estadísticas.
  - Recibos procesados y versión del esquema (con migraciones).
- **Nuevo en la v1.4:**
  - Fuerza, equipo actual y discos de cada equipo, y Bombeo.
  - Nivel de cápsula y niveles de Potencia, Alcance y Estabilidad.
  - Huecos, ampliaciones, Silo y decoración del santuario.
  - `lastOnline`, la hora del servidor al guardar.
  - Migración del prototipo 0.1.0: el nivel de Motor se convierte en la Fuerza equivalente (misma distancia), el Sintonizador en Potencia y el Estabilizador en Estabilidad.
- **Tamaño estimado:** con 400 criaturas, menos de 100 KB por perfil 🔶, muy lejos del límite de 4 MB por clave.
- **Primeros descubrimientos mundiales:** una clave de DataStore por especie, escrita con `UpdateAsync`, que solo guarda si la clave está vacía (operación atómica).
- **Clasificaciones:** OrderedDataStore, actualizadas cada pocos minutos con caché para respetar los límites de peticiones.
- **Feed global:** MessagingService con MemoryStore como respaldo de los últimos N.
- **Compras:** `ProcessReceipt` idempotente (no se entrega dos veces) y la propiedad del cosmético se guarda en el perfil.

### 17.6 Rendimiento (estilo híbrido)
> **v1.3 (vóxel), medido en los datos generados:**
> - Criaturas: de 134 a 588 piezas (Ptero-Pip 134 · Volcanorex 588); cápsula 226.
> - Mapa de Primordial Isle: unas 16 400 piezas, construidas en cada cliente.
>
> **Pendiente:** medir el FPS en Studio y en un móvil de gama media. Si no llega a 30 FPS, cada modelo vóxel se exporta como una MeshPart, con Blender y sin coste.
> La tabla de abajo (triángulos y atlas) es de la v1.2 y queda como referencia.


| Objetivo | Valor 🔶 |
|---|---|
| FPS | 60 en PC y ≥ 30 en móviles de gama baja |
| Triángulos por criatura | Común ≤ 3.000 · Raro/Épico ≤ 5.000 · Legendario ≤ 8.000 · Mítico/Anomalía ≤ 10.000 (Roblox admite hasta unos 20.000 por malla ✅ [Roblox Docs](https://create.roblox.com/docs/onboarding/artists)) |
| Cápsula | ≤ 1.500 triángulos |
| Texturas | **Un atlas de paleta compartido por dimensión** (512×512 de color y 256×256 de rugosidad) para sus 10 criaturas. Así se ahorra mucha memoria y se mantiene coherente la paleta. Roblox sirve automáticamente una resolución menor en dispositivos con poca memoria ✅ ([Roblox Docs](https://create.roblox.com/docs/art/modeling/texture-specifications)) |
| Brillos y emisión | Material Neon y Bloom en las piezas separadas (gemas, grietas de lava, núcleo de la cápsula) |
| Bases de otros jugadores | StreamingEnabled y animación solo de lo cercano (§6.8) |
| Escenario de vuelo | Local de cada cliente, con un *pool* de 6 módulos por dimensión y vegetación instanciada de pocos triángulos |
| Memoria del cliente | Se medirá en el móvil del propietario en la Prueba de Conversión 3D y en la Fase 1 |
| **Creature Sanctuary (v1.4)** | 240 criaturas en un servidor lleno: **es obligatorio pasar las criaturas a MeshParts** (unas 10 piezas por criatura) y usar nivel de detalle por distancia (§8.2.5) |

### 17.7 Captura y compartir ✅ (requiere verificarlo en directo)
- CaptureService permite:
  - grabar vídeo con `StartVideoCaptureAsync` y `StopVideoCapture`;
  - guardarlo en la galería con `PromptSaveCapturesToGallery`;
  - **abrir el menú nativo de compartir** con `PromptShareCapture` ([Roblox Docs](https://create.roblox.com/docs/reference/engine/classes/CaptureService)).
- Roblox Moments habla de clips de hasta 30 s ([DevForum](https://devforum.roblox.com/t/roblox-moments-a-new-era-of-user-generated-discovery-for-experiences-and-gameplay-is-here/3919813)) y hay una Upload API en beta ([DevForum](https://devforum.roblox.com/t/beta-content-sharing-apis-use-upload-api-and-recommendations-api-to-drive-discovery-and-engagement/4065417)).
- **Plan:** desde Legendario, ofrecer «¿Guardar este momento?» al final de la revelación. Es opcional y sin interrumpir.

---

## 18. Dirección artística y conversión de imágenes 2D a modelos 3D

### 18.0 Estilo vóxel definitivo (v1.3) — sustituye a §18.1-18.7 salvo donde se indique

#### 18.0.1 Decisión
El propietario fija el **vóxel** como estética definitiva:
- **Fuentes:** los tres vídeos de referencia (`referencias-visuales/00-videos-originales/`) y la hoja vóxel de ChatGPT (`01-estilo-voxel-definitivo/`).
- **Uso de las imágenes *low-poly* y de vinilo:** solo como referencia de concepto, color, distribución de mapas y composición.
- **Originalidad:** no se copian personajes ni recursos de otros juegos.

#### 18.0.2 Biblia de estilo vóxel
1. **Criaturas cúbicas con personalidad:**
   - vóxel de 0,25 studs;
   - ojos grandes de 2×2 con un punto de brillo;
   - proporciones achatadas y cabezas grandes en las comunes;
   - **sombreado por vóxel**, con una variación ligera de tono para que no parezcan planas.
2. **Jerarquía por rareza:**

| Rareza | Tamaño base | Detalle y efectos |
|---|---|---|
| Común / Poco común | 0,9-1,6 m | Pocos colores y silueta simple. Revelación corta |
| Raro | 1,1-2,0 m | Color de acento y rayos en la revelación |
| Épico | 2,4-2,6 m | Piezas **Neon** (rayos y cristales), pantalla oscurecida y anillo |
| Legendario | 6,5 m | Lava Neon, órbita de cámara, rugido, haz de luz y confeti |
| Mítico | 12 m | Todo lo anterior y «latido» triple antes de revelarse |

3. **Tamaños:** se escala el modelo entero (`Model:ScaleTo`): Normal 0,9-1,1 · Big 1,3-1,7 · Huge 2-2,8 · Giant 3,2-4,5 · Colossal 5-7 · Titanic 8-12. Cada salto de tamaño tiene su propio cartel en la revelación.
4. **Mutaciones**, cada una con un aspecto claramente distinto:
   - **Aureate:** oro metálico y destellos.
   - **Echo:** dos copias fantasma que siguen a la criatura.
   - **Inverted:** colores invertidos con contorno blanco.
   - **Prism:** el tono va cambiando como un arcoíris.
   - **Rift:** piezas desplazadas, contorno magenta y partículas oscuras.
5. **Escenarios:**
   - Terreno en bloques escalonados de colores vivos.
   - Recorrido horizontal **por zonas**, con una pista violeta de bordes neón.
   - Arcos de zona y postes de distancia cada 50 m.
   - Props vóxel: palmeras, helechos, rocas, cristales, setas, huesos, barco.
6. **Interfaz:**
   - Fuentes gruesas (Luckiest Guy y Fredoka One).
   - Contorno negro.
   - Números grandes.
   - Botones con degradado y efecto de «aplastado» al pulsarlos.

#### 18.0.3 Proceso de producción (0 €)

| Paso | Quién | Herramienta |
|---|---|---|
| 1. Referencia (concepto, colores, vistas) | ChatGPT | — |
| 2. Modelado vóxel por código (cajas, simetría, elipsoides), con grupos articulados | Claude | Python (`tools/voxel/creatures.py`, `props.py`, `mapgen.py`) |
| 3. Fusión de vóxeles (*greedy meshing*) en el mínimo de piezas y exportación a Luau | Claude | `tools/voxel/build.py` |
| 4. Vista previa de **la misma geometría**, para revisarla sin Studio | Claude | Blender (gratuito) |
| 5. Construcción en el juego (Parts, Motor6D) y animación procedural | Claude | Luau (`Voxel.luau`, `Creatures.luau`) |
| 6. Capturas y vídeos en Roblox Studio, PC y móvil | Propietario | Roblox Studio |
| 7. Revisión visual y correcciones | ChatGPT → Claude | — |

#### 18.0.4 Qué pasa con la PC3D
En vóxel, la conversión de 2D a 3D es **directa**: el modelo se construye a mano por código a partir de la referencia, sin mallas, texturas ni pesado de huesos. El riesgo de fidelidad de la v1.2 desaparece en gran parte.

La PC3D se sustituye por la **revisión visual en Studio** de las 10 criaturas de Primordial Isle (§19.0). Si ChatGPT aprueba el resultado, se piden las referencias de la siguiente dimensión por lotes pequeños.

> **§18.1 a §18.7: histórico de la v1.2 («Faceted Vinyl»).** Se mantienen como registro de la decisión y como guía de color y composición. Ya no son las reglas de producción.


### 18.1 Análisis de la ronda A de ChatGPT (3 estilos)

| Estilo | Lo que funciona | Problemas | Decisión |
|---|---|---|---|
| 1. Vóxel | Fácil de producir | Parece Minecraft y muy cuadriculado: es lo que el propietario quiere evitar | ❌ Descartado |
| 2. *Low-poly* estilizado | Aspecto imponente y «premium» en el dragón; las facetas dan carácter a cuernos, garras y alas | En las criaturas monas, las facetas en la cara se ven duras | ✅ Para lo **imponente** |
| 3. Juguete de vinilo | Chomplet queda adorable y coleccionable; ojos grandes con brillo | Si todo fuera liso, los legendarios perderían fuerza | ✅ Para lo **adorable** |

**Observaciones al detalle (las tendrá en cuenta ChatGPT en la siguiente ronda):**
1. **Aurelion es casi idéntico en las filas 2 y 3:** ChatGPT ya lo dibujó facetado incluso en el estilo «vinilo», y solo Chomplet cambió. **El híbrido surge de forma natural:** vinilo para lo adorable, facetas para lo imponente. Lo convierto en regla (§18.2).
2. **Los tres escenarios conservan bloques cúbicos** (suelo de hierba y tierra en cubos, colinas escalonadas). Contradice la dirección «nada de cuadrícula». Hay que pedirlo explícitamente: «no voxels, no cubes, no stepped terraces».
3. **La cápsula es coherente en las tres versiones** y se lee bien: carcasa gris, aletas violetas, núcleo de cristal cian y propulsor azul. Se parece algo a un misil. **Propuesta opcional:** morro más redondeado y un anillo dimensional para que se lea como «cápsula» y no como «arma».
4. **El portal-cráneo con vórtice de lava** es espectacular y encaja con Primordial Isle. Es reproducible (§18.3).
5. **Iluminación:** los renders de ChatGPT simulan iluminación global, oclusión suave y brillos tipo estudio. **Roblox es tiempo real** y no lo iguala del todo, sobre todo en móvil. Ver la fidelidad esperable (§18.4).

### 18.2 Biblia de estilo «Faceted Vinyl» (reglas)
1. **Superficies orgánicas y monas = vinilo:** volúmenes redondeados, biseles suaves, sombreado suave y brillo satinado (rugosidad 0,3-0,4).
2. **Elementos duros = facetas limpias:** cuernos, garras, dientes, púas, cristales, gemas, placas de armadura, huesos del ala, rocas.
3. **Escala por rareza (jerarquía visual):**

| Rareza | Vinilo / facetas | Proporciones | Detalle |
|---|---|---|---|
| Común y Poco común | ~80 / 20 | Chibi: la cabeza ocupa un 40-50 % de la altura y los ojos son grandes y redondos | Pocas piezas, colores amables |
| Raro y Épico | ~50 / 50 | Intermedias | Accesorios naturales (cresta, placas) y un color de acento |
| Legendario y Mítico | ~30 / 70 | Imponentes, más grandes y con mirada intensa | Armadura, gemas y **piezas brillantes** (Neon); silueta compleja |
| Anomalías | Rompen las reglas | — | *Glitch*, blanco plano, cromo |

4. **Color:** zonas de color plano con como máximo un degradado suave, **sin ruido de textura**. Paleta de ≤ 12-16 colores por criatura, extraídos del atlas de su dimensión.
5. **Ojos:** pieza separada con un brillo fijo pintado. Las criaturas comunes llevan ojos de «juguete»; las legendarias, ojos más estrechos y fieros.
6. **Escenarios:** rocas y acantilados facetados; vegetación estilizada de hojas grandes y suaves; agua estilizada; **sin cubos ni terrazas**; profundidad mediante capas de niebla atmosférica.
7. **Portales:** marco grueso facetado temático, con un vórtice animado y emisivo.

### 18.3 Cómo se reproduce cada elemento en Roblox (0 €)

| Elemento de la imagen | Técnica en Blender | Técnica en Roblox Studio y Luau |
|---|---|---|
| Cuerpo de vinilo liso | Volúmenes primitivos unidos y remallados, con sombreado suave y biseles | MeshPart, SurfaceAppearance (atlas de color y rugosidad 0,3-0,4), iluminación Future y reflejos del cielo (EnvironmentSpecularScale) |
| Facetas | Diezmado controlado y sombreado plano en las piezas duras | Las normales exportadas conservan las facetas |
| Oclusión y degradados suaves | **Horneo** (*bake*) de la oclusión ambiental y los degradados en el atlas | La textura aporta la sombra suave que el tiempo real no calcula |
| Ojos con brillo | Esfera separada con textura de iris y brillo | MeshPart con un hueso propio para el parpadeo |
| Gemas, lava y núcleo brillantes | Piezas separadas | Material **Neon**, Bloom y PointLight |
| Cristal del núcleo de la cápsula | Tubo separado | Material Glass o transparencia, con un cilindro Neon dentro |
| Propulsión y estelas | — | Beams con textura que se desplaza y ParticleEmitter con *flipbook* |
| Vórtice del portal | Disco con espiral | Disco que gira por script; Beams en espiral; partículas; luz; borde Neon. **Texturas de VFX generadas por mí con Python** (originales y gratis) o pedidas a ChatGPT |
| Rocas, palmeras, helechos, volcán | **Kit modular procedural en Blender** (rocas facetadas, hojas, troncos) | MeshParts reutilizables, sin Terrain cuadriculado |
| Agua estilizada | Malla del plano y de la línea de espuma | Malla con textura que se desplaza y transparencia (el agua del Terrain de Roblox es realista y no encaja) |
| Cielo y nubes | Nubes *low-poly* como mallas | Sky con texturas propias (degradado), Atmosphere y nubes en malla |
| Iluminación por dimensión | — | Ajustes de Lighting, Atmosphere, ColorCorrection, Bloom y SunRays guardados como datos y transiciones en cada portal |

### 18.4 Fidelidad esperable frente a las imágenes de ChatGPT 🔶

| Aspecto | PC | Móvil |
|---|---|---|
| Silueta y proporciones | ~90 % (se mide, §18.7) | Igual |
| Paleta de colores | Alta | Alta |
| Patrón de facetas | Mismo estilo, no idéntico faceta a faceta | Igual |
| Iluminación, sombras suaves y brillos | ~70-80 % (oclusión horneada y reflejos) | ~50-60 % (Roblox simplifica la iluminación en móvil) |
| Brillos, emisión y VFX | Alta (Neon y Bloom) | Media-alta |
| **Impresión general** | «Es el mismo juego que el concepto» | «Es el mismo juego, más sencillo» |

Lo honesto: **ningún juego de Roblox iguala un render de concepto con iluminación global.** El objetivo es que el jugador reconozca exactamente la misma criatura, con el mismo encanto, y que el juego se vea igual o mejor que los competidores en movimiento, con cámara, partículas y luces. **Los renders de ChatGPT son la referencia del diseño, no una promesa de píxeles.**

### 18.5 Proceso de producción a 0 € (quién hace qué)
1. **ChatGPT:**
   - concepto aprobado;
   - hoja de vistas ortográficas (frente, lateral, espalda y arriba);
   - hoja de piezas y materiales con la paleta;
   - hoja de poses y expresiones.
2. **Claude, con Blender en Python y sin pantalla, en el entorno de desarrollo en la nube.** **Verificado hoy:** Blender 5.3.1 se instala gratis, renderiza con Cycles en la CPU y exporta FBX, glTF y OBJ ✅ (prueba propia).
   1. Carga las vistas ortográficas como planos de referencia y construye la forma con volúmenes ajustados a las siluetas.
   2. Une y remalla el cuerpo de vinilo; modela las piezas facetadas por separado; reduce los triángulos al presupuesto.
   3. Crea el UV hacia el atlas de paleta de la dimensión y hornea la oclusión y los degradados.
   4. Ajusta el esqueleto plantilla y pesa la malla automáticamente.
   5. **Genera una hoja de comparación**: la referencia y su render, lado a lado, desde los mismos ángulos. Además, **mide automáticamente cuánto coinciden las siluetas** (porcentaje de superposición), para que la fidelidad no dependa solo de mi opinión.
   6. Exporta el FBX o glTF con sus texturas.
3. **El propietario, en Roblox Studio** (yo no puedo ejecutar Studio, que solo funciona en Windows o Mac):
   - importa el modelo (3D Importer) y las texturas;
   - sincroniza los scripts con Rojo;
   - hace capturas en el **«Estudio fotográfico»**, una escena de prueba que preparo con cámaras e iluminación fijas;
   - prueba en su móvil con un lugar de pruebas privado (gratis).
4. **Claude:** animación procedural en Luau, VFX y ajustes de material a partir de las capturas.

**Aceleradores opcionales (gratuitos), solo si la prueba los necesita:**
- **Modelos abiertos de imagen a 3D con licencia permisiva** (por ejemplo, TripoSR, de licencia MIT). Darían una malla base para limpiar en Blender.
  - Se evitan las licencias que excluyen la UE o prohíben el uso comercial; por ejemplo, la licencia comunitaria de Hunyuan3D excluye la UE.
  - En este entorno no hay GPU, así que sería un proceso lento en la CPU.
- **Cube 3D de Roblox** (gratuito): **solo genera a partir de texto**, no de imágenes ✅ ([DevForum](https://devforum.roblox.com/t/beta-cube-3d-generation-tools-and-apis-for-creators/3558947)). Útil para objetos sueltos del escenario, no para reproducir criaturas concretas.

### 18.6 Dificultades técnicas identificadas

| # | Dificultad | Riesgo | Solución |
|---|---|---|---|
| 1 | Las vistas de ChatGPT pueden no coincidir entre sí | Medio-alto | Pedir las 4 vistas en una sola imagen; la medición de siluetas lo detecta; regenerar la vista concreta |
| 2 | El patrón exacto de facetas no se puede copiar «a mano» | Medio | Estilo equivalente; cortes manuales en las zonas clave (cara, pecho, alas) |
| 3 | Membranas de ala finas (se ven por un lado y por el otro no) | Medio | Modelarlas con grosor mínimo |
| 4 | Diferencia de iluminación entre el render y el tiempo real, sobre todo en móvil | Alto | Oclusión y degradados horneados, color de borde aclarado en la textura y ajustes de iluminación por dimensión. Se acepta parte de la diferencia (§18.4) |
| 5 | Coste de las mallas con huesos en móvil cuando hay muchas criaturas en las bases | Medio-alto | Animar solo lo cercano y visible; límite de huesos; pose estática a distancia |
| 6 | Memoria de texturas con 65 criaturas | Medio | Un atlas compartido por dimensión |
| 7 | Importar muchos modelos y texturas a Studio | Medio | Paquetes glTF con varias piezas; lista de importación; más adelante, importación automática con Open Cloud (gratis, pero necesita una clave API y permitir ese dominio en la red) |
| 8 | **Yo no puedo ejecutar Roblox Studio** | Seguro | Estudio fotográfico con protocolo fijo; rondas cortas de 15-30 min de capturas por parte del propietario |
| 9 | Facetas en caras monas que dan aspecto duro | Bajo | Regla: las caras siempre en vinilo |
| 10 | Escenarios grandes con mucha vegetación en móvil | Medio | Mallas reutilizadas, follaje de pocos triángulos, *pool* de módulos, streaming |
| 11 | Coherencia de estilo entre 65 criaturas generadas en distintas sesiones de ChatGPT | Medio | La biblia de estilo y las criaturas aprobadas se adjuntan en cada sesión; mis atlas de paleta por dimensión unifican el color en 3D |

### 18.7 Prueba de Conversión 3D (PC3D): requisito antes de producir las 65 criaturas
- **Objetivo:** demostrar que puedo reproducir fielmente en Roblox **una criatura común, una de alto nivel y la cápsula**, y medir cuánto tiempo cuesta, **antes** de pedir cientos de imágenes.
- **Sujetos y orden:**
  1. **Cápsula dimensional** (superficie dura; la más fácil; valida el proceso de principio a fin).
  2. **Chomplet** (Común; vinilo).
  3. **Aurelion** (el dragón del concepto; facetado, con alas, cuernos y gemas). Es Mítico, un nivel por encima de Legendario, y **es el caso más difícil**. Lo propongo porque ya tiene concepto y porque, si sale bien, cualquier Legendario saldrá. Si prefieres un Legendario estricto, la misma prueba sirve con Volcanorex.
- **Entregables por modelo:**
  - hoja de comparación (referencia frente a render) con la medida de silueta;
  - triángulos, texturas y huesos;
  - FBX o glTF listo para importar;
  - escena «Estudio fotográfico» con animación procedural (reposo y movimiento firma);
  - registro de horas invertidas.
- **Criterios de aprobación:**

| Criterio | Umbral |
|---|---|
| Coincidencia de silueta, vistas frontal y lateral | ≥ 85 % (medida automática) |
| Triángulos | Cápsula ≤ 1.500 · Chomplet ≤ 3.000 · Aurelion ≤ 10.000 |
| Texturas | Atlas de 512×512 (color) y 256×256 (rugosidad) |
| Huesos | Chomplet ≤ 20 · Aurelion ≤ 45 |
| Studio | Se importa sin errores y se ve bien en el Estudio fotográfico |
| Valoración del propietario | ≥ 8/10 en **fidelidad** y ≥ 8/10 en **belleza** |
| Móvil del propietario | 20 Chomplets y 1 Aurelion animados en pantalla a ≥ 30 FPS |
| Tiempo de producción (extrapolado) | Común ≤ 3 h y Legendario/Mítico ≤ 8 h de mi trabajo 🔶. Si es más, se replantea el plan |

- **Si no se aprueba**, alternativas en orden:
  1. pedir más vistas o detalle a ChatGPT;
  2. probar una malla base de imagen a 3D con licencia MIT;
  3. simplificar el estilo (más vinilo y menos facetas);
  4. con el presupuesto del mes que viene, valorar un artista 3D **solo** para los 6 Míticos y las 5 Anomalías.

## 19. Plan de desarrollo por fases (v1.3)

### 19.0 Estado del desarrollo (14 dic 2026)

**Hecho: prototipo 0.1.0** en `throw-into-dimensions/`. El proyecto Rojo genera el lugar `build/ThrowIntoDimensions.rbxlx`.

- **Mapa de Primordial Isle:**
  - plaza de lanzamiento con 6 plataformas y 6 pedestales por jugador;
  - portal con vórtice;
  - recorrido de 1000 m con 5 zonas, río con cascadas, volcán y cráter;
  - barrera dimensional con la vista previa de Buccaneer Seas.
- **Las 10 criaturas vóxel**, articuladas y animadas, y la cápsula.
- **Lanzamiento con autoridad del servidor:**
  - barra con franja dorada, PERFECT y racha;
  - vuelo con cámara, carteles de zona y contador de distancia;
  - choque y sobrecarga.
- **Revelación por niveles** (§12.3):
  - siluetas, tarjeta con descifrado de glifos y «1 entre N»;
  - carteles de tamaño;
  - barrido de mutación;
  - insignia de NUEVO.
- **Juego y progreso:**
  - tiradas de rareza, tamaño y mutación;
  - ingreso por segundo y exposición automática de las 6 mejores criaturas en la base;
  - mejoras de Motor, Afinador y Estabilizador;
  - Bestiario, Probabilidades y Ajustes;
  - guardado con DataStore.
- **Idiomas:** inglés y español completos (109 claves), con detección automática y selector.
- **Panel DEV** (solo en Studio) para forzar rarezas, tamaños y mutaciones al grabar vídeos.
- **Comprobaciones automáticas:**
  - compilación de los 26 módulos;
  - linter;
  - referencias entre módulos;
  - 355 pruebas de lógica, incluido un Monte Carlo de 400 000 tiradas que coincide con las tablas.

**Pendiente:**

1. **El propietario abre el lugar en Studio**, juega y graba las capturas y vídeos de la lista del `README.md`, más el FPS y los errores de *Output*.
2. Corrijo lo que salga en Studio.
3. ChatGPT revisa la calidad visual.
4. **Siguiente bloque (v1.4):**
   - migrar el prototipo al nuevo modelo: la Fuerza sustituye al Motor y la cápsula pasa a tener tres mejoras;
   - **Training Zone** con la Pull-up Bar y el Bone Kettlebell;
   - **Capsule Lab** con Mk I y Mk II, vista previa y animación de equipamiento;
   - **Creature Sanctuary** con criaturas que pasean, Éter fuera de línea y visitas;
   - conversión de las criaturas vóxel a MeshParts (§8.2.5);
   - lobby que una las tres instalaciones;
   - audio gratuito de la Creator Store y pruebas en móvil.

**Lo que no se ha comprobado todavía:**
- el comportamiento real en Roblox;
- el rendimiento;
- el aspecto final con la iluminación de Roblox.

Las vistas previas de Blender muestran la misma geometría, pero **no son capturas de Roblox**.

> §19.1 a §19.3 son el plan de la v1.2. Sigue valiendo, con dos cambios: la «línea A» (PC3D) pasa a ser la revisión visual en Studio y la Fase 1 ya está empezada.


### 19.1 Condiciones
- **0 €** hasta que haya presupuesto. Herramientas: Roblox Studio, Blender, Luau, Python, Rojo y Lune (todas gratuitas) y Claude Code. ChatGPT genera todas las referencias visuales.
- No se compran modelos, animaciones, sonidos ni plugins, y no hay publicidad.
- **No se producen las 65 criaturas hasta aprobar la PC3D.**

### 19.2 Plan de diciembre (sprint a 0 €)
Para aprovechar diciembre propongo **dos líneas en paralelo**. La línea B necesita tu permiso (**G1**), porque la regla anterior era no programar hasta aprobar la estética. Esos sistemas no dependen del arte, así que no se pierde nada si luego cambia el estilo.

| Semana | Línea A: Prueba de Conversión 3D (arte) | Línea B: sistemas base y greybox (código, si apruebas G1) | Tareas del propietario |
|---|---|---|---|
| **15-21 dic** | ChatGPT entrega el **paquete PC3D** (14 imágenes, ver el documento de recursos visuales). Yo preparo el kit de Blender (materiales, ojos, comparador de siluetas, exportación) y modelo la **cápsula** y **Chomplet** | Repositorio privado con Rojo; datos de configuración; probabilidades y economía con pruebas automáticas; **sistema de localización EN/ES**; barra de lanzamiento con validación en el servidor | Instalar Roblox Studio y el plugin de Rojo; crear un lugar de pruebas privado; importar la cápsula y hacer las primeras capturas |
| **22-28 dic** | **Aurelion**; Estudio fotográfico; animación procedural; primeras pruebas en móvil | Greybox del bucle: lanzar → vuelo con cinta → portal → aterrizaje → revelación (Común y Legendaria) con la cápsula y Chomplet reales | Capturas del Estudio fotográfico; probar en el móvil; valorar la fidelidad |
| **29 dic-4 ene** | **Informe de la PC3D** y **aprobación de la estética definitiva (D7)** | **Prototipo jugable a 0 €:** bucle completo en Primordial Isle (greybox) con base, mejoras, guardado, inglés y español, y las criaturas de la prueba | Jugar el prototipo y dar opiniones; publicar los primeros clips |

**Objetivo de diciembre:** un **prototipo jugable** con el bucle principal y los tres modelos de la prueba, y la estética definitiva aprobada o con la corrección necesaria identificada.
**Riesgo:** las fiestas. Tus pruebas en Studio son el cuello de botella; con 2-3 sesiones de 30 minutos por semana es suficiente.

### 19.3 Fases después de diciembre

| Fase | Duración 🔶 | Contenido | Hito |
|---|---|---|---|
| **1. Vertical slice: Primordial Isle** | 3-4 semanas (enero; +1 semana por la v1.4) | ChatGPT produce el lote de D1 y las referencias de las tres instalaciones. Las 10 criaturas reales, el entorno de D1, todas las revelaciones, la UI principal, EN y ES, y el **lobby con Training Zone (2 equipos), Capsule Lab (Mk I-II) y Creature Sanctuary** | Prueba con 5-10 personas y clips en TikTok |
| **2. Prototipo interno: 3 dimensiones** | 3 semanas | Buccaneer Seas, Dragonhold, Anomalías A1-A3, equipos 3-4, Mk III, ampliaciones y Silo del santuario, y los sistemas completos (§20) | Prueba interna de 4 h en los dos idiomas |
| **3. Dimensiones de lanzamiento 4-6** | 3-4 semanas | Pharaoh's Curse, Olympus Heights, Starfall Void y A4-A5, con sus equipos (5-7) y cápsulas (Mk IV-VI) | Partida de 6 dimensiones; plan B S1 si hay retraso |
| **4. Pulido, tienda y lanzamiento suave** | 2 semanas | Tienda cosmética, optimización, revisión del español, icono y miniaturas | KPI del lanzamiento suave (§23) |
| **5. Lanzamiento y operación** | Continua | Promoción orgánica, actualizaciones cada 2-3 semanas y anuncios solo si hay presupuesto y los KPI lo justifican | Decisiones con datos |

**Plazo** 🔶: si la PC3D se aprueba a principios de enero, el lanzamiento público caería entre **finales de marzo y mediados de abril de 2027**.
**v1.4:** las tres instalaciones añaden unas **2 semanas** en total: 1 en la Fase 1 y el resto repartido en las Fases 2 y 3. El plazo realista pasa a ser **de mediados a finales de abril de 2027** 🔶.
**Lo que cambiaría el presupuesto del mes que viene:** no cambia el plan por defecto. Solo se invierte donde la PC3D o las métricas demuestren una necesidad (§22).

## 20. Alcance: prototipo interno frente a lanzamiento público

| Elemento | Prototipo interno | Lanzamiento público |
|---|---|---|
| Dimensiones | 3 | **6** |
| Criaturas | 30 y 3 Anomalías | **60 y 5 Anomalías (65)** |
| Tamaños y mutaciones | 6 y 5 | 6 y 5 |
| Ancla, Sobrecarga y Barrera | ✅ | ✅ |
| Llaves | ✅ (hasta la llave de D3) | ✅ (hasta la de D6) |
| **Training Zone** (v1.4) | Pull-up Bar y 3 equipos (D1-D3), discos y Bombeo | Los 7 equipos |
| **Capsule Lab** (v1.4) | Mk I-III, Potencia, Alcance y Estabilidad, vista previa y equipar | Mk I-VI |
| Bestiario, investigación, sets, récords y primeros descubrimientos | ✅ | ✅ |
| **Creature Sanctuary** (v1.4): criaturas vivas, hábitats y bioma | 3 hábitats, unas 10 decoraciones, 1 ampliación y Silo hasta 4 h | 6 hábitats, unas 20 decoraciones, 5 temas, 3 ampliaciones y Silo hasta 8 h |
| Éter fuera de línea y visitas en el servidor | ✅ | ✅ |
| 11 pantallas en PC, móvil, tableta y mando | ✅ | ✅ |
| **Idiomas** | **EN y ES completos** | **EN (por defecto) y ES completos**, con selector y detección automática |
| Tormenta de la Grieta y dimensión destacada | ✅ | ✅ |
| Tienda | Desactivada (solo pruebas) | 20-25 cosméticos, Fundador, Estudio de Creador y servidor privado |
| Modo cine y compartir clips | Básico | Completo |
| **No entra en el lanzamiento** | — | Intercambio, cooperativo, visitas entre servidores, clanes, mutaciones combinadas, suscripción, Rewarded Video (pendiente de D11), Pase Dimensional (llega en la primera actualización), Glacier Realm y otros idiomas (la estructura ya está preparada) |

## 21. Promoción orgánica (0 €): TikTok y YouTube Shorts, primero en inglés

### 21.1 Principios
- **Sin publicidad de pago** hasta que haya presupuesto **y** el lanzamiento suave demuestre retención (D1 ≥ 25 %).
- **El inglés primero:** cuenta principal en inglés, título, miniaturas y tráileres en inglés. El español es secundario y reutiliza los clips.
- **Construir en público desde diciembre:** cuando se lance el juego ya habrá audiencia, en lugar de empezar de cero.
- **Medir:** retención de los vídeos, guardados, comentarios que preguntan por el juego y visitas al juego. **Las visualizaciones por sí solas no son éxito.**

### 21.2 Cuentas (gratuitas)

| Plataforma | Idioma | Uso | Cuándo |
|---|---|---|---|
| TikTok principal | Inglés | Devlog, revelaciones, actualizaciones y eventos | **Diciembre** |
| YouTube (Shorts) | Inglés | Las mismas piezas que en TikTok, con título y descripción en inglés | **Diciembre** |
| TikTok secundario | Español | Devlog personal en español y clips con textos en español | Enero (cuando haya juego que mostrar) |
| Página del juego en Roblox | EN y ES | Descripción traducida, icono y miniaturas sin texto | Lanzamiento suave |

**Notas:**
- Hay que comprobar que el nombre de usuario «throwintodimensions» o similar está libre en todas las plataformas, y usar el mismo en todas.
- **Un grupo de Roblox podría costar Robux** 🟡 (por confirmar). Mientras el presupuesto sea 0 €, el lugar de pruebas se publica en tu cuenta personal. Antes del lanzamiento público decidimos si se crea un grupo.
- **Discord:** no lo recomiendo antes del lanzamiento. Exige moderación y tiene edad mínima de 13 años, mientras que buena parte del público de Roblox es más joven.

### 21.3 Calendario

| Etapa | Contenido (EN) | Frecuencia |
|---|---|---|
| **Diciembre-enero: devlog** | (1) **«AI concept → real 3D Roblox model»**: el concepto de ChatGPT y el modelo en Roblox lado a lado, girando. Es la transformación más «enganchante» que tenemos. (2) **«Which style should I use?»**: la comparación de 3 estilos que ya tenemos, como encuesta en comentarios. (3) **«Making a Roblox game with $0, day X»**. (4) **«Name this creature»** con siluetas. (5) **El primer lanzamiento en el greybox** | 3-4 vídeos a la semana |
| **Fase 1-3: expectación** | Revelaciones reales («1 in 75,000,000»), un tráiler de 15 s de cada dimensión, primer vistazo a cada Mítico y la Barrera rompiéndose | 4-5 a la semana |
| **Lanzamiento suave** | Clips de juego real; *hooks* probados; ver qué formatos traen visitas | 1 al día |
| **Lanzamiento** | 2-3 piezas al día durante 10 días; *admin events* en directo; códigos de cosméticos gratuitos (nunca suerte) para pequeños creadores, que no cuestan dinero | Diario |
| **Operación** | Tráiler de cada actualización y cuenta atrás de la Tormenta de la Grieta cada sábado | 4-7 a la semana |

### 21.4 Banco de *hooks* (inglés, para el primer segundo)
- «I turned this AI drawing into a real Roblox monster.»
- «This capsule can travel through 6 dimensions.»
- «1 in 75,000,000… on my first throw?!»
- «Can you guess this creature from its shadow?»
- «I'm making a Roblox game with $0. Day 1.»
- «This game will never sell you luck.» (la diferencia frente a los juegos que venden suerte)

### 21.5 Producción gratuita
- **Grabación:** el modo cine del juego (cuando exista); en PC, **OBS Studio** (gratis y de código abierto); en móvil, el grabador de pantalla del sistema.
- **Edición:** un editor gratuito a tu elección (por ejemplo, DaVinci Resolve o CapCut en su versión gratuita).
- **Mi parte:** te preparo el guion, los *hooks* y los textos en pantalla de cada vídeo en inglés y en español, y las tomas de cámara del Estudio fotográfico (giros de 360° de cada modelo).
- **Música:** las bibliotecas de sonidos comerciales de TikTok y YouTube, o el audio original del juego. **Nunca música con derechos fuera de esas bibliotecas.**

### 21.6 Riesgos y reglas de la promoción
- **Arte generado con IA:** parte de la comunidad lo critica. Los mensajes van a ser honestos: «concepto con IA, modelo y juego hechos a mano». Hay que **cumplir las normas de etiquetado de contenido de IA** de cada plataforma.
- No mostrar juegos ni personajes de terceros, ni usar sus nombres como gancho de forma engañosa.
- **Público infantil:** contenido apto, sin pedir datos y sin sorteos que requieran información personal.
- **Promoción gratuita dentro de Roblox** (a partir del lanzamiento): pruebas A/B de icono y miniaturas, y la función de eventos de experiencia 🟡 (comprobar su disponibilidad y sus requisitos).

## 22. Presupuesto (0 € ahora) y escenarios de ingresos

### 22.1 Presupuesto: 0 € ahora; la inversión futura se decide según las necesidades reales

| Partida | Coste ahora | Comentario |
|---|---|---|
| Roblox Studio, Blender, Rojo, Wally, Lune, Python, Git, VS Code y OBS Studio | 0 € | Gratuitos. Blender (GPL) no impone condiciones sobre los modelos creados con él |
| ChatGPT y Claude Code | Fuera del presupuesto | Suscripciones que ya tienes |
| Modelos 3D, animaciones y VFX | 0 € | Los hago yo a partir de las referencias de ChatGPT; texturas de VFX generadas por código |
| Audio | 0 € | Audio con licencia de uso gratuito de la Creator Store de Roblox (revisando cada licencia) y efectos sintetizados por mí con Python |
| Subida de mallas, imágenes y audio a Roblox | 0 € | Gratis, dentro de los límites de subida (§14) |
| Lugar de pruebas privado y servidores de prueba | 0 € | — |
| Publicidad | 0 € | **No se invierte** todavía |
| Grupo de Roblox | Aplazado | Puede costar Robux 🟡; se decide antes del lanzamiento |

**Cuando haya presupuesto, en qué se podría invertir** (se decide con datos, no por adelantado):

| Necesidad posible | Cuándo se justificaría |
|---|---|
| Artista 3D para los Míticos y las Anomalías | Si la PC3D demuestra que no llego a la calidad o al ritmo en las criaturas más complejas |
| Publicidad (Ads Manager) | Solo tras el lanzamiento suave con D1 ≥ 25 % (mínimo oficial: 10 créditos ✅) |
| Robux para pruebas de compra reales y para crear el grupo | Antes del lanzamiento suave |
| Música original o efectos de sonido | Si el audio gratuito no alcanza la calidad del resto |

### 22.2 Escenarios mensuales de ingresos (todos 🔶; **no son predicciones**)

**Fórmula:** `jugadores activos mensuales × % que paga × Robux por pagador × 0,70 × 0,0038 USD`.

| Escenario | Jugadores activos al mes | % que paga | Robux por pagador | Robux para el creador | USD (DevEx) |
|---|---|---|---|---|---|
| Pesimista (no despega) | 3.000 | 0,5 % | 150 | 1.575 | 0 (por debajo del mínimo de 30.000 R$) |
| Moderado | 150.000 | 1 % | 250 | 262.500 | ≈ 1.000 USD |
| Bueno | 1.000.000 | 1,2 % | 300 | 2.520.000 | ≈ 9.600 USD |
| Éxito de tendencia | 5.000.000 | 1,5 % | 300 | 15.750.000 | ≈ 60.000 USD |

**Notas:**
- Las tasas de conversión y el gasto por pagador son suposiciones mías 🔶. No encontré datos oficiales y públicos de Roblox para este género.
- No incluyen Creator Rewards ni anuncios premiados.
- Un juego **sin suerte de pago** ingresará probablemente **menos por jugador** que TFFA, a cambio de confianza, mejor imagen y menos riesgo con las normas.
- **El escenario más probable para un primer juego es el pesimista o el moderado.** Lo honesto es planificarlo así y tratar la tendencia como una apuesta al alza, no como el plan.

---

## 23. KPI y criterios para seguir o parar

| Momento | KPI | Umbral para seguir 🔶 | Si no se cumple |
|---|---|---|---|
| Sprint de diciembre | Tu valoración de la sensación | «Me apetece lanzar otra vez» | Iterar barra, cámara y revelación antes de producir contenido |
| Fase 1 | Testers que juegan 20 min o más sin que se les pida | ≥ 60 % | Revisar el ritmo y la revelación |
| Fase 1 | Clips de prueba en TikTok | Comentarios preguntando por el juego | Cambiar los *hooks* y el encuadre |
| Lanzamiento suave | D1 / D7 | ≥ 25 % / ≥ 8 % | Si D1 < 15 %: **no se gasta en anuncios**; se rediseña el FTUE y el ritmo |
| Lanzamiento suave | Sesión media | ≥ 15 min | Revisar la meseta de D1 |
| Lanzamiento suave | FTUE (primera mejora comprada) | ≥ 80 % | Simplificar el tutorial |
| Lanzamiento suave | Conversión de pago | ≥ 0,5-1 % | Revisar el catálogo y los precios (sin añadir suerte) |
| Operación | Jugadores simultáneos tras cada actualización | Picos crecientes | Cambiar el tipo de contenido |

---

## 24. Riesgos y por qué podría fracasar

| Riesgo | Probabilidad 🔶 | Impacto | Mitigación |
|---|---|---|---|
| **La ola «Throw…» se agota** antes del lanzamiento (finales de marzo-abril de 2027, por las 6 dimensiones) | Media-alta | Alto | La identidad no depende de la ola (mundos, colección); plan B S1 (lanzar con 4 dimensiones si hay retraso); clips de TikTok desde el prototipo para crear expectación |
| **El contenido (65 criaturas y 6 mundos) retrasa el lanzamiento** | Media | Alto | Proceso de arte validado con la PC3D (§18.7); fichas de criatura en dos etapas; arquetipos compartidos; plan B S1 |
| **Ritmo de entrega de las imágenes de ChatGPT** (unas 620 imágenes) | Media | Alto | Entregas por lotes ligadas a cada fase; hojas de vistas combinadas (4 vistas en 1 imagen); prioridades P0 > P1 > P2 |
| **Textos cortados o mal traducidos** en español | Media | Medio | Pseudolocalización, pruebas automáticas de claves y revisión del propietario en la Fase 4 |
| **Diferencia de fidelidad entre el concepto 2D y el modelo 3D** | Media | Alto | Prueba de Conversión 3D antes de producir en serie; medición automática de siluetas; alternativas de la §18.7 |
| **Diferencia de iluminación** entre los renders de ChatGPT y Roblox en móvil | Alta | Medio | Oclusión horneada, Neon y Bloom; expectativas claras (§18.4) |
| **Disponibilidad del propietario en Studio durante las fiestas** | Media | Medio | Rondas cortas de capturas; el código y Blender avanzan en paralelo |
| **Rechazo al arte con IA** en las redes | Media | Medio | Mensaje honesto («concepto con IA, modelo y juego hechos a mano») y etiquetado según cada plataforma |
| **Presupuesto 0 € prolongado** | Media | Bajo-medio | Todo el plan funciona sin gastar; la inversión solo acelera |
| **Se percibe como otro clon** | Media | Alto | Enseñar portales y mundos en el icono, el tráiler y TikTok; mensaje de «0 suerte de pago» |
| **El proceso de arte no da la calidad** | Media | Alto | Prueba de Conversión 3D antes de producir, con las alternativas de la §18.7 |
| **Ampliación del alcance** | Alta | Alto | Este documento fija el MVP; todo lo demás se pospone |
| **Ingresos bajos sin suerte de pago** | Media | Medio | Catálogo cosmético amplio y deseable, pase de temporada, servidores privados; aceptarlo como decisión de marca |
| **Dependencia de tus pruebas en Studio** (yo no puedo ejecutar Studio) | Segura | Medio | Lógica probada con Lune; listas de prueba cortas; vídeos de pantalla |
| **El entrenamiento se vuelve repetitivo o un «clicker»** (v1.4) | Media | Alto | Bombeo (ráfagas cortas), entrenar «Cansado» rinde menos que lanzar, entrenamiento pasivo en cada lanzamiento, sin AFK; se medirá el % de tiempo en el gimnasio (objetivo ~10-15 %) |
| **Rendimiento del santuario con 240 criaturas** (v1.4) | Alta si no se convierte a mallas | Alto | MeshParts por grupo, nivel de detalle y streaming (§8.2.5); medir en móvil antes de la Fase 2 |
| **Más alcance que retrasa el lanzamiento** (v1.4) | Media | Medio | Las instalaciones crecen por fases (§20); los equipos y cápsulas de D4-D6 se pueden mover a una actualización si hace falta (plan B S1) |
| **Pérdida de datos o duplicados** | Baja | Muy alto | ProfileStore, guardado antes de la animación, ProcessReceipt idempotente y versiones del esquema |
| **Exploits** | Media | Medio | Autoridad del servidor (§17.3) |
| **Normativa de Roblox y edad** (terror suave, compras) | Baja | Alto | Terror solo «cute-creepy»; rellenar con cuidado el cuestionario de madurez; nada de azar de pago (evita la obligación de publicar probabilidades de cajas de pago y conflictos legales en algunos países) |
| **Sin presupuesto para anuncios si los KPI fallan** | — | — | Es la decisión correcta: no se compra tráfico para un juego que no retiene |
| **Parecido de algún nombre o diseño** con propiedad intelectual ajena | Baja-media | Alto | Revisar los nombres y comprobar las siluetas antes de producir |

---

## 25. Recursos visuales que genera ChatGPT

La **lista definitiva y priorizada** está en un documento aparte: **`RECURSOS-VISUALES-chatgpt.md`**. Contiene:
- la Puerta P0 de aprobación estética, que bloquea el código;
- los lotes P1 (prototipo interno), P2 (lanzamiento público) y P3 (después del lanzamiento);
- las especificaciones técnicas, la plantilla de cada tipo de imagen, la ficha de las 65 criaturas y el calendario de entregas.

**Resumen:**

| Prioridad | Para qué | Imágenes (aprox.) 🔶 |
|---|---|---|
| **P0: Puerta estética** | ✅ Estilo vóxel decidido (v1.3); revisión de las capturas de Studio del prototipo | Revisión (0 nuevas) |
| **P0-bis: Instalaciones (v1.4)** | Lobby, Training Zone (7 equipos), Capsule Lab (6 cápsulas) y Creature Sanctuary, por lotes pequeños (`RECURSOS-VISUALES-chatgpt.md` §4.4) | ~30 |
| **P1: Prototipo interno** | 3 dimensiones, 33 criaturas, vestíbulo, base, cápsula, UI completa y cinemáticas | ~305 |
| **P2: Lanzamiento público** | 3 dimensiones más, 32 criaturas, tienda, cosméticos y marketing en inglés | ~285 |
| **P3: Después del lanzamiento** | Actualizaciones, eventos y temporadas | Por lotes |

**Reglas clave:**
1. Ninguna imagen lleva texto incrustado, salvo el logo (en inglés). Así todo se traduce en el juego.
2. Las fichas de cada criatura se piden **en dos etapas** (concepto → aprobación → hojas de producción), para no producir dibujos de criaturas que luego se descartan.
3. Claude **no** genera imágenes.

## 26. Próximos pasos (v1.4)
1. **El propietario revisa la v1.4** y decide D12-D15 y L3: Fuerza en lugar de Motor, mejoras de la cápsula, Éter fuera de línea, ritmo del Mítico y nombres en inglés.
2. **El propietario prueba el prototipo 0.1.0 en Studio** y graba capturas y vídeos (README del juego, §4).
3. **ChatGPT revisa esas capturas** y genera el **lote 1 de instalaciones**: lobby, Pull-up Bar, Bone Kettlebell, Mk I-II y parcela del santuario (`RECURSOS-VISUALES-chatgpt.md` §4.4).
4. **Yo programo el siguiente bloque** (§19.0): migración a Fuerza y cápsula, Training Zone, Capsule Lab, Creature Sanctuary y conversión a MeshParts.
5. **Nueva ronda de pruebas en Studio y en el móvil**, con FPS, y ajuste del equilibrio con el simulador.

## Fuentes

**Roblox (oficiales):**
- [Guía para artistas: ~20.000 triángulos por malla e importación FBX, OBJ y glTF](https://create.roblox.com/docs/onboarding/artists)
- [Especificaciones de texturas y streaming según la memoria del dispositivo](https://create.roblox.com/docs/art/modeling/texture-specifications)
- [Rigging: mallas con huesos (*skinned meshes*)](https://create.roblox.com/docs/art/modeling/rigging)
- [Cube 3D: generación de texto a 3D (DevForum)](https://devforum.roblox.com/t/beta-cube-3d-generation-tools-and-apis-for-creators/3558947)
- [Monetización: 70 % para el creador en pases y productos propios](https://create.roblox.com/docs/monetize-experiences)
- [Monetización (resumen)](https://create.roblox.com/docs/get-started/monetization)
- [Earning on Roblox / Creator Rewards](https://create.roblox.com/docs/production/earning-on-roblox)
- [DevEx](https://create.roblox.com/docs/production/monetization/developer-exchange)
- [DevEx 18+](https://about.roblox.com/newsroom/2026/04/roblox-fuels-high-fidelity-games-over-18-players-increases-qualifying-devex-rate-42)
- [Discovery con retención a 28 días](https://about.roblox.com/newsroom/2026/06/optimizing-discovery-great-games-reach-millions-players-roblox)
- [Standout Games / Incubator](https://about.roblox.com/newsroom/2026/03/roblox-announces-incubator-jumpstart-creator-programs)
- [Recursos de audio y límites de subida](https://create.roblox.com/docs/audio/assets)
- [CaptureService](https://create.roblox.com/docs/reference/engine/classes/CaptureService)
- [StartVideoCaptureAsync](https://create.roblox.com/docs/reference/engine/classes/CaptureService/StartVideoCaptureAsync)
- [Roblox Moments (clips de 30 s)](https://devforum.roblox.com/t/roblox-moments-a-new-era-of-user-generated-discovery-for-experiences-and-gameplay-is-here/3919813)
- [Upload API (beta)](https://devforum.roblox.com/t/beta-content-sharing-apis-use-upload-api-and-recommendations-api-to-drive-discovery-and-engagement/4065417)
- [Rewarded Video](https://devforum.roblox.com/t/rewarded-video-ads-are-now-available-to-all-ads-eligible-creators/4063278)
- [Ads Manager](https://create.roblox.com/docs/production/promotion/ads-manager)
- [Ads Manager (DevForum)](https://devforum.roblox.com/t/leveling-up-ads-manager-with-new-features/3587640)
- [Cube 3D en Studio (beta)](https://devforum.roblox.com/t/beta-cube-3d-generation-tools-and-apis-for-creators/3558947)

**Localización (oficiales):**
- [Localización en Roblox](https://create.roblox.com/docs/production/localization)
- [Traducciones manuales e información de la experiencia por idioma](https://create.roblox.com/docs/production/localization/manual-translations)
- [Localizar con scripts](https://create.roblox.com/docs/production/localization/localizing-with-scripting)
- [LocalizationService](https://create.roblox.com/docs/reference/engine/classes/LocalizationService)
- [Traducción automática](https://create.roblox.com/docs/production/localization/automatic-translations)

**Competencia (terceros 🟡; detalle en `INFORME.md`):**
- [TFFA (Rotrends)](https://www.rotrends.com/game/10766972131/Throw-Food-For-Animals)
- [TFFA, suerte de pago (GameBoost)](https://gameboost.com/blog/increase-luck-throw-food-for-animals)
- [TFFA, códigos falsos (isp64)](https://isp64.blog/throw-food-for-animals-roblox/)
- [Snipe For Animals (allthings.how)](https://allthings.how/snipe-for-animals-guide-how-luck-rolls-and-range-training-work/)
- [Snipe For Animals (Baijing)](https://www.baijing.cn/article/57674)
- [Throw An Egg Into Space, mutaciones (progameguides)](https://progameguides.com/roblox/throw-an-egg-into-space-mutations/)
- [Throw An Egg Into Space, zonas (allthings.how)](https://allthings.how/throw-an-egg-into-space-zones-and-luck-multipliers-through-the-crimson-verse/)
- [Throw Lucky Blocks for Brainrots (Bloxodes)](https://bloxodes.com/stats/games/throw-lucky-blocks-for-brainrots)
- [Fall down a hole for Brainrots](https://www.roblox.com/games/76690673632533/Fall-down-a-hole-for-Brainrots)
- [Ride a Dino (Rotrends)](https://www.rotrends.com/game/10758824872/Ride-a-Dino)

**Limitaciones:**
- TikTok, Roblox y los trackers no son accesibles directamente desde mi entorno. Todo se verificó mediante búsqueda web, sin métricas de TikTok.
- Las cifras de terceros varían entre fuentes.
- Toda la economía es un diseño simulado y **debe validarse con jugadores reales**.
