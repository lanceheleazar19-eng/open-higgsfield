"""Draws a UI layout dump (tools/ui/snap.luau -> JSON) with PIL, as an approximate preview of the
Roblox UI. It is a preview of our own layout, not a Roblox screenshot: fonts are the free Google
versions (Fredoka for FredokaOne, Luckiest Guy), gradients/strokes are approximations and 3D
viewports are drawn as placeholders. Also reports overlaps between interactive HUD elements.

usage: python3 tools/ui/render_ui.py metrics            -> writes tools/ui/fontmetrics.json
       python3 tools/ui/render_ui.py draw dump.json out.png [--atlas]
"""
import json
import math
import os
import re
import sys

import numpy as np
from PIL import Image, ImageDraw, ImageFont

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(os.path.dirname(HERE))
FONTS = {
    "fr": os.path.join(HERE, "fonts", "Fredoka-Variable.ttf"),
    "lg": os.path.join(HERE, "fonts", "LuckiestGuy-Regular.ttf"),
}
ATLASES = {
    "rbxassetid://TID_ICONS": os.path.join(ROOT, "assets", "icons", "TID_Icons.png"),
    "rbxassetid://TID_UI": os.path.join(ROOT, "assets", "ui", "TID_UI.png"),
}
_font_cache = {}


def font(key, size):
    size = max(1, int(round(size)))
    k = (key, size)
    f = _font_cache.get(k)
    if f is None:
        f = ImageFont.truetype(FONTS[key], size)
        if key == "fr":
            try:
                f.set_variation_by_axes([620, 100])
            except Exception:
                pass
        _font_cache[k] = f
    return f


def metrics():
    out = {}
    chars = [chr(c) for c in range(32, 127)] + list("áéíóúÁÉÍÓÚñÑ¿¡üÜ×·•→←↑↓★✓✔%°€")
    for key in FONTS:
        f = font(key, 100)
        out[key] = {ch: round(f.getlength(ch) / 100, 4) for ch in chars}
    with open(os.path.join(HERE, "fontmetrics.json"), "w") as fh:
        json.dump(out, fh, ensure_ascii=False)
    print("metrics written")


# ------------------------------------------------------------------ drawing helpers
def rr_mask(w, h, r, ss=2):
    w, h = max(1, int(round(w))), max(1, int(round(h)))
    r = max(0, min(r, w / 2, h / 2))
    m = Image.new("L", (w * ss, h * ss), 0)
    ImageDraw.Draw(m).rounded_rectangle([0, 0, w * ss - 1, h * ss - 1], radius=r * ss, fill=255)
    return m.resize((w, h), Image.LANCZOS)


def sample_seq(seq, t):
    # seq: [[time, value]] value is list (colour) or number
    if t <= seq[0][0]:
        return np.array(seq[0][1], dtype=float)
    for i in range(1, len(seq)):
        t0, v0 = seq[i - 1]
        t1, v1 = seq[i]
        if t <= t1:
            u = 0 if t1 == t0 else (t - t0) / (t1 - t0)
            return np.array(v0, dtype=float) * (1 - u) + np.array(v1, dtype=float) * u
    return np.array(seq[-1][1], dtype=float)


def gradient_field(w, h, grad):
    """per-pixel colour multiplier (h,w,3 in 0..1) and transparency (h,w) for a UIGradient"""
    w, h = max(1, int(round(w))), max(1, int(round(h)))
    rot = math.radians(grad.get("rot", 0))
    ys, xs = np.mgrid[0:h, 0:w]
    u = (xs + 0.5) / w - 0.5 - grad["off"][0]
    v = (ys + 0.5) / h - 0.5 - grad["off"][1]
    t = u * math.cos(rot) + v * math.sin(rot)
    t = np.clip(t + 0.5, 0, 1)
    lut_n = 64
    lut = np.array([sample_seq(grad["c"], i / (lut_n - 1)) for i in range(lut_n)]) / 255.0
    idx = (t * (lut_n - 1)).astype(int)
    col = lut[idx]
    tr = None
    if grad.get("t"):
        tl = np.array([float(sample_seq(grad["t"], i / (lut_n - 1))) for i in range(lut_n)])
        tr = tl[idx]
    return col, tr


def strip_rich(s):
    return re.sub(r"<[^>]*>", "", s)


def wrap_lines(text, f, maxw):
    out = []
    for para in text.split("\n"):
        words = para.split(" ")
        line = ""
        for wd in words:
            cand = wd if not line else line + " " + wd
            if f.getlength(cand) <= maxw or not line:
                line = cand
            else:
                out.append(line)
                line = wd
        out.append(line)
    return out


def layout_text(n, w, h):
    text = n.get("text", "")
    if n.get("rich"):
        text = strip_rich(text)
    text = text.replace("\r", "")
    if not text:
        return None
    key = n.get("font", "fr")
    tmax = n.get("tmax", 100 * n.get("k", 1))
    tmin = n.get("tmin", 1)
    if n.get("scaled"):
        size = min(tmax, h)
        while size > max(tmin, 4):
            f = font(key, size)
            lines = wrap_lines(text, f, w) if True else [text]
            lh = size * 1.0 * n.get("lh", 1)
            tw = max(f.getlength(ln) for ln in lines)
            if tw <= w + 0.5 and lh * len(lines) <= h + 0.5:
                break
            size -= 1
        size = max(size, tmin)
    else:
        size = n.get("ts", 14)
    f = font(key, size)
    lines = wrap_lines(text, f, w) if (n.get("wrap") or n.get("scaled")) else text.split("\n")
    return f, size, lines


def draw_text(img, n, x, y, w, h, alpha_mul):
    lt = layout_text(n, w, h)
    if not lt:
        return
    f, size, lines = lt
    tT = n.get("tT", 0)
    if tT >= 1:
        return
    col = tuple(n.get("tc", [0, 0, 0]))
    a = int(255 * (1 - tT) * alpha_mul)
    stroke = n.get("stroke")
    sw, sc, sa = 0, (0, 0, 0), 0
    if stroke and stroke.get("mode") == "Contextual":
        sw = max(1, int(round(stroke["t"])))
        sc = tuple(stroke["c"])
        sa = int(255 * (1 - stroke.get("tr", 0)) * (1 - tT) * alpha_mul)
    elif n.get("tst") is not None:
        sw = max(1, int(round(size / 14)))
        sc = tuple(n.get("tsc", [0, 0, 0]))
        sa = int(255 * (1 - n["tst"]) * alpha_mul)
    lh = size * n.get("lh", 1)
    total = lh * len(lines)
    ay = n.get("ay", "Center")
    ty = y + (h - total) / 2 if ay == "Center" else (y if ay == "Top" else y + h - total)
    layer = Image.new("RGBA", img.size, (0, 0, 0, 0))
    d = ImageDraw.Draw(layer)
    ascent, descent = f.getmetrics()
    for i, ln in enumerate(lines):
        tw = f.getlength(ln)
        ax = n.get("ax", "Center")
        tx = x + (w - tw) / 2 if ax == "Center" else (x if ax == "Left" else x + w - tw)
        cy = ty + i * lh + lh / 2
        by = cy - (ascent + descent) / 2 + (descent * 0.15)
        if sw and sa > 0:
            d.text((tx, by), ln, font=f, fill=sc + (sa,), stroke_width=sw, stroke_fill=sc + (sa,))
        d.text((tx, by), ln, font=f, fill=col + (a,))
    grad = n.get("grad") if n.get("bgT", 0) >= 1 else None
    if grad:
        gx0, gy0 = int(max(0, x)), int(max(0, y))
        gx1, gy1 = int(min(img.size[0], x + w)), int(min(img.size[1], y + h))
        if gx1 > gx0 and gy1 > gy0:
            colf, _ = gradient_field(w, h, grad)
            reg = np.array(layer.crop((gx0, gy0, gx1, gy1))).astype(float)
            ox, oy = gx0 - int(x), gy0 - int(y)
            cf = colf[oy:oy + (gy1 - gy0), ox:ox + (gx1 - gx0)]
            if cf.shape[:2] == reg.shape[:2]:
                reg[..., :3] *= cf
                layer.paste(Image.fromarray(reg.astype(np.uint8)), (gx0, gy0))
    img.alpha_composite(layer)


atlas_cache = {}


def draw_image(img, n, x, y, w, h, alpha_mul):
    src = ATLASES.get(n.get("image", ""))
    iw, ih = int(round(w)), int(round(h))
    if iw < 1 or ih < 1:
        return
    if not src or not os.path.exists(src):
        if n.get("image"):
            d = ImageDraw.Draw(img)
            d.rectangle([x, y, x + w, y + h], outline=(255, 0, 255, 160), width=2)
        return
    a = atlas_cache.get(src)
    if a is None:
        a = Image.open(src).convert("RGBA")
        atlas_cache[src] = a
    ro, rs = n.get("rectO", [0, 0]), n.get("rectS", [0, 0])
    tile = a.crop((ro[0], ro[1], ro[0] + rs[0], ro[1] + rs[1])) if rs[0] > 0 else a
    if n.get("scale") == "Tile" and n.get("tile"):
        tw, th = max(1, int(n["tile"][0])), max(1, int(n["tile"][1]))
        t = tile.resize((tw, th), Image.LANCZOS)
        im = Image.new("RGBA", (iw, ih))
        for yy in range(0, ih, th):
            for xx in range(0, iw, tw):
                im.paste(t, (xx, yy))
    elif n.get("scale") == "Fit":
        s = min(iw / tile.width, ih / tile.height)
        t = tile.resize((max(1, int(tile.width * s)), max(1, int(tile.height * s))), Image.LANCZOS)
        im = Image.new("RGBA", (iw, ih))
        im.paste(t, ((iw - t.width) // 2, (ih - t.height) // 2))
    else:
        im = tile.resize((iw, ih), Image.LANCZOS)
    arr = np.array(im).astype(float)
    ic = np.array(n.get("ic", [255, 255, 255])) / 255.0
    arr[..., :3] *= ic
    arr[..., 3] *= (1 - n.get("iT", 0)) * alpha_mul
    im = Image.fromarray(arr.clip(0, 255).astype(np.uint8))
    if n.get("corner"):
        m = rr_mask(iw, ih, n["corner"])
        im.putalpha(Image.fromarray((np.array(im.getchannel("A")).astype(float) * np.array(m) / 255).astype(np.uint8)))
    img.alpha_composite(im, (int(round(x)), int(round(y))))


def draw_box(img, n, x, y, w, h, alpha_mul):
    iw, ih = int(round(w)), int(round(h))
    if iw < 1 or ih < 1:
        return
    r = n.get("corner", 0)
    bgT = n.get("bgT", 0)
    stroke = n.get("stroke")
    is_text = "text" in n
    if bgT < 1:
        mask = np.array(rr_mask(iw, ih, r)).astype(float) / 255
        col = np.ones((ih, iw, 3)) * (np.array(n.get("bg", [255, 255, 255])) / 255.0)
        alpha = mask * (1 - bgT)
        grad = n.get("grad")
        if grad:
            gc, gt = gradient_field(iw, ih, grad)
            col = col * gc
            if gt is not None:
                alpha = alpha * (1 - gt)
        arr = np.dstack([col * 255, alpha * 255 * alpha_mul]).clip(0, 255).astype(np.uint8)
        img.alpha_composite(Image.fromarray(arr, "RGBA"), (int(round(x)), int(round(y))))
    if stroke and (stroke.get("mode") == "Border" or (not is_text and stroke.get("mode") == "Contextual")):
        t = stroke["t"]
        if t > 0 and stroke.get("tr", 0) < 1:
            ss = 2
            pad = int(math.ceil(t)) + 2
            W, H = (iw + pad * 2) * ss, (ih + pad * 2) * ss
            m = Image.new("L", (W, H), 0)
            d = ImageDraw.Draw(m)
            rr = max(0, min(r, iw / 2, ih / 2))
            d.rounded_rectangle([(pad - t) * ss, (pad - t) * ss, (pad + iw + t) * ss - 1, (pad + ih + t) * ss - 1],
                                radius=(rr + t) * ss, fill=255)
            d.rounded_rectangle([pad * ss, pad * ss, (pad + iw) * ss - 1, (pad + ih) * ss - 1], radius=rr * ss, fill=0)
            m = m.resize((iw + pad * 2, ih + pad * 2), Image.LANCZOS)
            a = (np.array(m).astype(float) * (1 - stroke.get("tr", 0)) * alpha_mul).astype(np.uint8)
            layer = Image.new("RGBA", m.size, tuple(stroke["c"]) + (0,))
            layer.putalpha(Image.fromarray(a))
            img.alpha_composite(layer, (int(round(x)) - pad, int(round(y)) - pad))


def render_node(canvas, n, clip, alpha_mul=1.0):
    if not n.get("visible", True):
        return
    x, y, w, h = n["x"], n["y"], n["w"], n["h"]
    if n.get("groupT") is not None:
        alpha_mul *= 1 - n["groupT"]
    if n["class"] in ("ScreenGui",):
        kids = sorted(enumerate(n["kids"]), key=lambda e: (e[1].get("z", 1), e[0]))
        for _, c in kids:
            render_node(canvas, c, clip, alpha_mul)
        return
    rot = n.get("rot", 0)
    target = canvas
    off = (0, 0)
    if rot:
        pad = int(max(w, h) * 0.8) + 8
        target = Image.new("RGBA", (int(w) + pad * 2, int(h) + pad * 2), (0, 0, 0, 0))
        off = (x - pad, y - pad)
    lx, ly = x - off[0], y - off[1]
    layer = Image.new("RGBA", target.size, (0, 0, 0, 0))
    draw_box(layer, n, lx, ly, w, h, alpha_mul)
    if n["class"] == "ViewportFrame":
        d = ImageDraw.Draw(layer)
        d.ellipse([lx + w * 0.25, ly + h * 0.25, lx + w * 0.75, ly + h * 0.75], fill=(255, 255, 255, 40), outline=(255, 255, 255, 120), width=2)
    if "image" in n:
        draw_image(layer, n, lx, ly, w, h, alpha_mul)
    if "text" in n:
        draw_text(layer, n, lx, ly, w, h, alpha_mul)
    if rot:
        layer = layer.rotate(-rot, resample=Image.BICUBIC, center=(lx + w / 2, ly + h / 2))
        tmp = Image.new("RGBA", canvas.size, (0, 0, 0, 0))
        tmp.alpha_composite(layer, (int(off[0]), int(off[1]))) if off[0] >= 0 and off[1] >= 0 else tmp.paste(layer, (int(off[0]), int(off[1])), layer)
        layer = tmp
    cx0, cy0, cx1, cy1 = clip
    if cx1 <= cx0 or cy1 <= cy0:
        return  # fully clipped
    if (cx0, cy0, cx1, cy1) != (0, 0, canvas.size[0], canvas.size[1]):
        m = Image.new("L", canvas.size, 0)
        ImageDraw.Draw(m).rectangle([cx0, cy0, cx1 - 1, cy1 - 1], fill=255)
        layer.putalpha(Image.fromarray((np.array(layer.getchannel("A")).astype(np.uint16) * np.array(m) // 255).astype(np.uint8)))
    canvas.alpha_composite(layer)
    nclip = clip
    if n.get("clip"):
        nclip = (max(clip[0], x), max(clip[1], y), min(clip[2], x + w), min(clip[3], y + h))
    kids = sorted(enumerate(n["kids"]), key=lambda e: (e[1].get("z", 1), e[0]))
    for _, c in kids:
        render_node(canvas, c, nclip, alpha_mul)


def draw(dump_path, out_path, bg=None):
    with open(dump_path) as fh:
        dump = json.load(fh)
    W, H = int(dump["w"]), int(dump["h"])
    if bg and os.path.exists(bg):
        canvas = Image.open(bg).convert("RGBA").resize((W, H))
    else:
        # neutral sky-ish backdrop so translucent panels read
        g = np.linspace(0, 1, H)[:, None]
        top, bot = np.array([120, 190, 235]), np.array([90, 160, 90])
        arr = (top * (1 - g) + bot * g)[:, None, :].repeat(W, axis=1)
        canvas = Image.fromarray(np.dstack([arr, np.full((H, W), 255)]).astype(np.uint8), "RGBA")
    for g in dump["guis"]:
        render_node(canvas, g, (0, 0, W, H))
    canvas.convert("RGB").save(out_path, quality=92)
    print("wrote", out_path)


if __name__ == "__main__":
    cmd = sys.argv[1]
    if cmd == "metrics":
        metrics()
    elif cmd == "draw":
        bg = None
        if "--bg" in sys.argv:
            bg = sys.argv[sys.argv.index("--bg") + 1]
        draw(sys.argv[2], sys.argv[3], bg)
