# Investigación en TikTok · apertura de cajas y tienda (v0.3)

## Cómo se hizo y sus límites
- La red de este entorno bloquea `tiktok.com`: no pude abrir ni descargar los vídeos.
- Los encontré con el buscador de vídeos cortos de vidIQ. Cada uno lo analizó el modelo de vídeo de vidIQ fotograma a fotograma, con marcas de tiempo.
- Las observaciones de abajo salen de esos análisis, no de verlos yo. Repásalas en tu móvil antes de darlas por buenas.
- Analicé **4 clips de 4 juegos**; pediste entre 6 y 10.
- Me quedé sin créditos de vidIQ tras el cuarto análisis. Un quinto vídeo (`@child9097/video/7713330554204278019`, Rob Run) ya no existía y se devolvió el crédito.
- No he inventado métricas ni explico por qué se hicieron virales.

## Clips analizados

### 1. Pet Simulator X: cofre del cielo, Huge Agony
https://www.tiktok.com/@xk.kyley/video/7700374035904957718

**Segundo clave: 0:04**

- **Juego:** cámara fija en tercera persona. La barra de vida del cofre baja durante unos 3,5 s; esa es la anticipación.
- **Revelación (0:04):** el cofre se rompe y en el mismo instante aparecen un aviso («A Huge Agony dropped from the chest!») y una explosión de partículas. Ocupan, respectivamente, un 5 % y un 15 % de la pantalla.
- **Inventario:** a los 0:07 se abre «Your Pets!», que ocupa un 65–70 % de la pantalla, y entre 0:11 y 0:13 el jugador equipa la mascota.
- **Montaje:** el texto superior, la música que sustituye todo el audio del juego y el recorte 9:16 los añadió el creador.

### 2. Toilet Tower Defense: Santa Crate
https://www.tiktok.com/@ridi3ditz/video/7715192234932522262

**Segundo clave: 0:05**

- **Montaje:** el creador corta las animaciones de apertura, así que los resultados salen al instante. El texto y la música también son añadidos.
- **Juego:** cada resultado es un cartel de rareza con una vista 3D de la unidad, y los menús tapan un 80 % de la pantalla.
  - Épica (Reindeer Speakerman): 0:02–0:04.
  - Legendaria con brillo amarillo (Elf Camerawoman): 0:04–0:06.
- **Control:** el jugador vuelve al lobby entre 0:09 y 0:11.

### 3. Juego de lanzar y sortear: nombre no confirmado
https://www.tiktok.com/@usersmqadckv4d/video/7713637057762954509

**Segundo clave: 0:46**

El hashtag #lassoanimalsroblox apunta a «Lasso Animals», pero no aparece en pantalla.

| Tiempo | Qué pasa |
|---|---|
| 0:00–0:01 | Barra de fuerza. |
| 0:01–0:16 | La cámara sigue el lanzamiento mientras las probabilidades suben. Los resultados comunes se resuelven al principio. |
| 0:17 | Corte seco a una vista frontal fija con fondo oscuro, una silueta «???» y un botón **SKIP >>**. |
| 0:22–0:29 | Tirada de mutación. |
| 0:30–0:39 | Tirada de tamaño, con golpes sonoros. |
| 0:40–0:45 | La silueta se carga hasta llenarse de color. |
| 0:46 | Sacudida de pantalla, «BEYOND BEYOND INFINITE!», partículas en más del 80 % de la pantalla y fanfarria. |

- **Sonido:** se oyen efectos del juego por debajo de la música del creador. El texto también es suyo.
- **Control:** el vídeo termina antes de que el jugador lo recupere.

### 4. Simulador de repartidor: la interacción cotidiana
https://www.tiktok.com/@deliverydriveruk/video/7710397031251987734

**Segundo clave: 0:15**

Lo publica la cuenta del propio desarrollador; el nombre del juego no sale en pantalla.

| Tiempo | Qué pasa |
|---|---|
| 0:00–0:01 | Primera persona, con una caja en las manos; aparece «[E] Use intercom». |
| 0:02–0:07 | La cámara se acerca suave hasta fijarse en el teclado, que ocupa un 50 % de la pantalla. Suenan tonos de marcación y el timbre. |
| 0:08–0:12 | La cámara se aleja y el jugador recupera el control. Suena el tono de «No answer». |
| 0:13–0:17 | Interfaz del móvil (un 75 % de la pantalla en vertical). Al abrir la puerta salen un cartel verde y el sonido del pestillo. |
| 0:18–0:29 | Timbres del ascensor. |
| 0:30–0:36 | El paquete se deja en una zona marcada con una silueta brillante. Luego se encuadra con la cámara del móvil: suena el obturador, aparece «Swipe to finish» y un timbre de confirmación. |

- **Montaje:** el creador añadió texto y música de fondo por debajo del audio del juego.

### Encontrados pero no analizados (sin créditos)
No los usé para decidir nada:
- https://www.tiktok.com/@real_mustard/video/7710384015093632270 (servir clientes en un mercado navideño)
- https://www.tiktok.com/@throw_a_seed/video/7716166172210760999
- https://www.tiktok.com/@eliot_gaming1/video/7716138003726437650 (inventario)
- https://www.tiktok.com/@el.principegg/video/7686052985561959702 (huevos, en español)

## Tres decisiones para Lost Pair

### 1. La apertura común es corta y se entiende sin leer
- **Lo que vi:** en Pet Simulator X la caída se comunica en el mismo instante en que se rompe el cofre, con aviso y partículas. En Toilet Tower Defense el cartel de rareza y la vista 3D salen a la vez.
- **Qué hice:**
  - De tocar la caja a poder decidir pasan **0,9 s**.
  - La rareza va en la tarjeta del cliente, sin tapar la zapatilla.
  - **Skip** deja exactamente el mismo estado.
- **Cómo se comprueba:** `tests/simulacion.lua` mide el tiempo entre el toque y la aparición de *Buy · €580* (≤ 1 s). También comprueba que saltar no cobra, no repite sonidos y deja la tapa abierta igual. La apertura en el servidor es idempotente: abrir dos veces no hace nada.

### 2. La exclusiva tiene su propia anticipación, pero corta y siempre saltable
- **Lo que vi:**
  - El juego de lanzar oscurece la escena, enseña una silueta y ofrece SKIP. Hasta el clímax pasan unos 30 s; para una tienda es demasiado.
  - En 3 de los 4 clips el creador sustituyó el audio del juego por música, así que la revelación tiene que leerse sin sonido.
- **Qué hice:**
  - Señal de 0,9 s: el taller se atenúa, la caja late en dorado y aparece «Something special…».
  - Pausa de 0,35 s.
  - Apertura y giro de 1,8 s, con una franja de luz que recorre la luna dorada.
  - Instante limpio de 1,5 s sin interfaz, con la pieza encuadrada para recortarla en 9:16.
  - Después vuelve la oferta. Total: **4,6 s**.
  - **Skip** funciona desde el primer fotograma (en el instante limpio, tocar en cualquier parte).
  - Con **movimiento reducido** la cámara corta en vez de desplazarse, la pieza no gira y la luz se enciende fija (4,3 s).
- **Cómo se comprueba:** la simulación verifica que:
  - el brillo baja y vuelve;
  - la interfaz desaparece al menos 1,45 s (1,15 s con movimiento reducido);
  - la luz recorre la luna (0,54 studs);
  - la pieza entera cabe en la franja 9:16 central;
  - la luna mira a cámara;
  - todo dura ≤ 5 s;
  - en movimiento reducido la cámara sólo pasa por posiciones fijas.

### 3. Las acciones cotidianas suenan y la cámara va al objeto y vuelve
- **Lo que vi:** en el repartidor la cámara se acerca al teclado a los 0:02 y se aleja a los 0:08, con un sonido para cada paso: tonos, pestillo y obturador.
- **Qué hice:**
  - Pasos al entrar y el golpe de cartón sobre madera en el fotograma exacto del contacto.
  - Tapa y papel de seda al abrir, caja registradora al comprar y obturador al publicar.
  - La cámara baja hacia la caja al abrirla y vuelve al cerrar la lupa o el ordenador.
- **Cómo se comprueba:** la simulación avanza fotograma a fotograma y verifica que el golpe suena en el mismo fotograma en que la caja toca el mostrador, y que en el anterior aún estaba en el aire.
