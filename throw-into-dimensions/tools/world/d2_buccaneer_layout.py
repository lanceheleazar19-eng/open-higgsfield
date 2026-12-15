"""D2 Buccaneer Seas: map structure (GDD 3.5 and 5.2). Data only, NOT wired into worldgen yet.

The course reuses the Primordial Isle layout rules (1000 m line, 5 zones of 200 m, Barrier at the
end) so worldgen can build it with a new height function and palette when D2 is integrated.
Distances are metres along the flight line; the real D2 range is 1,000-6,000 m (x15 income) and is
scaled onto the same 1000-stud course.
"""

DIMENSION = {
    "id": "BuccaneerSeas",
    "range_m": (1000, 6000),
    "income_mult": 15,
    "key_cost": 100_000,
    "lighting": {"time": 12.5, "atmosphere_density": 0.25, "sun": "strong", "storm_in_core": True},
    "music": "accordion, fiddle and sea shanty (original)",
    "particles": "foam and bubbles",
    "portal": "giant spinning coral ship's wheel",
    "palette": {"water": "#1FB5C9", "sand": "#F4E9C8", "gold": "#FFC93C", "wood": "#8A5A35", "coral": "#FF7A6B"},
}

# zone: (name, from_m, to_m, ground style, props to scatter, set pieces)
ZONES = [
    ("CoralReef", 0, 200, "shallow turquoise water over white sand, coral islets",
     ["CoralFan", "CoralBrain", "Starfish", "Palm11"], ["BeachedRowboat"]),
    ("TreasureCove", 200, 400, "sand coves and cliffs with caves",
     ["Chest", "GoldPile", "Barrel", "Palm14"], ["SkullRock", "CaveArch"]),
    ("ShipwreckGraveyard", 400, 600, "rocky shoals with broken hulls",
     ["BrokenMast", "Barrel", "Anchor", "Seaweed"], ["Galleon (wreck, split in two)", "Lighthouse ruin"]),
    ("FogSea", 600, 800, "dark water, fog banks, sea stacks",
     ["SeaStack", "Buoy", "GhostLantern"], ["Ghost ship silhouette"]),
    ("EyeOfTheMaelstrom", 800, 1000, "a giant whirlpool around a stone ring; storm and lightning",
     ["StormRock", "Wreckage"], ["Whirlpool ring", "Barrier: wall of waterspouts"]),
]

# creatures by rarity (GDD 6.7, C11-C20); models in tools/voxel/creatures_d2.py
CREATURES = {
    "Common": ["Barnacrab", "Puffcannon"],
    "Uncommon": ["Gullbeard", "Sharkhook"],
    "Rare": ["Lanternjelly", "Anchor Turtle"],
    "Epic": ["Sirenfish", "Bonewhale"],
    "Legendary": ["Inkmaw"],
    "Mythic": ["Maelstrom Serpent"],
}

assert sum(len(v) for v in CREATURES.values()) == 10
assert ZONES[-1][2] == 1000
