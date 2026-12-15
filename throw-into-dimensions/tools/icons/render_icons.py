"""Original voxel icon atlas for the UI (v0.3 UI kit).

Every icon is a small pixel drawing (below) extruded into voxels and drawn in an oblique 3D view with
three shades per face and a thick black outline, so it matches the chunky voxel look of the game and
the thick-outlined Roblox UI. No external art: the drawings are ours.

Output:
  assets/icons/TID_Icons.png   - the atlas (cells of 128 px, transparent background)
  assets/icons/preview.png     - the same icons on a dark background with their names (for review)
  src/shared/IconAtlas.luau    - the `icons = { key = { x, y } }` table is rewritten to match

Usage: python3 tools/icons/render_icons.py
"""

from __future__ import annotations

import pathlib
import re

from PIL import Image, ImageDraw, ImageFilter, ImageFont

ROOT = pathlib.Path(__file__).resolve().parents[2]
CELL = 128
SS = 4  # supersampling
COLS = 6

PAL = {
    "K": (30, 28, 40), "W": (245, 245, 250), "Y": (255, 205, 50), "O": (255, 140, 40), "R": (235, 60, 60),
    "G": (90, 210, 80), "g": (40, 130, 50), "B": (60, 140, 240), "b": (30, 70, 160), "C": (70, 230, 255),
    "P": (150, 90, 255), "p": (90, 50, 170), "M": (255, 90, 200), "N": (150, 95, 55), "n": (95, 60, 35),
    "S": (190, 195, 210), "s": (90, 95, 110), "L": (160, 255, 90), "T": (240, 205, 150), "F": (255, 190, 150),
}

ICONS: dict[str, list[str]] = {
    "ether": [
        "............",
        "...CCCCCC...",
        "..CWCCCCWC..",
        ".CCCCCCCCCC.",
        "PPPPPPPPPPPP",
        ".PPPPPPPPPP.",
        "..PPPPPPPP..",
        "...PPPPPP...",
        "....PPPP....",
        ".....PP.....",
    ],
    "strength": [
        "....FF......",
        "...FFFF.....",
        "...FFFF.....",
        "..FFFFF.....",
        "..FFF.......",
        ".FFFFF..FF..",
        ".FFFFFFFFFF.",
        ".FFFFFFFFFF.",
        "..FFFFFFFF..",
        "...FFFFFF...",
    ],
    "pump": [
        "......YYY...",
        ".....YYY....",
        "....YYY.....",
        "...YYY......",
        "..YYYYYYY...",
        ".....YYY....",
        "....YYY.....",
        "...YYY......",
        "..YY........",
        ".Y..........",
    ],
    "luck": [
        "..GGG.GGG...",
        ".GGGGGGGGG..",
        ".GGGGgGGGG..",
        "..GGgggGG...",
        ".GGGGgGGGG..",
        ".GGGGGGGGG..",
        "..GGG.GGGg..",
        ".........g..",
        "..........g.",
    ],
    "streak": [
        ".....R......",
        "....RR......",
        "....RRR..R..",
        "...RRORR.R..",
        "..RRROORRR..",
        "..RROOOORR..",
        ".RROOYYOORR.",
        ".RROYYYYORR.",
        ".RROYYYYORR.",
        "..RROYYORR..",
        "...RRRRRR...",
    ],
    "portal": [
        "....PPPP....",
        "..PPPPPPPP..",
        ".PPMMMMMMPP.",
        ".PMMCCCCMMP.",
        "PPMCCWWCCMPP",
        "PPMCWWWWCMPP",
        "PPMCWWWWCMPP",
        "PPMCCWWCCMPP",
        ".PMMCCCCMMP.",
        ".PPMMMMMMPP.",
        "..PPPPPPPP..",
        "....PPPP....",
    ],
    "lab": [
        "....SSSS....",
        ".....WW.....",
        ".....WW.....",
        ".....WW.....",
        "....WWWW....",
        "...WWWWWW...",
        "..WLLLLLLW..",
        ".WLLWLLLLLW.",
        ".WLLLLLLWLW.",
        ".WLLLLLLLLW.",
        "..WWWWWWWW..",
    ],
    "sanctuary": [
        ".........gg.",
        ".......GGGg.",
        ".....GGGGGg.",
        "...GGGGGgGG.",
        "..GGGGGgGGG.",
        "..GGGGgGGGG.",
        ".GGGGgGGGG..",
        ".GGGgGGGG...",
        ".GGgGGGG....",
        "..gGGG......",
        ".g..........",
        "g...........",
    ],
    "gym": [
        ".RR......RR.",
        "RRRR....RRRR",
        "RRRRSSSSRRRR",
        "RRRRSSSSRRRR",
        "RRRR....RRRR",
        ".RR......RR.",
    ],
    "bestiary": [
        "..NNNNNNNNN.",
        ".NnNNNNNNNN.",
        ".NnNNYYNNNN.",
        ".NnNYYYYNNN.",
        ".NnNNYYNNNN.",
        ".NnNNNNNNNN.",
        ".NnNNNNNNNN.",
        ".NnWWWWWWWW.",
        ".NnNNNNNNNN.",
        "..nnnnnnnnn.",
    ],
    "settings": [
        ".....SS.....",
        "..S..SS..S..",
        ".SSSSSSSSSS.",
        "..SSSSSSSS..",
        "..SSSssSSS..",
        "SSSSs..sSSSS",
        "SSSSs..sSSSS",
        "..SSSssSSS..",
        "..SSSSSSSS..",
        ".SSSSSSSSSS.",
        "..S..SS..S..",
        ".....SS.....",
    ],
    "quests": [
        ".nTTTTTTTTn.",
        ".nTTTTTTTTn.",
        "..TsssssTT..",
        "..TTTTTTTT..",
        "..TssssTTT..",
        "..TTTTTTTT..",
        "..TsssssTT..",
        "..TTTTTTTT..",
        ".nTTTTTTTTn.",
        ".nTTTTTTTTn.",
    ],
    "style": [
        "...TTTTTT...",
        "..TTRRTTTT..",
        ".TTTRRTTBBT.",
        ".TYYTTTTBBT.",
        ".TYYTTTTTTT.",
        ".TTTTT..TTT.",
        ".TGGTT..TT..",
        ".TGGTTTTTT..",
        "..TTTTTPPT..",
        "...TTTTTT...",
    ],
    "trophy": [
        "..YYYYYYYY..",
        "YYYYYYYYYYYY",
        "Y.YYYYYYYY.Y",
        "Y.YYYWYYYY.Y",
        ".YYYYYYYYYY.",
        "...YYYYYY...",
        ".....YY.....",
        ".....YY.....",
        "....YYYY....",
        "...NNNNNN...",
        "...NNNNNN...",
    ],
    "plot": [
        ".....RR.....",
        "....RRRR....",
        "...RRRRRR...",
        "..RRRRRRRR..",
        ".RRRRRRRRRR.",
        "..TTTTTTTT..",
        "..TBBTTTTT..",
        "..TBBTTnnT..",
        "..TTTTTnnT..",
        "..TTTTTnnT..",
        ".gggggggggg.",
    ],
    "pad": [
        ".....WW.....",
        "....WWWW....",
        "....WRRW....",
        "....WWWW....",
        "....WBBW....",
        "....WWWW....",
        "...RWWWWR...",
        "..RRWWWWRR..",
        "..RR.WW.RR..",
        ".....OO.....",
        "....OYYO....",
        ".....OO.....",
    ],
    "capsule": [
        "....WWWW....",
        "...WWWWWW...",
        "..WWWWWWWW..",
        "..WWWCWWWW..",
        ".CCCCCCCCCC.",
        ".OOOOOOOOOO.",
        ".WWWWWWWWWW.",
        ".WWWWWWWWWW.",
        "..WWWWWWWW..",
        "...WWWWWW...",
        "....WWWW....",
    ],
    "key": [
        "..YYYY......",
        ".YY..YY.....",
        ".YY..YY.....",
        "..YYYY......",
        "....YY......",
        "....YY......",
        "....YYYY....",
        "....YY......",
        "....YYY.....",
        "....YY......",
    ],
    "star": [
        ".....YY.....",
        ".....YY.....",
        "....YYYY....",
        "YYYYYYYYYYYY",
        ".YYYYYYYYYY.",
        "..YYYYYYYY..",
        "...YYYYYY...",
        "...YYYYYY...",
        "..YYY..YYY..",
        "..YY....YY..",
        ".YY......YY.",
    ],
    "distance": [
        "YsYYsYYsYYsY",
        "YsYYsYYsYYsY",
        "YsYYYYYsYYYY",
        "YYYYYYYYYYYY",
        "YYYYYYYYYYYY",
    ],
    "speed": [
        "...WWWWWW...",
        ".........WW.",
        ".WWWWWWWWW..",
        "............",
        "..CCCCCCCCC.",
        "...........C",
        "..CCCCCCC...",
        "............",
        ".WWWWW......",
        "......WW....",
    ],
    "launch": [
        ".....WW.....",
        "....WWWW....",
        "....WRRW....",
        "....WWWW....",
        "...RWWWWR...",
        "..RRWWWWRR..",
        "..RR.WW.RR..",
        ".....OO.....",
        "....OYYO....",
        "...OYYYYO...",
        "....OYYO....",
    ],
    "check": [
        "..........GG",
        ".........GGG",
        "........GGG.",
        ".......GGG..",
        "GG....GGG...",
        "GGG..GGG....",
        ".GGGGGG.....",
        "..GGGG......",
        "...GG.......",
    ],
    "lock": [
        "....SSSS....",
        "...SS..SS...",
        "...S....S...",
        "...S....S...",
        "..YYYYYYYY..",
        "..YYYYYYYY..",
        "..YYYnnYYY..",
        "..YYYnnYYY..",
        "..YYYYYYYY..",
        "..YYYYYYYY..",
    ],
    "gift": [
        "...YY..YY...",
        "....YYYY....",
        ".RRRRYYRRRR.",
        ".RRRRYYRRRR.",
        ".YYYYYYYYYY.",
        "..RRRYYRRR..",
        "..RRRYYRRR..",
        "..RRRYYRRR..",
        "..RRRYYRRR..",
        "..RRRYYRRR..",
    ],
    "crown": [
        "Y....YY....Y",
        "YY..YYYY..YY",
        "YYY.YYYY.YYY",
        "YYYYYYYYYYYY",
        "YYRYYBBYYRYY",
        "YYYYYYYYYYYY",
        "YYYYYYYYYYYY",
    ],
    "skip": [
        ".W....W.....",
        ".WW...WW....",
        ".WWW..WWW...",
        ".WWWW.WWWW..",
        ".WWWWWWWWWW.",
        ".WWWW.WWWW..",
        ".WWW..WWW...",
        ".WW...WW....",
        ".W....W.....",
    ],
    "music": [
        ".....PPPPPP.",
        ".....PPPPPP.",
        ".....P....P.",
        ".....P....P.",
        ".....P....P.",
        ".....P....P.",
        "..PPPP..PPP.",
        ".PPPPP.PPPP.",
        ".PPPP..PPP..",
        "..PP........",
    ],
    "sfx": [
        ".....s...C..",
        "....ss....C.",
        "..ssss..C..C",
        "ssssss...C.C",
        "ssssss...C.C",
        "ssssss...C.C",
        "..ssss..C..C",
        "....ss....C.",
        ".....s...C..",
    ],
    "ambience": [
        "....GGGG....",
        "..GGGGGGGG..",
        ".GGGGGGGGGG.",
        ".GGGgGGGGGG.",
        "GGGGGGGgGGGG",
        ".GGGGGGGGGG.",
        "..GGGGGGGG..",
        ".....NN.....",
        ".....NN.....",
        "....NNNN....",
    ],
    "daily": [
        "..s......s..",
        ".RRRRRRRRRR.",
        ".RRRRRRRRRR.",
        ".WWWWWWWWWW.",
        ".WsWsWsWsWW.",
        ".WWWWWWWWWW.",
        ".WsWsWRRWsW.",
        ".WWWWWRRWWW.",
        ".WsWsWsWsWW.",
        ".WWWWWWWWWW.",
    ],
    "trail": [
        ".........Y..",
        "........YYY.",
        ".........Y..",
        "....W.......",
        "...WWW......",
        ".WWWWWWW....",
        "...WWW......",
        "....W.....C.",
        ".........CCC",
        "..Y.......C.",
        ".YYY........",
        "..Y.........",
    ],
    "title": [
        "...YYYYYYYYY",
        "..YYYYYYYYYY",
        ".YYnYYYYYYYY",
        "..YYYYYYYYYY",
        "...YYYYYYYYY",
    ],
    "color": [
        ".....M......",
        "....MMM.....",
        "....MMM.....",
        "...MMMMM....",
        "..MMMMMMM...",
        "..MMWMMMM...",
        "..MMWMMMM...",
        "..MMMMMMM...",
        "...MMMMM....",
        "....MMM.....",
    ],
    "target": [
        "....RRRR....",
        "..RRRRRRRR..",
        ".RRWWWWWWRR.",
        ".RWWRRRRWWR.",
        "RRWRRWWRRWRR",
        "RRWRWRRWRWRR",
        "RRWRWRRWRWRR",
        "RRWRRWWRRWRR",
        ".RWWRRRRWWR.",
        ".RRWWWWWWRR.",
        "..RRRRRRRR..",
        "....RRRR....",
    ],
    "upgrade": [
        ".....GG.....",
        "....GGGG....",
        "...GGGGGG...",
        "..GGGGGGGG..",
        ".GGGGGGGGGG.",
        "....GGGG....",
        "....GGGG....",
        "....GGGG....",
        "....GGGG....",
        "....gggg....",
    ],
    "chest": [
        "..NNNNNNNN..",
        ".NnnnnnnnnN.",
        "NNNNNNNNNNNN",
        "NNNNNYYNNNNN",
        "YYYYYKYYYYYY",
        "NNNNNYYNNNNN",
        "NNNNNNNNNNNN",
        "NnnnnnnnnnnN",
        "NNNNNNNNNNNN",
    ],
}

DEPTH = 2  # voxels of extrusion
DX, DY = 0.42, -0.36  # oblique offset of one depth unit (to the upper right)


def shade(c, k):
    return tuple(max(0, min(255, int(v * k))) for v in c)


def render_icon(rows: list[str]) -> Image.Image:
    w = max(len(r) for r in rows)
    h = len(rows)
    size = CELL * SS
    span = max(w + DEPTH * DX, h - DEPTH * DY)
    unit = size * 0.74 / span
    ox = (size - (w + DEPTH * DX) * unit) / 2
    oy = (size - (h - DEPTH * DY) * unit) / 2 - DEPTH * DY * unit
    img = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)

    def P(x, y, z):  # grid coords -> pixels (z = depth into the screen)
        return (ox + (x + z * DX) * unit, oy + (y + z * DY) * unit)

    for z in range(DEPTH - 1, -1, -1):
        for y in range(h - 1, -1, -1):
            for x in range(w):
                ch = rows[y][x] if x < len(rows[y]) else "."
                if ch == "." or ch == " ":
                    continue
                c = PAL[ch]
                # right side, top, then front face
                d.polygon([P(x + 1, y, z), P(x + 1, y, z + 1), P(x + 1, y + 1, z + 1), P(x + 1, y + 1, z)], fill=shade(c, 0.62))
                d.polygon([P(x, y, z), P(x, y, z + 1), P(x + 1, y, z + 1), P(x + 1, y, z)], fill=shade(c, 1.18))
                d.polygon([P(x, y, z), P(x + 1, y, z), P(x + 1, y + 1, z), P(x, y + 1, z)], fill=c)
                # a soft highlight in the top-left corner of the front face
                d.polygon([P(x, y, z), P(x + 0.35, y, z), P(x, y + 0.35, z)], fill=shade(c, 1.12))
    # thick black outline + drop shadow (the UI kit's "black contour" rule)
    alpha = img.split()[3]
    outline = alpha.filter(ImageFilter.MaxFilter(int(SS * 5) | 1))
    shadow = outline.filter(ImageFilter.GaussianBlur(SS * 2))
    out = Image.new("RGBA", img.size, (0, 0, 0, 0))
    sh = Image.new("RGBA", img.size, (0, 0, 0, 0))
    sh.putalpha(shadow.point(lambda a: int(a * 0.45)))
    out.alpha_composite(sh, (int(SS * 2), int(SS * 3)))
    ol = Image.new("RGBA", img.size, (18, 14, 30, 255))
    ol.putalpha(outline)
    out.alpha_composite(ol)
    out.alpha_composite(img)
    return out.resize((CELL, CELL), Image.LANCZOS)


def main():
    keys = list(ICONS)
    rows_n = (len(keys) + COLS - 1) // COLS
    atlas = Image.new("RGBA", (COLS * CELL, rows_n * CELL), (0, 0, 0, 0))
    pos = {}
    for i, k in enumerate(keys):
        x, y = (i % COLS) * CELL, (i // COLS) * CELL
        atlas.alpha_composite(render_icon(ICONS[k]), (x, y))
        pos[k] = (x, y)
    out = ROOT / "assets" / "icons"
    out.mkdir(parents=True, exist_ok=True)
    atlas.save(out / "TID_Icons.png")

    # review sheet
    pw = COLS * 170
    prev = Image.new("RGBA", (pw, rows_n * 170), (40, 34, 72, 255))
    dr = ImageDraw.Draw(prev)
    try:
        font = ImageFont.truetype("DejaVuSans-Bold.ttf", 15)
    except OSError:
        font = ImageFont.load_default()
    for k, (x, y) in pos.items():
        cx, cy = x // CELL * 170, y // CELL * 170
        prev.alpha_composite(atlas.crop((x, y, x + CELL, y + CELL)), (cx + 21, cy + 6))
        dr.text((cx + 85, cy + 150), k, fill=(255, 255, 255), anchor="mm", font=font)
    prev.save(out / "preview.png")

    # IconAtlas.luau: rewrite the icons table
    p = ROOT / "src" / "shared" / "IconAtlas.luau"
    s = p.read_text()
    body = ", ".join(f"{k} = {{ {x}, {y} }}" for k, (x, y) in pos.items())
    s = re.sub(r"icons = \{.*?\} :: \{ \[string\]: any \},", f"icons = {{ {body} }} :: {{ [string]: any }},", s, flags=re.S)
    p.write_text(s)
    print(f"{len(keys)} icons -> {out / 'TID_Icons.png'} ({atlas.size[0]}x{atlas.size[1]})")


if __name__ == "__main__":
    main()
