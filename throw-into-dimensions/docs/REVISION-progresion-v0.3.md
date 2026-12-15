# Revisión de garantías y progresión (v0.3)

Todas las cifras salen del simulador `tools/economy/sim.py`, que juega con jugadores virtuales. **No son datos de jugadores reales**; hay que confirmarlas probando el juego.

Para repetir la medición:

```
python3 tools/economy/sim.py 40 10 collection
```

El resultado completo está en `tools/economy/sim_result.txt`.

## 1. ¿Las garantías hacen el juego repetitivo?

**No.** La garantía (*pity*) casi nunca se activa:

| Tiempo jugado | Épicas que vienen de la garantía | Legendarias que vienen de la garantía |
|---|---|---|
| primeros 15 min | 12–17 % (normalmente solo la primera Épica) | 0 % |
| primeros 30 min | 4–10 % | 0 % |
| primera hora | 1–2 % | 0 % |
| 10 horas | 0 % | 0 % |

La Legendaria garantizada (a los 400 lanzamientos) no se ha activado nunca en la simulación, porque siempre llega antes una de forma natural. Sirve solo como red de seguridad.

Había un problema pequeño. La Épica garantizada podía ser una especie que ya tenías: pasaba en el 8–15 % de las garantías.

**Cambio aplicado: garantía inteligente.**
- Si te falta alguna especie de esa rareza, la criatura garantizada es una de las que no tienes.
- Ahora el 0 % de las garantías son repetidas.
- Código: `Odds.rollCreature`. Pruebas: 20 casos en `tests/run.luau`.

## 2. El problema real: la suerte llega a su máximo en 1 hora

Esto **no lo causan las garantías**, pero es lo que más repetición produce en la v0.3:

| Tiempo | Común | Infrecuente | Rara | Épica | Legendaria | Mítica |
|---|---|---|---|---|---|---|
| 0–15 min | 57 % | 27 % | 13 % | 3 % | 0,2 % | 0 % |
| 15–30 min | 30–43 % | 15–21 % | 30–45 % | 5–9 % | 0,6–1,2 % | 0 % |
| 30–60 min | 6–18 % | 3–9 % | 60–68 % | 12–21 % | 1–2 % | 0,1–0,2 % |
| a partir de 1 h | **0 %** | **0 %** | 64 % | 32 % | 3,4 % | 0,2 % |

Al cabo de 1 hora casi todos los jugadores llegan al tope de suerte (×50). Desde entonces:
- las probabilidades ya no cambian;
- las Comunes e Infrecuentes desaparecen;
- una de cada tres criaturas es Épica, así que lo Épico deja de ser especial.

En el juego completo esto se resolvería con la siguiente dimensión (criaturas nuevas y otro nivel de dificultad). Pero la v0.3 solo tiene la Isla Primordial.

**No lo he cambiado**, porque altera el ritmo que aprobaste (primera Mítica en 2–3 h). Antes de la v0.4 tienes que elegir una de estas opciones:

1. **Dejarlo así** hasta que haya más dimensiones. Es lo habitual en este género.
2. **Bajar el tope de suerte** (por ejemplo, ×50 → ×20). Las Comunes seguirían saliendo y la Épica seguiría siendo especial, pero la primera Mítica tardaría más.
3. **Curva más lenta.** Sería la misma suerte final, pero repartida en 3–4 horas en lugar de 1.

Recomiendo decidirlo **después de que pruebes la 0.3**: así sabrás si a ti también te parece repetitivo.

## 3. Avanzar con objetivos, habilidad y colección (añadido)

No hay moneda nueva. Todas las recompensas son Éter y títulos, y todas son garantizadas: no dependen de la suerte. Hay **8 logros nuevos** (de 30 a 38) y **3 títulos nuevos** (As, Coleccionista y Archivero):

| Logro | Objetivo | Tiempo estimado (mediana) | Recompensa |
|---|---|---|---|
| Notas de campo | 15 entradas del bestiario | ~10 min | 600 Éter |
| Cuaderno de bocetos | 25 entradas | ~30 min | 2.500 |
| Coleccionista | 35 entradas | ~1,5 h | 10.000 + título *Coleccionista* |
| Conservador | 45 entradas | ~4–5 h | 30.000 |
| Archivero | 55 entradas | ~13–16 h (objetivo a largo plazo) | 100.000 + título *Archivero* |
| Pulso firme | 50 lanzamientos PERFECTOS | 16 min (hábil) / 47 min (menos hábil) | 1.500 |
| As | 250 PERFECTOS | 1,3 h / 3,5 h | 12.000 + título *As* |
| Impecable | 1.000 PERFECTOS | objetivo a largo plazo | 60.000 |

- **Entrada del bestiario:** cada especie encontrada, más cada tamaño y cada mutación que hayas visto en esa especie. Hay 11 por especie y 121 en total.
- El bestiario ahora muestra **«Entradas X/121»**, así que siempre ves cuánto te falta.
- Los logros de PERFECTOS premian la **habilidad**: un jugador hábil los consigue unas 2,5 veces antes.

Hay un límite: las Comunes y las Infrecuentes dejan de salir al llegar al tope de suerte (sección 2). Por eso **sus tamaños y mutaciones solo se pueden conseguir durante la primera hora**. Esa es otra razón para revisar el tope antes de la v0.4.

## 4. Lo que ya existía y sigue igual

- 16 misiones de tutorial, una cada vez, con recompensa garantizada.
- 3 misiones diarias, que se adaptan a tu nivel, y un bonus de suerte al completarlas todas.
- Logros de distancia, rachas, combos, FRENZY, fuerza, ingresos y santuario.
- Garantías de Épica (60 lanzamientos) y Legendaria (400). Mítica y Anomalía no tienen garantía.
