# THROW INTO DIMENSIONS: Game Design Document v1.0 (propuesta para aprobar)

> **Estado:** diseño **pendiente de aprobación**. No se ha escrito código ni se ha generado ninguna imagen.
> **Fecha:** 14 de diciembre de 2026 · **Autor del documento:** Claude Code (desarrollador principal) · **Aprueba:** el propietario y director del proyecto · **Dirección de arte:** ChatGPT
> **Documentos previos:** `INFORME.md` (mercado y 24 competidores) e `INFORME-2-tres-conceptos.md` (estudio de los tres conceptos).

## Leyenda de fiabilidad

| Marca | Significado |
|---|---|
| ✅ | Verificado en una fuente oficial (Roblox Docs, DevForum oficial o Newsroom) o visto directamente en los vídeos |
| 🟡 | Dato de terceros (trackers o guías). Puede no coincidir entre fuentes |
| 🔶 | Estimación o decisión de diseño mía. **No es un dato.** Hay que validarla con el *playtest* o el simulador |

**Sobre los números de economía:** las cifras de ritmo (por ejemplo, «D2 a los ~30 min») salen de una **simulación Monte Carlo propia** (40 jugadores virtuales, lanzamiento cada 10 s). Es una herramienta de análisis, no código del juego 🔶. Sirve para que las curvas tengan sentido en el papel; los valores definitivos se ajustarán con jugadores reales.

---

## 0. Resumen ejecutivo

**Qué es:** lanzas una **cápsula dimensional** con una barra de potencia y precisión. La cámara la persigue a través de **portales entre mundos** y, donde aterriza, un **descifrado de señal** cinematográfico revela la criatura que has capturado, con su rareza, su tamaño exacto en metros y su mutación. La criatura va a tu **Estación Dimensional**, donde genera Éter, cuenta para el **Bestiario** y se puede exhibir y visitar.

**Por qué puede funcionar** 🔶:
1. Usa una fórmula validada por el mercado: TFFA tiene un pico de ~2,4 M de jugadores simultáneos 🟡 y Snipe For Animals llegó a ~164-860 K 🟡.
2. Le añade tres cosas que la competencia directa no tiene:
   - **mundos completos** en lugar de franjas de color;
   - **ancla y sobrecarga**, para que ningún mundo quede obsoleto;
   - **cero suerte de pago**, explicada abiertamente como argumento de confianza.
3. Encaja con el algoritmo de Roblox, que desde junio de 2026 premia la **retención a 28 días** ✅, gracias a la colección con sentido (bestiario, récords, base y primeros descubrimientos mundiales).

**Alcance MVP (realista):**
- 3 dimensiones, 30 criaturas y 3 Anomalías secretas.
- Base personal y visitas dentro del servidor.
- 11 pantallas de UI en PC, móvil, tableta y mando.
- Tienda solo cosmética.
- **Unas 9-11 semanas a tiempo parcial** hasta el lanzamiento público 🔶.

### Decisiones que necesito que apruebes (resumen; el detalle está en cada sección)

| # | Decisión | Mi recomendación |
|---|---|---|
| D1 | Sistema **Ancla + Sobrecarga** en vez de «más lejos = siempre mejor» | ✅ Aprobar (§2.1) |
| D2 | **3 dimensiones** en el lanzamiento (Isla Primordial, Mares Corsarios y Reino de los Dragones) y el resto como actualizaciones | ✅ Aprobar (§5) |
| D3 | La «Dimensión Desconocida» pasa a ser un **fenómeno transversal (Anomalías)**, no un mundo | ✅ Aprobar (§6.6) |
| D4 | Renombrar dimensiones para evitar parecidos con marcas o con la competencia | ✅ Aprobar (§5.3) |
| D5 | Mutaciones propias (Áurea, **Eco**, **Invertida**, Prisma, **Fractura**) en vez del Gold/Diamond/Rainbow de la competencia | ✅ Aprobar (§6.4) |
| D6 | **Sin intercambio** entre jugadores en el MVP | ✅ Aprobar (§9) |
| D7 | Estilo artístico: **vóxel «juguete»** con prueba técnica obligatoria en la Fase 0 | Decidir tras la prueba (§18) |
| D8 | Título final: mantener «Throw into Dimensions» o una alternativa | Ver opciones (§16) |
| D9 | No vender Éter (moneda) con Robux en el MVP | ✅ Aprobar (§11) |
| D10 | Crear un **repositorio nuevo y privado** solo para el juego | ✅ Aprobar (§17.1) |
| D11 | Anuncios premiados (Rewarded Video) que dan +50 % de Éter de vuelo durante 10 min (nunca suerte), solo a partir de 2.000 visitantes al mes | Opcional; decides tú (§11.2) |

---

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
**Idiomas:** inglés por defecto; español y portugués (Brasil) con LocalizationTable, más la traducción automática de Roblox para el resto.

---

## 2. Revisión crítica de tu propuesta (lo que cambio y por qué)

Me pediste que fuera crítico. Estos son los puntos de la propuesta original que, tal como estaban, **harían daño al juego**, y la alternativa que propongo.

### 2.1 «Más lejos = más dimensiones» deja obsoletos los mundos anteriores ❌ → Ancla + Sobrecarga ✔️
- **Problema:** si lo mejor siempre está más lejos, la Isla Primordial deja de importar a la media hora. Es justo el diseño de TFFA ✅ (zonas lineales). Con 10 mundos, el 90 % del arte que pagamos con tiempo de desarrollo se vería unos minutos y se olvidaría.
- **Alternativa:**
  - **Ancla dimensional.** El jugador elige su **destino** entre las dimensiones desbloqueadas, y la cápsula siempre atraviesa en vuelo los mundos anteriores.
  - **Sobrecarga.** Si tu motor es más potente de lo que necesita esa dimensión, la distancia sobrante se convierte en **suerte extra allí**.
  - **Efecto:** volver a un mundo antiguo con un motor de nivel alto completa su bestiario, sus tamaños y sus mutaciones muy rápido. Todo el contenido sigue siendo útil y el jugador siempre tiene una decisión que tomar: ¿más dinero en el mundo nuevo o completar colecciones en el antiguo?

### 2.2 Diez dimensiones en el lanzamiento es inviable ❌ → 3 en el lanzamiento y 1 cada 2-3 semanas ✔️
- Cada dimensión necesita:
  - 10 criaturas con modelo, animación y sonido;
  - 6 módulos de recorrido, un portal, un diorama de aterrizaje y una paleta de iluminación;
  - glifos, música y un hábitat para la base.
- Diez a la vez multiplicaría por cuatro el MVP. Además, las **actualizaciones frecuentes** son lo que mantiene vivos a estos juegos: *Throw Lucky Blocks for Brainrots* murió sin contenido nuevo (en una foto posterior, su pico de 24 h era de 20 jugadores 🟡). Tener 7 dimensiones ya diseñadas es tener **un calendario de actualizaciones para 4-5 meses**.

### 2.3 La «Dimensión Desconocida» como mundo ❌ → Anomalías transversales ✔️
- Un mundo «secreto» al final de la cola lo vería solo el 1 % de los jugadores.
- **Alternativa:** las **Anomalías** pueden aparecer en **cualquier** dimensión con una probabilidad fija y pública (§6.6). Así cualquier jugador, incluso en su primer minuto, *puede* encontrar un secreto, y eso es lo que genera clips («mi primer lanzamiento y me sale ESTO»).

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
[6] Mejorar: motor, sintonizador, estabilizador, expositores, llaves ← [5] Exhibir/guardar/liberar ← [4] Aterrizaje + REVELACIÓN
```

| Fase | Duración | Qué hace el jugador | Qué se siente |
|---|---|---|---|
| Carga | 1-2 s | Mantiene pulsado y suelta | Tensión y habilidad |
| Vuelo | 3-7 s (más lejos = más largo) | Mira (y en una fase posterior puede tocar el «Impulso de portal», §3.4) | Viaje y espectáculo |
| Aterrizaje | 0,5 s | — | Impacto |
| Revelación | 1,2 s (Común) a 12 s (Anomalía) | Mira; puede pulsar para acelerar | Suspense y recompensa |
| Decisión | 1-2 s | Exhibir, Guardar o Liberar (o automático) | Propiedad |

### 3.2 La barra de potencia y precisión
- **Potencia:** una aguja recorre la barra de 0 a 100 % y vuelve («ping-pong»), a unas 1,1 vueltas por segundo 🔶.
- **Precisión:** en cada lanzamiento aparece una **franja dorada** en una posición aleatoria entre el 70 y el 95 %. Su anchura base es el 6 % de la barra y el Estabilizador la amplía hasta el 14 %.
- **Fórmula de distancia** 🔶: `distancia = MotorMax × (0,55 + 0,45 × potencia) × (1,08 si Perfecto)`.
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

| Zona | Nombre (ej. Isla Primordial) | Suerte de zona |
|---|---|---|
| 1 | Playa de Ámbar | ×1 |
| 2 | Selva de Helechos | ×1,5 |
| 3 | Río de Vapor | ×2,5 |
| 4 | Laderas del Volcán | ×4 |
| 5 | **Núcleo**: Cráter de Origen | ×6 |

| Dimensión | Tramo (metros) 🔶 | Llave para desbloquear 🔶 |
|---|---|---|
| D1 Isla Primordial | 0 – 1.000 | — |
| D2 Mares Corsarios | 1.000 – 6.000 | 100.000 Éter (hay que haber alcanzado la Barrera una vez) |
| D3 Reino de los Dragones | 6.000 – 36.000 | 60.000.000 Éter |
| D4+ (actualizaciones) | ×6 por dimensión | se ajustará con datos reales |

**Sobrecarga:** si la distancia supera el final de la dimensión de destino, se aterriza en el Núcleo con `Sobrecarga = 1 + min(4, log2(distancia / fin_de_la_dimensión))`, que va de ×1 a ×5 🔶.

### 3.6 Suerte total (fórmula pública, visible en el juego)

`Suerte = Zona × Sintonizador × Sobrecarga × Racha × Evento`, con un **tope de ×50** en el MVP 🔶.

El panel «ℹ Probabilidades» muestra **siempre** el valor actual y la tabla resultante (§7).

### 3.7 Los primeros 10 minutos (FTUE)

| Tiempo | Qué pasa | Objetivo |
|---|---|---|
| 0:00 | Aparece en su **Estación** (vacía, con 6 pedestales). Un NPC holográfico, la **Doctora Vex** (original), dice una sola frase: «Mantén y suelta». Una flecha apunta al botón LANZAR | Jugar en menos de 10 s, sin texto largo |
| 0:10 | **Primer lanzamiento guiado:** la franja dorada es muy ancha y está garantizado un Perfecto. Revelación completa | Primer «wow» |
| 0:30 | **El primer lanzamiento siempre da un Raro** (Ptero-Pip), y **se dice abiertamente** en el tutorial («Tu primera señal está calibrada») | Enganche honesto: no es azar falso, es tutorial anunciado |
| 0:45 | Se exhibe la criatura en un pedestal y empieza a dar Éter/s | Entender la economía |
| 1:00-3:00 | Lanzamientos libres; aparece la primera criatura Grande | Variedad |
| ~3:00 | Primera mejora de Motor (está iluminada) | Bucle de mejora |
| ~4:00 | Llega a la zona 3 y «suerte ×2,5» se ve en la barra | Entender la zona |
| 5-8 min | Primer Épico probable (la simulación da un mediana de ~7 min) | Pico de emoción |
| ~8 min | Se abre el Bestiario: «Has descubierto 6/10 en la Isla Primordial» | Objetivo de colección |
| ~10 min | Primer choque con la **Barrera** de los Mares Corsarios (se ve el mar al otro lado) | Promesa del siguiente mundo |
| ~29 min | Desbloquea la segunda dimensión (mediana de la simulación) | Primera gran meta |

---

## 4. Ritmo objetivo de la progresión (simulación 🔶)

Datos: 40 jugadores virtuales, un lanzamiento cada 10 s, entre un 15 y un 70 % de Perfectos, compra voraz de mejoras y curvas de la §10.

| Hito | Mediana simulada | Objetivo de diseño |
|---|---|---|
| Primer Épico | ~7 min | < 10 min |
| Primer Legendario | ~19 min | 15-30 min |
| Desbloquear D2 | ~29 min | 30-45 min |
| Desbloquear D3 | ~3,9 h | 3-4 h |
| Primer Mítico | ~70 % de los jugadores en 14 h (mediana ~3,5 h) | Que sea un acontecimiento, no algo rutinario |
| Llegar al Núcleo de D3 | > 14 h | Contenido de largo plazo |
| Bestiario MVP al 100 % (sin Anomalías) | ~20-40 h (estimado) | Cola larga: tamaños, mutaciones, récords y Anomalías |

Una conclusión de la simulación: **la habilidad apenas cambia la velocidad** (D2 a los 34, 34 y 33 min con un 15, 40 y 70 % de Perfectos). Es intencionado. La habilidad se nota en **tamaños, rachas y récords**, que es lo que se presume en TikTok.

---

## 5. Dimensiones: lanzamiento frente a actualizaciones

### 5.1 Criterios de elección
Atractivo para niños, contraste visual entre mundos (paleta), escalada de poder (de dinosaurios a monstruos marinos y a dragones), coste de producción y riesgo de propiedad intelectual.

### 5.2 Evaluación de tus 10 propuestas 🔶

| # | Tu propuesta | Atractivo | Contraste visual | Coste | Riesgo de PI o solape | Decisión |
|---|---|---|---|---|---|---|
| 1 | Jurassic Island | Muy alto (los dinosaurios funcionan: *Ride a Dino*, de 39 K a 110 K de pico 🟡) | Verde/naranja | Medio | Medio por el nombre | **LANZAMIENTO (D1)**, renombrada |
| 4 | Pirate Seas | Alto | Turquesa/oro | Medio (agua estilizada) | Bajo | **LANZAMIENTO (D2)** |
| 5 | Medieval Kingdom (dragones) | Muy alto (techo «legendario» natural) | Púrpura/piedra/fuego | Medio-alto | Bajo | **LANZAMIENTO (D3)** |
| 3 | Ancient Egypt | Alto (momias, escarabajos, esfinges: terror suave) | Arena/lapislázuli | Medio | Bajo | **Actualización 1** |
| 6 | Mythical Olympus | Alto | Blanco/oro/cielo | Medio | Bajo (mitología de dominio público) | **Actualización 2** (los grifos se quedan en Dragones; Olimpo se queda con quimera, pegaso, hidra y cancerbero) |
| 8 | Cybernetic World | Medio-alto | Neón cian/magenta | **Bajo** (geometría simple con brillo) | Bajo | **Actualización 3** |
| 7 | Nuclear Wasteland | Medio | Verde tóxico | Bajo | **Alto:** ya es una zona de TFFA 🟡 | **Actualización 4**, renombrada |
| 9 | Cosmic Void | Alto | Negro/violeta/estrellas | Bajo | Se solapaba con la Desconocida | **Actualización 5** (final de temporada) |
| 2 | Frozen Kingdom | Alto en invierno | Blanco/azul | Medio | Medio por el nombre | **Evento de temporada** (invierno de 2027), renombrada |
| 10 | Unknown Dimension | Muy alto | — | — | — | **Se convierte en el sistema de Anomalías** (§6.6) |

### 5.3 Nombres propuestos (EN/ES)

| Original | EN | ES |
|---|---|---|
| Jurassic Island | **Primordial Isle** | **Isla Primordial** |
| Pirate Seas | **Buccaneer Seas** | **Mares Corsarios** |
| Medieval Kingdom | **Dragonhold** | **Reino de los Dragones** |
| Ancient Egypt | **Sands of the Pharaohs** | **Arenas de los Faraones** |
| Mythical Olympus | **Olympus Heights** | **Cumbres del Olimpo** |
| Cybernetic World | **Neon Grid** | **Red de Neón** |
| Nuclear Wasteland | **Toxic Fallout Fields** | **Yermo Mutante** |
| Cosmic Void | **Starfall Void** | **Vacío Estelar** |
| Frozen Kingdom | **Glacier Realm** (evento) | **Reino Glaciar** |
| Unknown Dimension | **The Rift** (Anomalías) | **La Grieta** |

### 5.4 Identidad audiovisual de cada dimensión del MVP

| | Isla Primordial | Mares Corsarios | Reino de los Dragones |
|---|---|---|---|
| Paleta | Verde helecho, naranja lava, ámbar | Turquesa, arena blanca, oro y madera | Púrpura nocturno, piedra gris, fuego y oro |
| Hora/clima | Amanecer cálido con neblina | Mediodía brillante; tormenta en el Núcleo | Anochecer con lunas dobles |
| Zonas | Playa de Ámbar → Selva de Helechos → Río de Vapor → Laderas del Volcán → **Cráter de Origen** | Arrecife → Isla del Tesoro → Cementerio de Barcos → Mar de Niebla → **Ojo del Remolino** | Aldea → Murallas → Bosque Espinado → Torres del Fuego → **Trono del Dragón** |
| Portal de entrada | Anillo de piedra con fósiles y lava | Timón gigante de coral que gira | Arco de castillo con runas encendidas |
| Partícula firma | Esporas y ceniza | Espuma y burbujas | Brasas y pétalos de hechizo |
| Música | Tambores tribales y marimba (original) | Acordeón y violín marinero, ritmo de saloma (original) | Coro y metales épicos, versión «de juguete» (original) |
| Glifos | Huellas y marcas rupestres | Símbolos de mapa y nudos | Runas de escudo |
| Cielo/iluminación | Atmosphere densa y cálida, Bloom medio | Atmosphere limpia, reflejos y sol fuerte | ColorCorrection fría, Bloom alto en el fuego |

---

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

Multiplicador de dimensión: D1 ×1 · D2 ×15 · D3 ×200 · D4 ×2.500 (orientativo) 🔶.

**Probabilidad combinada visible en la revelación** (ejemplo real con suerte ×10):

> Volcanorex · Gigante · Prisma = (10/1.500) × (1/250) × (1/2.000) → **«1 en 75.000.000»**

Es un número enorme, ideal para TikTok, y **es verdad**: está calculado con las tablas publicadas.

### 6.6 Anomalías: el secreto transversal («La Grieta»)
- **Probabilidad:** antes de tirar la rareza se comprueba la Anomalía, **1 en 1.000.000** fija. **La suerte no la afecta.**
  - Si tienes ese bestiario completo, en esa dimensión pasa a 1 en 250.000 («ya sabes dónde mirar»).
  - Durante una **Tormenta de la Grieta** (evento gratuito, §9.4) es 1 en 500.000.
- **Por qué es fija:** si la suerte la afectara, los jugadores veteranos la acabarían farmeando. Siendo fija, **cualquiera puede ser el afortunado**, y eso alimenta los clips de «mi primer lanzamiento».
- **Revelación propia:** la pantalla «falla», el HUD se desordena, el sonido se corta… y aparece.
- **Aviso global** a todos los servidores (MessagingService) y nombre en el registro de **primeros descubrimientos**.
- **Las 3 del MVP** (terror suave apto para todos los públicos):
  - **The Watcher / El Vigía:** un ojo flotante rodeado de ojitos que parpadean a destiempo.
  - **Glitchmaw / Fauceerror:** una criatura cuya silueta cambia cada segundo entre formas de otras criaturas, con *glitch* de píxeles.
  - **Voidpuff / Nubevacía:** una bola de pelusa negra con un cielo estrellado dentro, tierna e inquietante a la vez.

### 6.7 Plantilla MVP (30 criaturas + 3 Anomalías)

Reparto por dimensión: 2 Comunes, 2 Poco comunes, 2 Raras, 2 Épicas, 1 Legendaria y 1 Mítica.

**Isla Primordial**

| Rareza | Nombre (EN / ES) | Concepto y personalidad | Arquetipo de animación |
|---|---|---|---|
| Común | Chomplet / Mordisquín | Mini raptor rechoncho; glotón | Bípedo |
| Común | Mossback / Lomomusgo | Anquilosaurio bebé con musgo; dormilón | Cuadrúpedo |
| Poco común | Pebblebeak / Picopiedra | Ovirraptor que colecciona piedras; curioso | Bípedo |
| Poco común | Trikoko | Tricerátops con gola de coco; testarudo | Cuadrúpedo |
| Raro | Ptero-Pip | Pterosaurio cría; atolondrado | Volador |
| Raro | Spinosnap / Espinasaco | Espinosaurio pescador; presumido | Bípedo |
| Épico | Thunderhorn / Truenocuerno | Ceratópsido con cresta eléctrica; protector | Cuadrúpedo |
| Épico | Prismaback / Lomoprisma | Estegosaurio con placas de cristal; tímido | Cuadrúpedo |
| Legendario | Volcanorex | Gran depredador de roca y lava; orgulloso | Bípedo grande |
| Mítico | Brontowhisper / Brontosusurro | Saurópodo colosal con auroras en el cuello; sereno | Cuadrúpedo grande |

**Mares Corsarios**

| Rareza | Nombre (EN / ES) | Concepto y personalidad | Arquetipo |
|---|---|---|---|
| Común | Barnacrab / Cangrepercebe | Cangrejo cubierto de percebes; gruñón | Cuadrúpedo (lateral) |
| Común | Puffcannon / Globobala | Pez globo que se infla como una bala de cañón; asustadizo | Flotante |
| Poco común | Gullbeard / Gaviotabarba | Gaviota con «barba» de plumas; ladrona | Volador |
| Poco común | Sharkhook / Tiburgancho | Tiburón con una aleta en forma de garfio; chulo | Serpiente/nadador |
| Raro | Lanternjelly / Medusafarol | Medusa farol; soñadora | Flotante |
| Raro | Anchor Turtle / Tortuancla | Tortuga con caparazón de ancla; sabia | Cuadrúpedo |
| Épico | Sirenfish / Pezsirena | Anguila con aletas de velo que «canta»; misteriosa | Serpiente |
| Épico | Bonewhale / Ballenahueso | Ballena fantasma esquelética (terror suave); melancólica | Flotante grande |
| Legendario | Inkmaw / Fauce de Tinta | Kraken con tentáculos de tinta; teatral | Tentáculos |
| Mítico | Maelstrom Serpent / Serpiente del Remolino | Leviatán que gira como un remolino; imponente | Serpiente grande |

**Reino de los Dragones**

| Rareza | Nombre (EN / ES) | Concepto y personalidad | Arquetipo |
|---|---|---|---|
| Común | Emberkit / Brasilla | Lagartija-gatito de fuego; juguetona | Cuadrúpedo |
| Común | Moatfrog / Ranafoso | Rana del foso con yelmo; vaga | Cuadrúpedo (salto) |
| Poco común | Armordillo / Armadillero | Armadillo-caballero; leal | Cuadrúpedo (rodar) |
| Poco común | Gargoylet / Gargolita | Gárgola cría; traviesa | Volador |
| Raro | Wyrmling / Dragoncillo | Dragón recién nacido; torpe | Cuadrúpedo con alas |
| Raro | Gryphlet / Grifito | Cría de grifo; valiente | Volador |
| Épico | Hearthdrake / Dragohogar | Dragón de chimenea; amable | Cuadrúpedo con alas |
| Épico | Basilisk King / Rey Basilisco | Serpiente coronada; arrogante | Serpiente |
| Legendario | Crownwing / Alacorona | Grifo real gigante; noble | Volador grande |
| Mítico | Aurelion, el Dragón Monarca | Dragón dorado y antiguo; majestuoso | Volador grande |

Los nombres son **provisionales**. Antes de cerrarlos los buscaré uno por uno en Roblox y en internet, para evitar choques con marcas o juegos existentes.

### 6.8 Animación por arquetipos (cómo hacer 33 criaturas sin un animador)
- **5 arquetipos de rig**, con piezas rígidas unidas por Motor6D: Cuadrúpedo, Bípedo, Volador, Serpiente/Tentáculo y Flotante.
- **Animación procedural** en Luau, con ondas senoidales, *spring* y ruido: respirar, caminar, aletear, ondular y flotar. Cada criatura lleva parámetros propios (amplitud, frecuencia, peso, «rebote»).
- **Un movimiento firma por criatura** (por ejemplo, Volcanorex ruge escupiendo humo y Globobala se infla), hecho con el Animation Editor sobre el rig compartido o por código.
- **Una pose de revelación** por arquetipo, más el movimiento firma en la revelación.
- **Estimación de coste:** 1 h por arquetipo como base y unos 30-45 min por criatura 🔶.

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
  - la suerte actual, desglosada (Zona × Sintonizador × Sobrecarga × Racha × Evento);
  - la tabla de rareza, tamaño y mutación con su «1 en N» **exacto** para el destino y la zona actuales;
  - una vista por especie: probabilidad de cada criatura de la dimensión.
- **Página pública de probabilidades** en la descripción del juego y en el grupo, actualizada en cada versión.
- **Tiradas en el servidor** con `Random.new()`. El cliente solo recibe el resultado.
- **El texto de la revelación** muestra la probabilidad combinada real («1 en 75.000.000»), nunca frases sin número como «IMPOSIBLE».
- **Sin mecánicas ocultas:** no hay «pity» (garantía tras X intentos) ni suerte variable escondida. Si en el futuro se añade una garantía, se anunciará y se mostrará en pantalla.
- **Única excepción, declarada:** el primer lanzamiento del tutorial da un Raro, y el juego lo dice abiertamente (§3.7).

---

## 8. Estación Dimensional (base personal)

### 8.1 Distribución
- **Cada servidor tiene 8 parcelas** dispuestas en círculo alrededor del **Muelle de Lanzamiento**, que es central y compartido (cada jugador lanza desde su propia plataforma del anillo).
- **Cada Estación tiene:**
  - **Expositores** (pedestales): empiezan en 6 y se amplían hasta 30. Las criaturas expuestas generan Éter/s y muestran un número flotante con un «pop».
  - **Cámara de Contención** (almacén): 100 criaturas, ampliable a 300, con filtros para liberar automáticamente (por ejemplo, «liberar Comunes repetidas que no sean récord ni estén mutadas»).
  - **Terminal del Bestiario**, **Taller de Mejoras** y **Panel de Ancla**: son objetos físicos en la base, además de estar en la UI.
- **Hábitats temáticos.** Cada pedestal puede llevar un hábitat de dimensión (roca volcánica, arena con cofre o almena de castillo). Tres o más criaturas de la misma dimensión sobre sus hábitats activan **Bioma: +10 % de Éter** para ellas 🔶. Así la decoración tiene un sentido mecánico pequeño, pero nunca obligatorio.

### 8.2 Personalización
- Suelo, paredes y temas de iluminación (5 en el MVP, la mayoría **ganables**: sets y logros).
- Decoraciones colocables en una rejilla (unas 20 en el MVP).
- Nombre de la Estación, con filtrado obligatorio mediante TextService.
- Modo edición: rejilla, giro de 90° y deshacer.

### 8.3 Visitas
- **MVP:** visitar las Estaciones del **mismo servidor** caminando.
- **Botón «⭐ Me gusta»:** una vez al día por Estación. Al dueño le da Éter (+1 % de su producción de 10 min) y cuenta para la clasificación **«Estación más querida»**.
- **Modo foto** en cualquier Estación.
- **Fase 4:** visitas a amigos en otros servidores con TeleportService y servidores reservados; un «Escaparate» semanal con las mejores Estaciones.

---

## 9. Multijugador y elementos sociales

| Función | MVP | Más adelante |
|---|---|---|
| Servidores de 8 jugadores con parcelas | ✅ | — |
| Ver las cápsulas de los demás (estela simple, sin su cámara) | ✅ | — |
| **Haz de señal**: un Épico o superior hace subir una columna de luz del color de su rareza desde la Estación del jugador | ✅ | — |
| Anuncios en el chat del servidor (Legendario o superior) | ✅ | — |
| Anuncios globales en todos los servidores (Mítico, Anomalía o primer descubrimiento mundial) | ✅ (MessagingService) | — |
| Clasificaciones globales | ✅ (§13) | Temporadas |
| Visitas y Me gusta | ✅ en el mismo servidor | Entre servidores |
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
- **Éter (✦):** la moneda principal. Se gana con las criaturas expuestas (Éter/s), con el vuelo y con los Me gusta, y se gasta en mejoras, llaves y expositores. **No se vende con Robux** (§11).
- **Polvo de Estrellas** (solo cosmético, opcional en la Fase 3): se gana con logros, misiones diarias y el pase gratuito, y sirve para comprar cosméticos en la tienda rotativa. Es la vía gratuita para conseguir cosméticos.

### 10.2 Fuentes y sumideros de Éter

| Fuente | Fórmula 🔶 |
|---|---|
| Criaturas expuestas | Suma de los Éter/s (§6.5) |
| Vuelo | `2 × MultDim × (1 + zona)` por lanzamiento (rescata el principio de partida) |
| Fuera de línea | 25 % de la producción, hasta 2 h (anima a volver sin premiar el abandono) |
| Liberar criatura | 5 s de su ingreso más datos de investigación |
| Me gusta recibido | 1 % de 10 min de producción |

| Sumidero | Fórmula de coste 🔶 | Efecto | Nivel máx. MVP |
|---|---|---|---|
| **Motor** | `80 × 1,65^(n−1)` | Distancia máx. `250 × 1,13^(n−1)` m | 45 |
| **Sintonizador** | `300 × 1,7^(n−1)` | Suerte `1 + 0,08 × (n−1)` | 40 (×4,12) |
| **Estabilizador** | `100 × 1,7^(n−1)` | Franja Perfecto del 6 % al 14 % | 20 |
| **Expositores** | `400 × 2,4^(s−6)` | +1 pedestal (de 6 a 30) | 30 |
| **Llaves dimensionales** | 100.000 (D2) · 60.000.000 (D3) | Desbloquear dimensión | — |
| Contención | Coste fijo escalonado | +50 de capacidad | 300 |

### 10.3 Por qué está equilibrado (análisis 🔶)
- **Hito a hito:**
  - Con el motor 13 (≈1.080 m) se llega por primera vez a la Barrera de D2.
  - Con el motor 27 (≈5.980 m), a la de D3.
  - Con el 41 (≈33.000 m), al Núcleo de D3.
- **Equilibrio entre ingreso y coste:** los ingresos crecen ×15 o ×200 al cambiar de dimensión, mientras que los costes crecen de forma exponencial (×1,65 a ×2,4 por nivel). Así, cada dimensión tiene una **meseta de 1-3 h** en la que mejorar la suerte y los expositores compensa más que avanzar.
- **El tope de suerte ×50** evita que el Mítico se vuelva trivial: con el tope, sigue siendo 1 en 500.
- **Sin inflación por intercambio**, porque no hay intercambio.
- **Herramienta:** en la Fase 0 pasaré el simulador a **Luau** (ejecutado con Lune). Las mismas tablas de configuración alimentarán el juego y el simulador, y cada cambio de balance se comprobará antes de publicarse.

### 10.4 Retención diaria y semanal (sin trampas de diseño)
- **Recompensa por conectarse:** 7 días con un cosmético el día 7. Perder la racha **no castiga**: se reinicia al día 1 y se conserva lo ganado.
- **3 encargos diarios del bestiario** (por ejemplo, «Encuentra un Grande en los Mares Corsarios») → Éter y Polvo de Estrellas.
- **Dimensión destacada del día** y **Tormenta de la Grieta** semanal.
- **Novedad cada 2-3 semanas** (§19).

---

## 11. Monetización (sin pagar por ganar y sin azar de pago)

### 11.1 Reglas
1. **Nunca** se vende suerte, potencia, Éter, expositores, mejoras ni tiradas.
2. **Nunca** hay cajas, huevos ni packs con contenido aleatorio de pago. Todo lo que se compra se ve **antes** de comprarlo.
3. Todo lo que da ventaja (expositores, ancla, lanzamiento automático, saltar animaciones o reducir efectos) es **gratuito**.
4. El dinero sale de: **expresión** (cosméticos), **comodidad social** (servidores privados) y **apoyo** (paquete de fundador).

### 11.2 Catálogo del MVP (precios orientativos 🔶; se probarán con la optimización de precios de Roblox)

| Producto | Tipo | Precio | Contenido (conocido) |
|---|---|---|---|
| Skins de cápsula (6 en el lanzamiento) | Producto de desarrollador | 49-249 R$ | Modelo, sonido de lanzamiento y apertura propios |
| Estelas de lanzamiento (5) | Producto de desarrollador | 49-149 R$ | Estela y partículas del vuelo |
| Marcos de revelación (3) | Producto de desarrollador | 79 R$ | Marco animado alrededor de la tarjeta de revelación |
| Poses de lanzamiento y celebración (4) | Producto de desarrollador | 49 R$ | Animación del avatar |
| Packs de decoración de base (3) | Producto de desarrollador | 99-199 R$ | 5-8 decoraciones temáticas |
| Tema de Estación «Laboratorio Neón» | Producto de desarrollador | 199 R$ | Suelo, paredes e iluminación |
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
- El nombre de la criatura aparece primero como una línea de **glifos de esa dimensión** (huellas, nudos o runas) que **se transforman** una a una en letras latinas, de izquierda a derecha y con un sonido «tic» de radio.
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
- **Tipografía:** fuentes de Roblox redondeadas y gruesas (por ejemplo, Fredoka One o Luckiest Guy para los títulos y Gotham/Builder Sans para el texto). Comprobaré la disponibilidad en la Fase 0.
- **Colores:** uno de marca (violeta dimensional `#7B5CFF`) más cian (`#29E0FF`) para la energía. Las rarezas usan la tabla de la §6.2 y cada dimensión tiñe su panel.
- **Escala:** UIScale según el tamaño de pantalla, UIAspectRatioConstraint y respeto a las zonas seguras (notch y barra superior de Roblox).
- **Animaciones de UI:** entradas de 0,15-0,25 s y números que «cuentan». Respetan el ajuste de reducir movimiento.

### 13.2 Las 11 pantallas

| # | Pantalla | Contenido clave | Notas para móvil y mando |
|---|---|---|---|
| 1 | **HUD** | Éter y Éter/s, botón LANZAR, barra de carga, selector de ancla, suerte actual (con ℹ), racha, accesos (Bestiario, Mejoras, Tienda, Base y Ajustes) y avisos | Botón LANZAR de ≥ 120 px en móvil, accesos en abanico; en mando, iconos con los botones correspondientes |
| 2 | **Inventario / Contención** | Rejilla de criaturas con filtros (dimensión, rareza, tamaño, mutación), orden, Exhibir, Liberar, liberación masiva con confirmación y **candado** | Selección con mando por rejilla; mantener pulsado para la selección múltiple en móvil |
| 3 | **Tienda** | Pestañas: Cápsulas, Estelas, Marcos, Base y Pase. **Vista previa en 3D antes de comprar**, el precio y un «Lo que recibes» explícito | Un solo botón de compra; nunca diseños engañosos |
| 4 | **Bestiario** | Pestañas por dimensión, rejilla de siluetas, ficha detallada (§6.9) y progreso de los sets | El modelo 3D gira con el dedo o el stick derecho |
| 5 | **Mejoras** | 4 tarjetas (Motor, Sintonizador, Estabilizador y Expositores) con el nivel, el efecto actual y el siguiente, el coste y «Comprar ×1 / ×10 / Máx.» | Sin compras con Robux aquí |
| 6 | **Selección de cápsula** | Skins que tienes, la equipada y la vista previa del lanzamiento | — |
| 7 | **Índice de dimensiones (ancla)** | Tarjetas de cada mundo: progreso del bestiario, mejor zona alcanzada, Sobrecarga actual, «Destacada hoy» y llave/coste de las bloqueadas, con un vistazo a las futuras («Próximamente») | Es también el selector de destino |
| 8 | **Estadísticas** | Lanzamientos, Perfectos, mejor racha, distancia máxima, tiempo jugado, descubrimientos por rareza y criatura más rara | — |
| 9 | **Clasificaciones** | Pestañas: Éter/s, % de bestiario, criatura más grande (m), Estación más querida y descubrimientos de la semana. Global y del servidor | Datos con caché (§17) |
| 10 | **Descubrimientos** | Feed en vivo de grandes hallazgos (servidor y global), primeros descubrimientos mundiales y «Tus mejores momentos» (grabar o compartir el clip) | Botón «Compartir» = PromptShareCapture |
| 11 | **Ajustes** | Gráficos, efectos y accesibilidad (§12.6), audio por canal, idioma, controles, privacidad (ocultar mi nombre en los anuncios globales) y códigos | — |

Además: modo edición de la base, ventana de visita, panel de probabilidades, notificaciones y el **modo cine** (oculta la UI, con una barra mínima para grabar).

### 13.3 Entrada unificada
- **Una sola capa de acciones** (ContextActionService o el sistema de *input actions*) que asigna teclado, táctil y mando.
- **Mando:**
  - navegación por GuiService.SelectedObject;
  - en cada pantalla, el foco inicial está definido y nunca queda atrapado;
  - las ayudas de botones cambian automáticamente al último dispositivo usado.
- **Pruebas** con el emulador de dispositivos de Studio: iPhone SE (pequeño), iPad, 1080p y 4K, más un mando real en la Fase 2.

---

## 14. Audio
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

## 16. Nombre y título

| Opción | Ventajas | Inconvenientes |
|---|---|---|
| **Throw into Dimensions** (actual) | Aprovecha la búsqueda «Throw…» de la tendencia; claro | Genérico y suena a la ola de clones |
| **Throw into Dimensions! 🌀** con el subtítulo de marca **«RIFT»** en el logo | Lo mejor de ambos: búsqueda más una marca recordable | El subtítulo debe ser visualmente fuerte |
| **Dimension Throw** | Corto | Peor para buscar |
| **Capsule Rift** | Marca única | Pierde la búsqueda «Throw» |

**Recomendación:** «**Throw into Dimensions!**» como título en Roblox, con el logo de la cápsula atravesando un portal. Las palabras de la marca dentro del juego serán «Cápsula», «Grieta» y «Estación». Mi búsqueda no encontró ningún juego de Roblox con ese nombre 🟡 (es una búsqueda web, no la búsqueda interna de Roblox; hay que comprobarlo en Roblox antes de publicar).

---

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
  server/                  (ServerScriptService)
    PlayerDataService      → ProfileStore: carga, guardado y migraciones
    LaunchService          → valida la barra y calcula el resultado completo
    RollService            → RNG en el servidor (Random.new)
    EconomyService         → Éter/s, fuera de línea, compras de mejoras
    BaseService            → parcelas, pedestales, decoración, Me gusta
    BestiaryService        → investigación, sets, récords
    DiscoveryService       → primeros descubrimientos mundiales, feed global (MessagingService y MemoryStore)
    LeaderboardService     → OrderedDataStore con caché
    ShopService            → MarketplaceService y ProcessReceipt idempotente
    EventService           → Tormenta de la Grieta, dimensión destacada
    AnalyticsService       → embudo y eventos personalizados (API por verificar en la Fase 0)
  client/                  (StarterPlayerScripts)
    InputController, LaunchController (barra), FlightDirector (trayectoria + cinta + cámara),
    RevealDirector (líneas de tiempo), UIController, BaseController, SettingsController,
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
- **Tamaño estimado:** con 400 criaturas, menos de 100 KB por perfil 🔶, muy lejos del límite de 4 MB por clave.
- **Primeros descubrimientos mundiales:** una clave de DataStore por especie, escrita con `UpdateAsync`, que solo guarda si la clave está vacía (operación atómica).
- **Clasificaciones:** OrderedDataStore, actualizadas cada pocos minutos con caché para respetar los límites de peticiones.
- **Feed global:** MessagingService con MemoryStore como respaldo de los últimos N.
- **Compras:** `ProcessReceipt` idempotente (no se entrega dos veces) y la propiedad del cosmético se guarda en el perfil.

### 17.6 Rendimiento

| Objetivo | Valor 🔶 |
|---|---|
| FPS | 60 en PC y ≥ 30 en móviles de gama baja |
| Criatura (triángulos) | ≤ 2 K (Común/Raro), ≤ 6 K (Épico/Legendario), ≤ 10 K (Mítico/Anomalía) |
| Texturas | Atlas de paleta de 256-1024 px |
| Bases de otros jugadores | StreamingEnabled y versiones simplificadas de las criaturas lejanas |
| Memoria del cliente | Probar en el emulador; presupuesto definido en la Fase 1 |

### 17.7 Captura y compartir ✅ (requiere verificarlo en directo)
- CaptureService permite:
  - grabar vídeo con `StartVideoCaptureAsync` y `StopVideoCapture`;
  - guardarlo en la galería con `PromptSaveCapturesToGallery`;
  - **abrir el menú nativo de compartir** con `PromptShareCapture` ([Roblox Docs](https://create.roblox.com/docs/reference/engine/classes/CaptureService)).
- Roblox Moments habla de clips de hasta 30 s ([DevForum](https://devforum.roblox.com/t/roblox-moments-a-new-era-of-user-generated-discovery-for-experiences-and-gameplay-is-here/3919813)) y hay una Upload API en beta ([DevForum](https://devforum.roblox.com/t/beta-content-sharing-apis-use-upload-api-and-recommendations-api-to-drive-discovery-and-engagement/4065417)).
- **Plan:** desde Legendario, ofrecer «¿Guardar este momento?» al final de la revelación. Es opcional y sin interrumpir.

---

## 18. Proceso de arte: de las imágenes de ChatGPT a Roblox

**Problema real:** ChatGPT genera imágenes 2D y Roblox necesita modelos 3D. Es el **mayor riesgo técnico** del proyecto, así que se valida primero (Fase 0).

**Proceso propuesto (estilo vóxel «juguete», el que usan los vídeos de referencia ✅):**
1. ChatGPT entrega **vistas ortográficas** de la criatura (frente, espalda, lados y arriba) sobre una **rejilla de píxeles** (32×32 o 64×64 según el tamaño), con fondo plano y paleta cerrada (§25).
2. Yo escribo un **script de tallado de vóxeles** (*visual hull*): cruza las siluetas de las vistas y colorea cada vóxel con la vista correspondiente. Genera un modelo de vóxeles y lo exporta a OBJ.
3. Limpieza: en MagicaVoxel (gratuito; lo haría el propietario en su PC) o automática en el script. Con *greedy meshing*, la malla queda en pocos triángulos con una textura de paleta.
4. **Piezas separadas** (cabeza, cuerpo, patas, alas, cola), según la hoja de despiece de ChatGPT → MeshParts → rig del arquetipo (Motor6D).
5. **Accesorios y escenario:** **Cube 3D** (`/generate` en el asistente de Studio, en beta ✅ [DevForum](https://devforum.roblox.com/t/beta-cube-3d-generation-tools-and-apis-for-creators/3558947)), piezas de Studio y modelado por bloques.

**Plan B:** si el tallado no da una calidad suficiente con 2 criaturas de prueba, se pasa a **criaturas construidas con piezas** (por bloques, que es el estilo de TFFA ✅) o a *low-poly* hecho a mano con Blender (gratuito). Cuesta más tiempo, pero es fiable. **Esta decisión (D7) se toma al final de la Fase 0, con los resultados delante.**

---

## 19. Plan de desarrollo por fases

| Fase | Duración 🔶 | Entregables | Hito de aprobación |
|---|---|---|---|
| **0. Cimientos y validación** | 1-1,5 semanas | Repositorio con Rojo, Config de datos, Odds/Formulas con pruebas, simulador en Luau; **greybox jugable**: barra, lanzamiento, vuelo con cinta y portal, revelación Rara y Legendaria con formas sencillas; **prueba de arte** con 2 criaturas (Chomplet y Volcanorex) | Tú pruebas la **sensación** (barra, cámara y revelación) y apruebas el estilo artístico (D7) |
| **1. Vertical slice: Isla Primordial** | 2-3 semanas | 10 criaturas con animación procedural y movimiento firma, todas las revelaciones (Común a Mítico), tamaños, mutaciones, guardado, base con 6-10 expositores, mejoras, HUD, inventario y mejoras en la UI, PC y móvil | Prueba con 5-10 personas: ¿juegan 20 minutos o más por su cuenta? Publicar 3 clips de prueba en TikTok para medir la reacción |
| **2. Contenido MVP** | 3 semanas | Mares Corsarios y Reino de los Dragones, 3 Anomalías, Ancla + Sobrecarga, Barrera, bestiario completo, sets, récords, primeros descubrimientos, clasificaciones, Descubrimientos, Ajustes y accesibilidad, mando, personalización y visitas en la base, Tormenta de la Grieta y dimensión destacada | Partida completa de 4 h sin errores graves |
| **3. Monetización, analítica y pulido** | 1,5-2 semanas | Tienda y 15-20 cosméticos, Paquete Fundador, Estudio de Creador, servidores privados, embudo de analítica, optimización (móvil de gama baja), localización EN/ES/PT, modo cine y captura, icono y miniaturas | **Lanzamiento suave**: público sin anuncios durante 7-10 días, midiendo los KPI (§23) |
| **4. Lanzamiento y operación** | Continua | Campaña en TikTok, anuncios si los KPI lo justifican, *admin events*, **una actualización cada 2-3 semanas** (Arenas de los Faraones → Cumbres del Olimpo → Red de Neón → Yermo Mutante → Vacío Estelar) y el Pase Dimensional por temporadas | Decidir con datos semana a semana |

**Total hasta el lanzamiento público: unas 9-11 semanas** 🔶, a tiempo parcial y según la disponibilidad del propietario para probar y del arte de ChatGPT.
**Riesgo de plazo:** el arte. Si ChatGPT entrega las hojas P0 en la primera semana, el plan se cumple.

---

## 20. Alcance realista del MVP

| ENTRA ✅ | NO ENTRA ❌ (se pospone) |
|---|---|
| 3 dimensiones con 5 zonas cada una | Las otras 7 dimensiones |
| 30 criaturas y 3 Anomalías | Intercambio |
| 6 tamaños y 5 mutaciones (una por criatura) | Mutaciones combinadas |
| Ancla, Sobrecarga y Barrera | Lanzamiento cooperativo |
| 4 mejoras, llaves y expositores (6-30) | Visitas entre servidores |
| Bestiario, investigación, sets, récords y primeros descubrimientos | Clanes o grupos dentro del juego |
| Base con hábitats, 20 decoraciones, 5 temas y visitas en el servidor | Base de varias plantas |
| 11 pantallas en PC, móvil, tableta y mando | Suscripción y Rewarded Video (se añaden en la Fase 4) |
| Tormenta de la Grieta y dimensión destacada | Pase Dimensional (llega en la primera actualización) |
| Tienda cosmética (15-20 objetos), Fundador, Estudio de Creador y servidor privado | Evento de invierno (Reino Glaciar) |
| Ajustes de accesibilidad y efectos | El «Impulso de portal» salvo que el *playtest* lo pida |
| Modo cine y compartir clips | — |
| EN/ES/PT | Otros idiomas (traducción automática de Roblox) |

---

## 21. Estrategia de lanzamiento en TikTok

### 21.1 Cuentas
- **Cuenta principal en inglés** y **secundaria en español** (también se publica en YouTube Shorts con la misma pieza).
- Formato vertical 9:16, grabado con el modo cine y el texto del juego en el idioma de la cuenta.

### 21.2 Fases

| Momento | Contenido | Frecuencia |
|---|---|---|
| **3-4 semanas antes** | *Devlog* «Hago un juego de Roblox con 50 €» (en español funciona la historia personal): la barra, el primer portal, la primera criatura en 3D, «¿qué dimensión añado?» (encuesta en comentarios) | 3-4 a la semana |
| **Lanzamiento suave** | Pruebas de *hooks* con clips reales del juego; medir el % de visualización completa, los guardados y los comentarios «¿cómo se llama el juego?» | 1 al día |
| **Lanzamiento** (viernes o sábado) | 2-3 piezas al día durante 10 días; *admin event* en directo; códigos reales de cosméticos (sin suerte) anunciados en TikTok | Diario |
| **Operación** | Cada actualización: tráiler de 15 s del mundo nuevo; Tormenta de la Grieta cada sábado (cuenta atrás) | 4-7 a la semana |

### 21.3 Pilares de contenido (con *hook* en el primer segundo)
1. **«First throw btw»:** primer lanzamiento en un mundo y revelación Legendaria o Mítica. Es el formato que ya funciona en la tendencia ✅ (vídeo 2 de referencia).
2. **«1 in 75,000,000»:** el número exacto en pantalla, con el contador subiendo.
3. **«Guess the creature»:** la silueta y los glifos sin descifrar; la respuesta en los comentarios.
4. **«I was the FIRST in the world to find…»:** primeros descubrimientos (los jugadores lo graban por su cuenta).
5. **Comparativas de tamaño:** Normal a Titánico con la regla holográfica.
6. **«Can this capsule break the barrier?»:** choque con la Barrera y vistazo al mundo siguiente.
7. **Desarrollo y transparencia:** «Este juego no vende suerte; estas son las probabilidades reales». Diferencia el juego y da confianza a los padres.

### 21.4 Apoyos dentro del juego
- Modo cine gratuito, compartir clips, marca de agua sutil con el nombre del juego y botón «Copiar código de amigo».
- **Códigos de creador** para microcreadores: un cosmético exclusivo por creador (sin suerte) y un enlace del grupo.
- **Lucha contra la estafa de los «códigos falsos»** que sufre TFFA 🟡: publicar siempre los códigos oficiales en el grupo y en el propio juego.

### 21.5 Qué medir
- Además de las visualizaciones: **% de visualización completa, guardados, comentarios que preguntan por el juego, seguidores por vídeo y, sobre todo, las visitas al juego** el mismo día (en las estadísticas de Roblox).
- **Las visualizaciones no son rentabilidad.** Lo que manda es la retención D1/D7 del juego.

---

## 22. Presupuesto (0-50 €) y escenarios de ingresos

### 22.1 Presupuesto

| Partida | Coste | Comentario |
|---|---|---|
| Roblox Studio, Rojo, Wally, Lune, Git, VS Code, Blender, MagicaVoxel, Audacity y Python | 0 € | Todo gratuito |
| Cube 3D | 0 € | Beta |
| Audio (biblioteca de Roblox y SFX sintetizados) | 0 € | Verificar la cuenta para el límite de 2.000 subidas cada 30 días ✅ |
| ChatGPT y Claude Code | Fuera del presupuesto | Suscripciones que ya tienes (confírmalo) |
| **Robux para pruebas** (comprar tus propios productos en pruebas reales y crear un grupo si hace falta) | ~5-10 € | Las compras en Studio son simuladas y gratuitas; en el servidor real, conviene una prueba de extremo a extremo |
| **Ads Manager** (anuncios de Roblox) | **~30-40 €** | **Solo si** el lanzamiento suave da D1 ≥ 25 %. Mínimo oficial: 10 créditos (5 al día durante 2 días); evaluar a los 7-10 días ✅ ([DevForum](https://devforum.roblox.com/t/leveling-up-ads-manager-with-new-features/3587640)) |
| Reserva | ~0-5 € | Imprevistos |
| **Total** | **≤ 50 €** | Sin pagar nada antes de validar |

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
| Fase 0 | Tu valoración de la sensación | «Me apetece lanzar otra vez» | Iterar barra, cámara y revelación antes de producir contenido |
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
| **La ola «Throw…» se agota** antes del lanzamiento (marzo de 2027) | Media-alta | Alto | La identidad no depende de la ola (mundos, colección); se puede cambiar el título; lanzar cuanto antes y con un alcance contenido |
| **Se percibe como otro clon** | Media | Alto | Enseñar portales y mundos en el icono, el tráiler y TikTok; mensaje de «0 suerte de pago» |
| **El proceso de arte no da la calidad** | Media | Alto | Prueba en la Fase 0 con plan B (construcción por bloques o *low-poly*) |
| **Ampliación del alcance** | Alta | Alto | Este documento fija el MVP; todo lo demás se pospone |
| **Ingresos bajos sin suerte de pago** | Media | Medio | Catálogo cosmético amplio y deseable, pase de temporada, servidores privados; aceptarlo como decisión de marca |
| **Dependencia de tus pruebas en Studio** (yo no puedo ejecutar Studio) | Segura | Medio | Lógica probada con Lune; listas de prueba cortas; vídeos de pantalla |
| **Pérdida de datos o duplicados** | Baja | Muy alto | ProfileStore, guardado antes de la animación, ProcessReceipt idempotente y versiones del esquema |
| **Exploits** | Media | Medio | Autoridad del servidor (§17.3) |
| **Normativa de Roblox y edad** (terror suave, compras) | Baja | Alto | Terror solo «cute-creepy»; rellenar con cuidado el cuestionario de madurez; nada de azar de pago (evita la obligación de publicar probabilidades de cajas de pago y conflictos legales en algunos países) |
| **Sin presupuesto para anuncios si los KPI fallan** | — | — | Es la decisión correcta: no se compra tráfico para un juego que no retiene |
| **Parecido de algún nombre o diseño** con propiedad intelectual ajena | Baja-media | Alto | Revisar los nombres y comprobar las siluetas antes de producir |

---

## 25. Lista de imágenes para ChatGPT (por prioridad)

> **Regla:** yo **no** genero imágenes. Esta lista es el encargo para ChatGPT como director de arte. El nombre de archivo indica la prioridad y el orden.

### 25.1 Especificaciones comunes (obligatorias)
- **Formato:** PNG de 1024×1024 o más (las *key art* en 16:9, de 1920×1080).
- **Referencias de modelo** (criaturas, cápsula, objetos):
  - **vista ortográfica**, sin perspectiva;
  - **luz plana**, sin sombras proyectadas;
  - **fondo gris neutro liso** (`#808080`);
  - la misma escala en todas las vistas;
  - **sin texto** dentro de la imagen.
- **Rejilla de píxeles** (si aprobamos el estilo vóxel): cada vista sobre una cuadrícula visible de 32×32 (criaturas pequeñas) o 64×64 (grandes), con colores planos y como máximo **12-16 colores por criatura**, con la paleta en HEX al lado.
- **Hoja de despiece:** cada pieza móvil separada (cabeza, torso, patas, alas, cola, mandíbula) con sus puntos de unión marcados.
- **Prohibido:** personajes, logos o estilos reconocibles de terceros (Pokémon, Jurassic Park, Disney, Minecraft, juegos de la competencia) y marcas de agua.
- **Coherencia:** las mismas proporciones de «juguete», el mismo grosor de contorno y la misma familia de paletas en todo el proyecto.
- **Nombre de archivo:** `P0-08b_chomplet_ortho_front.png`, es decir, `prioridad-número_nombre_tipo_vista`.

### 25.2 Plantilla de prompt (en inglés, que suele dar mejores resultados)

```
Orthographic [FRONT / BACK / LEFT / RIGHT / TOP] view of [CREATURE NAME], an original cute-but-cool
[ANIMAL CONCEPT] creature for a Roblox game, chunky toy-like voxel style, [32x32 / 64x64] pixel grid visible,
flat colors, max [12] colors, palette: [HEX LIST], flat even lighting, no shadows, no perspective,
plain #808080 background, centered, full body, same scale as previous views, no text, no watermark,
not resembling any existing franchise.
```

Variantes: «exploded parts sheet with joints marked», «4 key poses: idle, walk, signature move [X], reveal pose», «turnaround 3/4 view for color reference».

### 25.3 P0: imprescindibles para la Fase 0 y el inicio de la Fase 1 (unas 50 imágenes)

| # | Imagen | Cantidad | Para qué |
|---|---|---|---|
| P0-01 | **Exploración de estilo:** la misma criatura (Chomplet) y la cápsula en 3 estilos (vóxel juguete, *low-poly* facetado e híbrido juguete de vinilo) | 3 | Decidir D7 |
| P0-02 | **Logo** «Throw into Dimensions!» con el subtítulo RIFT y la cápsula atravesando un portal; fondo transparente | 3 opciones | Identidad |
| P0-03 | **Cápsula dimensional base:** vistas ortográficas (frente, lado, arriba, atrás), vista 3/4 y despiece (carcasa, núcleo, aletas, anillo de luz) | 6 | Modelo principal |
| P0-04 | **Secuencia de apertura de la cápsula** | 4 fotogramas | Animación de revelación |
| P0-05 | **Pose de lanzamiento del avatar** (preparación, tensión, suelta, seguimiento) | 4-6 fotogramas | Animación del lanzamiento |
| P0-06 | **Muelle de Lanzamiento:** concepto, planta cenital y plataforma individual en ortográfica | 3 | Mapa central |
| P0-07 | **Mapa del servidor** visto desde arriba: el Muelle central y 8 parcelas en círculo | 1 | Distribución |
| P0-08 | **Isla Primordial:** *key art*, hoja de paleta y luz, **6 módulos de recorrido** vistos de lado (playa, selva, río, volcán, nidos y cráter), referencia de cielo y diorama de aterrizaje | ~10 | Vertical slice |
| P0-09 | **Portal de la Isla Primordial** (frente y 3/4) | 2 | Transición |
| P0-10 | **Hojas completas de 2 criaturas de prueba (Chomplet y Volcanorex):** 5 vistas ortográficas sobre rejilla, despiece, paleta, 4 poses clave y vista 3/4 a color | ~2 × 9 | Prueba del proceso de arte |
| P0-11 | **Storyboards de revelación:** Común, Raro, Legendario y Mítico | 6-8 viñetas cada uno | Dirección de cinemáticas |
| P0-12 | **Sistema visual de rarezas:** colores, formas de icono, marcos de tarjeta, insignias y muestras de tipografía | 2 | UI y VFX |
| P0-13 | **HUD** en maqueta: móvil horizontal y PC 16:9, más los estados de la barra (cargando, franja, Perfecto, fallo) | 4 | UI principal |
| P0-14 | **Alfabeto de glifos** de las 3 dimensiones (26 glifos por mundo, en rejilla) | 3 | Descifrado de señal |
| P0-15 | **Tarjeta de revelación** (nombre, rareza, tamaño en metros, mutación y «1 en N») | 2 | UI de revelación |

### 25.4 P1: producción del MVP (Fases 1-2) (unas 150-180 imágenes)

| # | Imagen | Cantidad |
|---|---|---|
| P1-01 | Hojas completas de las otras **8 criaturas** de la Isla Primordial (como P0-10) | 8 hojas |
| P1-02 | **Mares Corsarios:** *key art*, paleta y luz, 6 módulos, portal, cielo y diorama | ~10 |
| P1-03 | Hojas completas de las **10 criaturas** de los Mares Corsarios | 10 hojas |
| P1-04 | **Reino de los Dragones:** *key art*, paleta y luz, 6 módulos, portal, cielo y diorama | ~10 |
| P1-05 | Hojas completas de las **10 criaturas** del Reino de los Dragones | 10 hojas |
| P1-06 | Hojas de las **3 Anomalías** más el storyboard de la revelación «glitch» | 3 hojas + 8 viñetas |
| P1-07 | **Hoja de mutaciones:** Volcanorex en las 5 mutaciones, con notas de material, brillo y partículas | 1-2 |
| P1-08 | **Comparativa de tamaños:** los 6 tamaños junto a un avatar de Roblox, más la regla holográfica | 2 |
| P1-09 | **Barrera dimensional** (intacta, agrietada y rota) | 3 |
| P1-10 | **Pantallas de UI:** Inventario, Tienda, Bestiario (lista y ficha), Mejoras, Selección de cápsula, Índice de dimensiones, Estadísticas, Clasificaciones, Descubrimientos, Ajustes, Panel de probabilidades, Edición de base y Visita, en móvil y PC | ~26 |
| P1-11 | **Conjunto de iconos** (Éter, mejoras, rarezas, tamaños, mutaciones, dimensiones, menús) | ~40 iconos en 2-3 hojas |
| P1-12 | **Estación Dimensional:** concepto, planta, pedestal base y 3 hábitats (uno por dimensión) | ~6 |
| P1-13 | **Decoraciones de base** (20 objetos en vistas 3/4 y ortográficas sencillas) | ~6 hojas |
| P1-14 | **Temas de Estación** (5: suelo, pared y luz) | 5 |
| P1-15 | **Skins de cápsula** (6 de tienda, 3 ganables y la de Fundador) en ortográfica | ~10 |
| P1-16 | **Estelas de lanzamiento** (5) y **marcos de revelación** (3) | ~8 |
| P1-17 | **NPC Doctora Vex** (holograma guía): hoja de personaje y 3 expresiones | 2 |
| P1-18 | **Hojas de poses de los 5 arquetipos** (idle, andar o volar, ataque o firma) como referencia de animación | 5 |
| P1-19 | **Tormenta de la Grieta:** cielo, efectos y banner del evento | 3 |

### 25.5 P2: lanzamiento y operación (Fases 3-4)

| # | Imagen | Cantidad |
|---|---|---|
| P2-01 | **Icono del juego** en Roblox (512×512): 3 opciones para pruebas A/B | 3 |
| P2-02 | **Miniaturas** 16:9 (1920×1080): portales, revelación Mítica, base y comparativa de tamaños | 5 |
| P2-03 | **Plantillas y overlays para TikTok** (9:16): marco de clip, portada y texto de *hook* | 5 |
| P2-04 | Banner y logo del **grupo de Roblox** | 2 |
| P2-05 | **Insignias** (*badges*) de logros | ~20 |
| P2-06 | Pantalla de carga | 1-2 |
| P2-07 | **Arte del Pase Dimensional** (temporada 1) | 2 |
| P2-08 | **Conceptos de las dimensiones futuras:** Arenas de los Faraones, Cumbres del Olimpo, Red de Neón, Yermo Mutante, Vacío Estelar y Reino Glaciar (*key art* y 3 siluetas de criaturas cada una) | ~24 |
| P2-09 | Producto del **Paquete Fundador** y estatua de base | 2 |

**Orden de entrega recomendado:** P0-01 → P0-03 → P0-10 → P0-12/13 → el resto de P0. **No hace falta P1 hasta que esté aprobado el estilo (D7).**

---

## 26. Próximos pasos tras tu aprobación
1. Apruebas (o corriges) las decisiones D1-D11 de este documento.
2. Mientras tanto, ChatGPT genera **P0-01, P0-03 y P0-10** para la prueba de arte.
3. Creamos el repositorio privado del juego (D10) y empiezo la **Fase 0**. Solo entonces empiezo a programar.
4. Al final de la Fase 0 te envío un greybox jugable en Studio con instrucciones de sincronización y una lista de pruebas de 10 minutos.

---

## Fuentes

**Roblox (oficiales):**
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
