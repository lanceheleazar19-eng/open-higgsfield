"""Calibrate the Training Zone against the GDD pacing targets (section 4).
Plates use the prices in sim.py (first plate = 1.25 % of the piece, then x1.6). Tuned: Strength per rep of each piece,
dimension by dimension, for the median player who trains. Prints the values to paste into sim.py."""
import math
import statistics
import sim

TARGET_H = {2: 0.5, 3: 2.7, 4: 8.0, 5: 15.0, 6: 34.0}
EQUIP_FOR_DIM = {2: 1, 3: 2, 4: 3, 5: 4, 6: 5}


def median_unlock(dim, players=8, trains=True):
    vals = []
    for i in range(players):
        ev = sim.run(0.15 + 0.55 * i / (players - 1), trains, 1000 + i, TARGET_H[dim] * 3)
        vals.append(ev.get(f"unlock_D{dim}", 1e9))
    return statistics.median(vals) / 3600


def set_gain(i, v):
    n, d, c, _ = sim.EQUIPMENT[i]
    sim.EQUIPMENT[i] = (n, d, c, v)
    if i == 1:
        n, d, c, _ = sim.EQUIPMENT[0]
        sim.EQUIPMENT[0] = (n, d, c, v / 3)


for dim in range(2, 7):
    e = EQUIP_FOR_DIM[dim]
    lo, hi = math.log(1e-3), math.log(1e9)
    for _ in range(30):
        mid = (lo + hi) / 2
        set_gain(e, math.exp(mid))
        if median_unlock(dim) > TARGET_H[dim]:
            lo = mid
        else:
            hi = mid
    set_gain(e, math.exp(hi))
    prev = sim.EQUIPMENT[e - 1][3]
    print(f"D{dim}: {sim.EQUIPMENT[e][0]:20s} gain {sim.EQUIPMENT[e][3]:9.4g} (x{sim.EQUIPMENT[e][3] / prev:5.1f} vs previous)"
          f" -> {median_unlock(dim):.2f} h, no training {median_unlock(dim, trains=False):.2f} h")
set_gain(6, sim.EQUIPMENT[5][3] * 12)
print("EQUIPMENT =", [(e[0], e[1], e[2], float(f"{e[3]:.3g}")) for e in sim.EQUIPMENT])
