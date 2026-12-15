# Variedad a largo plazo: Creature Adventures

Documento corto de diseño. Presupuesto 0 €, pensado para móvil y para las seis dimensiones.

## El problema

El ciclo actual (entrenar, lanzar, descubrir, generar Éter) funciona, pero conseguir una criatura nueva solo cambia una cifra: más Éter por segundo. Una criatura común deja de servir en cuanto llega otra mejor. Queremos que cada especie **abra algo que hacer**, no solo que sume.

## Principios

1. Cada especie aporta una forma de jugar (habilidad), no solo ingresos. Las comunes deben seguir siendo útiles.
2. Las recompensas son siempre **garantizadas** y se ganan con habilidad, exploración o colección. Nada de azar de pago.
3. Sin presión: nada caduca, nada se pierde al desconectarse y no hay rachas de inicio de sesión.
4. Competición sana: lo primero es superar tu propio récord. Comparar con amigos o con el servidor, sin castigar al que va detrás.
5. Partidas cortas (30–60 s) y controles de pocos botones que funcionen igual en móvil y en PC.
6. Rendimiento: el contenido de cada minijuego se construye solo en el cliente del jugador, con pocas piezas y sin físicas.
7. No añadimos un sistema nuevo si uno existente puede hacer el trabajo.

## Los diez sistemas estudiados

| Sistema | Propuesta | Coste y móvil | Seis dimensiones |
|---|---|---|---|
| **Creature Adventures** | Minijuegos cortos que se juegan con una criatura propia. El primero es el Sendero (ver abajo). | Contenido local del cliente, unas 300 piezas ancladas. | Un sendero por dimensión, con obstáculos temáticos. |
| **Habilidades por especie** | Cada arquetipo tiene una habilidad: Carrera, Embestida o Planeo. | Reutiliza los arquetipos y animaciones que ya existen. | Las especies nuevas se asignan a una de las tres; más adelante, una cuarta como mucho. |
| **Carreras de obstáculos** | El Sendero es la primera. Cuenta el tiempo y hay récord personal. | Simulación propia, sin físicas de Roblox. | Cambian la decoración y los obstáculos; las reglas son las mismas. |
| **Desafíos cooperativos** | Fase 3: dos o más amigos recorren el mismo sendero y suman gemas para una meta compartida. Todos reciben la recompensa completa. | El servidor solo valida el total. | Una meta por sendero. |
| **Jardines** | Fase 3: decoraciones que se ganan en el Sendero (no se compran con Robux) para colocar en la parcela. | Piezas voxel ya generadas por nuestras herramientas. | Un juego de decoración por dimensión. |
| **Interacciones** | Fase 2: acariciar, alimentar, jugar y que te acompañe. Se usan las animaciones de los modos que ya existen: comer, saltar, rugir, sentarse. | Solo cliente, con un aviso de proximidad por criatura cercana. | Igual en todas. |
| **Progresión visual** | Fase 2: objetivos por criatura, como terminar 3 senderos o encontrar su ficha. Cada objetivo cumplido añade un detalle visual (collar, brillo, estela). | Un atributo por criatura y pocas piezas extra. | Los objetivos se repiten en cada sendero. |
| **Eventos temáticos** | Fase 4: variantes temporales del sendero, como Noche de Faroles en Buccaneer Seas. Las recompensas del evento se pueden seguir consiguiendo después: nada se pierde. | Solo cambian datos y decoración. | Un evento por dimensión y año. |
| **Recompensas garantizadas** | Terminar, gemas, estrellas por tiempo y fichas de exploración. Todo tiene un valor fijo que se conoce antes de jugar. | Cálculo en el servidor. | La escala de las recompensas sigue al Éter por segundo del jugador. |
| **Récords amistosos** | Récord personal por sendero y los mejores tiempos del servidor al terminar. Sin listas globales de momento. | Atributo del jugador; sin DataStore ordenado todavía. | Un récord por sendero. |

## Habilidades (prototipo)

| Habilidad | Arquetipos | Qué hace en el Sendero |
|---|---|---|
| Carrera | Biped, Swimmer, Serpent, BigSerpent, Tentacles | Acelera un momento y atraviesa los troncos sin tropezar. Abre la puerta veloz. |
| Embestida | Quadruped, BigQuadruped, BigBiped, Crab, Whale | Rompe rocas y cajas, que guardan gemas. Abre el muro agrietado. |
| Planeo | Flyer, Floater, Jelly, Puffer | Vuela sobre todo un rato y recoge las gemas altas. Llega a la cornisa. |

Cada sendero esconde **tres fichas**, una por habilidad. Para conseguirlas todas necesitas al menos tres especies distintas: así una criatura nueva desbloquea juego. El sendero se puede terminar con cualquier criatura, sin habilidad, y la velocidad no depende de la rareza: una común corre igual que una mítica.

## Plan por fases

- **Fase 0 (hecha):** corrección de las dominadas, la pesa y el lanzamiento; interfaz de entrenamiento apartada del cuerpo; desafíos sin límite de tiempo.
- **Fase 1 (este prototipo):** el Sendero en Primordial Isle, con una criatura propia, tres habilidades, tres fichas, estrellas por tiempo y récord personal.
- **Fase 2, solo si el Sendero divierte:** interacciones con las criaturas de la parcela y objetivos visuales por criatura.
- **Fase 3:** sendero de Buccaneer Seas, modo cooperativo con amigos y decoraciones de jardín.
- **Fase 4:** eventos temáticos y senderos de las dimensiones 3 a 6 a medida que se abran.

## Por qué el Sendero primero

- Pone a prueba la hipótesis principal: si cambiar de especie cambia la forma de jugar.
- Reutiliza lo que ya tenemos: modelos voxel, animaciones de carrera, arquetipos y Éter. No hace falta otra moneda.
- Se puede probar con un solo jugador en Studio.
- Las partidas son cortas y los controles caben en tres botones táctiles.
- Es barato: unas pocas piezas, solo en el cliente, y la simulación se puede comprobar con pruebas automáticas.

## Cómo decidir si funciona (prueba en Studio)

- ¿Apetece repetir para bajar el tiempo o para conseguir la ficha que falta?
- ¿Se nota la diferencia entre Carrera, Embestida y Planeo?
- ¿Una criatura común se siente igual de buena que una rara?
- ¿Se entiende sin leer instrucciones en menos de una partida?
- ¿Va fluido en un móvil modesto?

Si la respuesta es mayoritariamente sí, pasamos a la fase 2. Si no, se ajusta el Sendero antes de añadir nada más.

## Estado del prototipo (Sendero de criaturas)

- **Dónde:** una puerta de piedra con el cartel «Sendero de criaturas» en la plaza, entre la zona de lanzamiento y el laboratorio. Con E (o tocando el aviso) se abre la ventana para elegir criatura.
- **Controles:** A y D o las flechas para cambiar de carril, Espacio para saltar y Mayús o E para la habilidad. En móvil: deslizar o usar los botones en pantalla.
- **Recorrido:** 1000 studs, unos 30 s. Tiene troncos, rocas, cajas, tres huecos y tres fichas:
  - el muro agrietado (Embestida);
  - la cornisa alta (Planeo);
  - la puerta veloz (Carrera).
- **Reglas:** chocar te frena y te aparta de carril. Caer en un hueco suma 1,2 s y sigues corriendo: no se pierde nada. Si sales a mitad de carrera, ni ganas ni pierdes.
- **Recompensas fijas:** se muestran antes de correr y se pagan siempre que el servidor valida la carrera:
  - llegar a la meta;
  - cada gema recogida;
  - cada ficha nueva;
  - cada estrella nueva;
  - mejorar tu récord.
- **Récord:** tu mejor tiempo y los tres mejores tiempos del servidor al terminar.
- **Modo DEV:** en la pestaña de desafíos, «Reiniciar el sendero» borra tu récord, tus estrellas y tus fichas.
- **Comprobado automáticamente:**
  - un bot termina el recorrido con las tres habilidades y sin ellas;
  - cada ficha solo se consigue con su habilidad;
  - todas las rocas dejan un carril libre;
  - el servidor rechaza tiempos imposibles;
  - el cliente completa carreras en un entorno simulado (`tests/trail_runtime.luau`).
- **Sin probar en Roblox Studio todavía.**
