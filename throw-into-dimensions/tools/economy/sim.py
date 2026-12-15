"""Economy and pacing simulator for GDD v1.4 (Training Zone, Capsule Lab, Creature Sanctuary).

Virtual players launch every 10 s, buy greedily and (optionally) train when their Pump is full.
It answers one question: with these parameters, when does a player reach each milestone?
All numbers are design estimates to be validated with real players.

Usage: python3 sim.py [players] [hours] [v02]
v0.3 systems are on by default: pity (Epic every 60, Legendary every 400 launches), double-luck
launches from the main quest chain (5 at the Bone Kettlebell, 5 at the first Epic, 10 at 800 m) and
from the daily bonus (10, once per day of play), training combo tiers and the Power Challenge.
Pass "v02" as the third argument to switch them off and compare.
Pass "collection" for the collection report: how much pity matters, bestiary entries over time and
the gaps between new entries ("dumbpity" turns off the undiscovered-species rule to compare).
"""

import math
import random
import statistics
import sys
from dataclasses import dataclass, field

# ------------------------------------------------------------------ dimensions (GDD 3.5)
DIM_START = [0, 1e3, 6e3, 36e3, 216e3, 1.296e6]
DIM_END = [1e3, 6e3, 36e3, 216e3, 1.296e6, 7.776e6]
DIM_MULT = [1, 15, 200, 3000, 5e4, 8e5]
KEY_COST = [0, 1e5, 6e7, 5e9, 1e11, 6e12]
ZONE_LUCK = [1, 1.5, 2.5, 4, 6]

# ------------------------------------------------------------------ creatures (GDD 6.2-6.5)
RARITY_ONE_IN = [None, None, 25, 150, 1500, 25000]  # Common..Mythic
RARITY_INCOME = [1, 3, 10, 40, 200, 1500]
SIZES = [(50000, 40), (2500, 12), (250, 5), (30, 2.5), (6, 1.5)]  # (oneIn, mult), rarest first
MUTATIONS = [(20000, 25), (2000, 10), (400, 5), (120, 3), (40, 2)]
LUCK_CAP = 50
SPECIES = [2, 2, 2, 2, 1, 1]  # Primordial Isle species per rarity, Common..Mythic (Config.Creatures)
SIZE_NAMES = ["Titanic", "Colossal", "Giant", "Huge", "Big"]
MUT_NAMES = ["Rift", "Prism", "Inverted", "Echo", "Aureate"]

# ------------------------------------------------------------------ Training Zone (GDD 8B)
STR_START = 10_000  # Strength; maximum distance at 100 % power = 2.5 x sqrt(Strength) metres (10K -> 250 m)


def max_distance(strength):
    return 2.5 * math.sqrt(strength)
# equipment: (name, dimension needed (0-based), Ether cost, Strength per rep)
EQUIPMENT = [  # calibrated with calibrate.py, then rounded
    ("Pull-up Bar", 0, 0, 8),
    ("Bone Kettlebell", 0, 1_500, 25),
    ("Anchor Hoist", 1, 60_000, 180),
    ("Dragon Egg Squat", 2, 25e6, 3_000),
    ("Obelisk Pull", 3, 2.5e9, 80_000),
    ("Titan Column Press", 4, 6e10, 850_000),
    ("Meteor Gravity Ring", 5, 3e12, 10_000_000),
]
# plate prices scale with the dimension the equipment belongs to
PLATE_BASE = [max(100, e[2] * 0.0125) for e in EQUIPMENT]  # first plate = 1.25 % of the piece, then x1.6
LAUNCH_REPS = 5  # every launch counts as 5 reps of your current equipment (passive training)
PLATES_MAX = 10  # weight plates per equipment piece, bought with Ether
PLATE_MULT = 1.2  # each plate: x1.2 Strength per rep (x6.2 with all 10)


def plate_cost(first_plate, p):  # cost of plate p+1 on an equipment piece
    return first_plate * 1.6 ** p
PUMP_MAX = 20
PUMP_REGEN_SECONDS = 30  # +1 Pump every 30 s, and +1 per launch
PUMP_BONUS = 2  # a rep with Pump gives x2
TIMING_BONUS = 1.2  # average bonus from hitting the rhythm ring (x1 miss .. x1.5 perfect)
REP_SECONDS = 1.0

# ------------------------------------------------------------------ v0.3 progression
V03 = True
SMART_PITY = True  # as in the game (Odds.rollCreature): a guaranteed creature is an undiscovered species of its rarity when one is left
PITY_EPIC, PITY_LEGENDARY = 60, 400
COMBO_AVG = 1.35  # average combo-tier multiplier (x1 / x1.5 / x2 / x3) for a player keeping the rhythm
CHALLENGE_BONUS = 1.12  # Power Challenge every 25 reps: ~20 taps x 0.6 good reps (no Pump bonus)
DAILY_BONUS_AFTER = 40 * 60  # the three dailies take ~40 min of normal play
# one launch cycle in v0.3: charge ~1.5 s + flight 2-6.5 s + full-screen reveal ~4-5 s (Common, not
# skipped) or up to 10 s (Mythic); measured from the client timings, not from play tests
LAUNCH_SECONDS = 13
SINGLE_WORLD = True  # v0.3: only Primordial Isle exists; pass "worlds" to model all six dimensions

# ------------------------------------------------------------------ Capsule Lab (GDD 8C)
TIER_COST = [0, 3e4, 1.8e7, 1.5e9, 3e10, 1.8e12]  # tier k needs dimension k unlocked
CAP_POWER = [12, 22, 30, 38, 45, 50]
CAP_STAB = [5, 8, 11, 14, 17, 20]
CAP_RANGE = [4, 8, 12, 15, 18, 21]


def power_cost(n):  # cost of level n -> n+1 (former Tuner curve)
    return 300 * 1.7 ** (n - 1)


def stab_cost(n):
    return 100 * 1.7 ** (n - 1)


def range_cost(n):
    return 1000 * 1.75 ** (n - 1)


def luck_from_power(n):
    return 1 + 0.12 * (n - 1)


def width_from_stab(n):
    return 0.06 + 0.08 * (n - 1) / 19


def overcharge_cap(n):
    return 1.5 + 0.175 * (n - 1)


# ------------------------------------------------------------------ Sanctuary (GDD 8A)
SLOTS_START, SLOTS_MAX = 6, 30


def slot_cost(s):  # cost of slot s+1
    return 400 * 2.4 ** (s - SLOTS_START)


@dataclass
class Player:
    skill: float  # base Perfect rate
    trains: bool
    rng: random.Random
    t: float = 0
    ether: float = 0
    strength: float = STR_START
    pump: float = PUMP_MAX
    unlocked: int = 0
    tier: int = 0
    equipment: int = 0
    plates: int = 0
    power: int = 1
    stab: int = 1
    rng_lvl: int = 1
    slots: int = SLOTS_START
    streak: int = 0
    display: list = field(default_factory=list)
    barrier: bool = False
    events: dict = field(default_factory=dict)
    trained_seconds: float = 0
    boost: int = 0
    pity_e: int = 0
    pity_l: int = 0
    granted: set = field(default_factory=set)
    launches: int = 0
    found: dict = field(default_factory=dict)  # (rarity, "natural" | "pity") -> count
    bestiary: set = field(default_factory=set)  # ("s", sp) / ("z", sp, size) / ("m", sp, mutation)
    last_new: int = 0  # launch number of the last new bestiary entry
    dry: list = field(default_factory=list)  # gaps (launches) between new bestiary entries
    timeline: list = field(default_factory=list)  # (t, bestiary size)

    def grant(self, key, launches):
        if V03 and key not in self.granted:
            self.granted.add(key)
            self.boost += launches

    def mark(self, k):
        self.events.setdefault(k, self.t)

    # ---------------------------------------------------------- one launch
    def launch(self):
        width = width_from_stab(self.stab)
        perfect = self.rng.random() < min(0.95, self.skill + 2.5 * (width - 0.06))
        power = self.rng.uniform(0.7, 0.95) if perfect else self.rng.uniform(0.45, 1.0)
        d = max_distance(self.strength) * (0.55 + 0.45 * power) * (1.08 if perfect else 1)
        self.streak = self.streak + 1 if perfect else 0
        k = 0 if SINGLE_WORLD else self.unlocked  # v0.3 ships Primordial Isle only: keys unlock gear, not worlds
        over = 1.0
        if d < DIM_START[k]:
            k = max(i for i in range(k + 1) if DIM_START[i] <= d)
        if d >= DIM_END[k]:
            zone = 4
            over = min(overcharge_cap(self.rng_lvl), 1 + math.log2(d / DIM_END[k]))
            if k == self.unlocked or SINGLE_WORLD:
                self.barrier = True
        else:
            zone = int((d - DIM_START[k]) / (DIM_END[k] - DIM_START[k]) * 5)
        luck = min(LUCK_CAP, ZONE_LUCK[zone] * luck_from_power(self.power) * over * (1 + 0.05 * min(self.streak, 5)))
        if self.boost > 0:
            luck *= 2
            self.boost -= 1
        # rarity
        r = None
        for i in range(5, 1, -1):
            if self.rng.random() < luck / RARITY_ONE_IN[i]:
                r = i
                break
        if r is None:
            r = 1 if self.rng.random() < 1 / 3 else 0
        source = "natural"
        if V03:
            if r < 4 and self.pity_l + 1 >= PITY_LEGENDARY:
                r, source = 4, "pity"
            elif r < 3 and self.pity_e + 1 >= PITY_EPIC:
                r, source = 3, "pity"
            self.pity_e = 0 if r >= 3 else self.pity_e + 1
            self.pity_l = 0 if r >= 4 else self.pity_l + 1
            if r >= 3:
                self.grant("t_epic", 5)
            if d >= 800:
                self.grant("t_dist800", 10)
            if self.t >= DAILY_BONUS_AFTER + 86400 * int(self.t // 86400 // 1):
                self.grant(f"daily{int(self.t // 86400)}", 10)
        if r >= 3:
            self.mark("first_epic")
        if r >= 4:
            self.mark("first_legendary")
        if r == 5:
            self.mark("first_mythic")
        size = 1
        bonus = 1.5 if perfect else 1
        for one_in, m in SIZES:
            if self.rng.random() < bonus / one_in:
                size = m
                break
        mut = 1
        for one_in, m in MUTATIONS:
            if self.rng.random() < 1 / one_in:
                mut = m
                break
        self.collect(r, source, size, mut)
        income = RARITY_INCOME[r] * size * mut * DIM_MULT[k]
        self.display.append(income)
        self.display.sort(reverse=True)
        del self.display[self.slots :]
        self.ether += 2 * DIM_MULT[k] * (1 + zone + 1)
        self.strength += LAUNCH_REPS * self.gain()
        self.pump = min(PUMP_MAX, self.pump + 1)
        self.wait(LAUNCH_SECONDS if V03 else 10)

    def collect(self, r, source, size, mut):
        """Bestiary bookkeeping: species (picked like Odds.rollSpecies), sizes and mutations."""
        self.launches += 1
        self.found[(r, source)] = self.found.get((r, source), 0) + 1
        sp = (r, self.rng.randrange(SPECIES[r]))
        if source == "pity" and SMART_PITY:
            missing = [i for i in range(SPECIES[r]) if ("s", (r, i)) not in self.bestiary]
            if missing:
                sp = (r, missing[0])
        new = [("s", sp)]
        if size != 1:
            new.append(("z", sp, SIZE_NAMES[[m for _, m in SIZES].index(size)]))
        if mut != 1:
            new.append(("m", sp, MUT_NAMES[[m for _, m in MUTATIONS].index(mut)]))
        fresh = [e for e in new if e not in self.bestiary]
        if fresh:
            self.bestiary.update(fresh)
            self.dry.append(self.launches - self.last_new)
            self.last_new = self.launches
            self.timeline.append((self.t, len(self.bestiary)))

    def wait(self, seconds):
        self.ether += sum(self.display) * seconds
        self.pump = min(PUMP_MAX, self.pump + seconds / PUMP_REGEN_SECONDS)
        self.t += seconds

    def gain(self):
        return EQUIPMENT[self.equipment][3] * PLATE_MULT ** self.plates

    def train(self):
        reps = int(self.pump)
        extra = COMBO_AVG * CHALLENGE_BONUS if V03 else 1
        self.strength += reps * self.gain() * PUMP_BONUS * TIMING_BONUS * extra
        self.pump -= reps
        self.trained_seconds += reps * REP_SECONDS
        self.wait(reps * REP_SECONDS)

    # ---------------------------------------------------------- greedy shopping
    def shop(self):
        while True:
            options = []
            nxt = self.unlocked + 1
            key_wanted = self.barrier and nxt < 6
            if key_wanted:
                options.append((KEY_COST[nxt], "key"))
            if self.tier < self.unlocked:
                options.append((TIER_COST[self.tier + 1], "tier"))
            e = self.equipment + 1
            if e < len(EQUIPMENT) and EQUIPMENT[e][1] <= self.unlocked:
                options.append((EQUIPMENT[e][2], "equip"))
            if self.plates < PLATES_MAX:
                options.append((plate_cost(PLATE_BASE[self.equipment], self.plates), "plate"))
            if self.power < CAP_POWER[self.tier]:
                options.append((power_cost(self.power), "power"))
            if self.stab < CAP_STAB[self.tier]:
                options.append((stab_cost(self.stab), "stab"))
            if self.rng_lvl < CAP_RANGE[self.tier]:
                options.append((range_cost(self.rng_lvl), "range"))
            if self.slots < SLOTS_MAX:
                options.append((slot_cost(self.slots), "slot"))
            if not options:
                return
            if key_wanted and self.ether >= KEY_COST[nxt]:
                choice = (KEY_COST[nxt], "key")
            else:
                choice = min(options)
                # saving for a key: only small purchases
                if key_wanted and choice[0] > 0.02 * KEY_COST[nxt]:
                    return
            cost, kind = choice
            if cost > self.ether:
                return
            self.ether -= cost
            if kind == "key":
                self.unlocked = nxt
                self.barrier = False
                self.mark(f"unlock_D{nxt + 1}")
            elif kind == "tier":
                self.tier += 1
            elif kind == "equip":
                if self.equipment == 0:
                    self.grant("t_kettlebell", 5)
                self.equipment += 1
                self.plates = 0
            elif kind == "plate":
                self.plates += 1
            elif kind == "power":
                self.power += 1
            elif kind == "stab":
                self.stab += 1
            elif kind == "range":
                self.rng_lvl += 1
            elif kind == "slot":
                self.slots += 1


def run(skill, trains, seed, hours):
    p = Player(skill=skill, trains=trains, rng=random.Random(seed))
    while p.t < hours * 3600 and "unlock_D6" not in p.events:
        p.launch()
        if trains and p.pump >= PUMP_MAX:
            p.train()
        p.shop()
    p.events["_train_share"] = p.trained_seconds / max(1, p.t)
    return p.events


MILESTONES = ["first_epic", "first_legendary", "unlock_D2", "unlock_D3", "first_mythic", "unlock_D4", "unlock_D5", "unlock_D6"]


def fmt(sec):
    if sec is None:
        return "  --  "
    return f"{sec / 60:5.0f} min" if sec < 3600 else f"{sec / 3600:5.1f} h"


def report(players=20, hours=60):
    out = {}
    for trains in (True, False):
        rows = {m: [] for m in MILESTONES}
        share = []
        for i in range(players):
            skill = 0.15 + 0.55 * i / max(1, players - 1)
            ev = run(skill, trains, 1000 + i, hours)
            share.append(ev["_train_share"])
            for m in MILESTONES:
                rows[m].append(ev.get(m))
        out[trains] = (rows, statistics.mean(share))
    print(f"{'milestone':18s} {'trains':>10s} {'no training':>12s}   reached (train/no)")
    for m in MILESTONES:
        cells = []
        reached = []
        for trains in (True, False):
            vals = [v for v in out[trains][0][m] if v is not None]
            cells.append(fmt(statistics.median(vals)) if len(vals) > players / 2 else "  --  ")
            reached.append(f"{len(vals)}/{players}")
        print(f"{m:18s} {cells[0]:>10s} {cells[1]:>12s}   {reached[0]} / {reached[1]}")
    print(f"time spent training (trainers): {out[True][1] * 100:.0f} %")
    for trains in (True, False):
        m = [v for v in out[trains][0]["first_mythic"] if v is not None and v <= 4 * 3600]
        print(f"first Mythic within 4 h ({'trains' if trains else 'no training'}): {len(m)}/{players}")
    return out


def collection_report(players=40, hours=10):
    """How much pity matters, and how often a player finds something new for the bestiary."""
    marks = [1, 3, 10]
    names = ["Common", "Uncommon", "Rare", "Epic", "Legendary", "Mythic"]
    for trains in (True, False):
        found = {}
        entries = {h: [] for h in marks}
        dry_med, dry_p90, dry_max = [], [], []
        for i in range(players):
            skill = 0.15 + 0.55 * i / max(1, players - 1)
            p = Player(skill=skill, trains=trains, rng=random.Random(1000 + i))
            while p.t < hours * 3600:
                p.launch()
                if trains and p.pump >= PUMP_MAX:
                    p.train()
                p.shop()
                for h in marks:
                    if p.t <= h * 3600:
                        pass
            for h in marks:
                entries[h].append(max([n for t, n in p.timeline if t <= h * 3600] or [0]))
            for k, v in p.found.items():
                found[k] = found.get(k, 0) + v
            gaps = sorted(p.dry[1:]) or [0]
            dry_med.append(statistics.median(gaps))
            dry_p90.append(gaps[int(0.9 * (len(gaps) - 1))])
            dry_max.append(gaps[-1])
        print(f"--- {'trains' if trains else 'no training'}, {players} players x {hours:g} h")
        for r in (3, 4):
            nat, pit = found.get((r, "natural"), 0), found.get((r, "pity"), 0)
            print(f"  {names[r]:9s} per player: {(nat + pit) / players:6.1f}   from pity: {100 * pit / max(1, nat + pit):4.1f} %")
        print("  bestiary entries (of 110 without The Watcher; 121 in the game): " + ", ".join(f"{h} h = {statistics.median(entries[h]):.0f}" for h in marks))
        print(f"  launches between new entries: median {statistics.median(dry_med):.0f}, 90th pct {statistics.median(dry_p90):.0f}, longest {statistics.median(dry_max):.0f} (median player)")


if __name__ == "__main__":
    n = int(sys.argv[1]) if len(sys.argv) > 1 else 20
    h = float(sys.argv[2]) if len(sys.argv) > 2 else 60
    if "v02" in sys.argv[3:]:
        V03 = False
    if "worlds" in sys.argv[3:]:
        SINGLE_WORLD = False
    if "dumbpity" in sys.argv[3:]:
        SMART_PITY = False
    if "collection" in sys.argv[3:]:
        collection_report(n, h)
    else:
        report(n, h)
