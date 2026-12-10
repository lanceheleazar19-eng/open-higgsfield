"""Vista previa aproximada (NO es Roblox Studio) de las escenas volcadas por tests/vista_previa.lua.

Rasteriza las piezas (cajas, cilindros, esferas) con luz ambiental y puntual, dibuja las
SurfaceGui, los BillboardGui y la ScreenGui con un motor de maquetación simplificado.
Sirve para revisar encuadre, escala y qué tapa la interfaz en un móvil apaisado o en un Mac.
No reproduce sombras, materiales ni el renderizador real de Roblox.

Uso: python3 tests/vista_previa.py <carpeta_volcados> <carpeta_salida> [movil|mac]
Requiere numpy y Pillow.
"""
import json
import math
import re
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFont

FONT_DIR = "/usr/share/fonts/truetype/dejavu/"
DEVICES = {
    # ancho, alto (puntos), escala, márgenes seguros (izq, arriba, der, abajo)
    "movil": (844, 390, 2, (47, 58, 47, 21)),
    "mac": (1280, 760, 1, (0, 58, 0, 0)),
}
_fonts = {}


def font(bold, size):
    key = (bold, int(size))
    if key not in _fonts:
        name = "DejaVuSans-Bold.ttf" if bold else "DejaVuSans.ttf"
        _fonts[key] = ImageFont.truetype(FONT_DIR + name, max(int(size), 6))
    return _fonts[key]


# ------------------------------------------------------------------ 3D
def cf_parts(cf):
    return np.array(cf[:3], float), np.array(cf[3:12], float).reshape(3, 3)


def mesh(part):
    sx, sy, sz = part["size"]
    shape = part["shape"]
    if shape == "Cylinder":
        r, n = min(sy, sz) / 2, 14
        ring = [(math.cos(2 * math.pi * i / n) * r, math.sin(2 * math.pi * i / n) * r) for i in range(n)]
        verts = [(-sx / 2, y, z) for y, z in ring] + [(sx / 2, y, z) for y, z in ring] + [(-sx / 2, 0, 0), (sx / 2, 0, 0)]
        tris = []
        for i in range(n):
            j = (i + 1) % n
            tris += [(i, j, n + j), (i, n + j, n + i), (2 * n, j, i), (2 * n + 1, n + i, n + j)]
        return np.array(verts), tris
    if shape == "Ball":
        r, la, lo = min(sx, sy, sz) / 2, 7, 12
        verts = []
        for a in range(la + 1):
            t = math.pi * a / la
            for b in range(lo):
                p = 2 * math.pi * b / lo
                verts.append((r * math.sin(t) * math.cos(p), r * math.cos(t), r * math.sin(t) * math.sin(p)))
        tris = []
        for a in range(la):
            for b in range(lo):
                i, j = a * lo + b, a * lo + (b + 1) % lo
                tris += [(i, j, i + lo), (j, j + lo, i + lo)]
        return np.array(verts), tris
    hx, hy, hz = sx / 2, sy / 2, sz / 2
    verts = np.array([(x, y, z) for x in (-hx, hx) for y in (-hy, hy) for z in (-hz, hz)])
    quads = [(0, 1, 3, 2), (4, 6, 7, 5), (0, 4, 5, 1), (2, 3, 7, 6), (0, 2, 6, 4), (1, 5, 7, 3)]
    tris = []
    for a, b, c, d in quads:
        tris += [(a, b, c), (a, c, d)]
    return verts, tris


class Raster:
    def __init__(self, w, h, cam_cf, fov, bg=(0.05, 0.05, 0.07)):
        self.w, self.h = w, h
        self.cam_p, self.cam_r = cf_parts(cam_cf)
        self.f = (h / 2) / math.tan(math.radians(fov) / 2)
        self.color = np.zeros((h, w, 3))
        self.color[:] = bg
        self.depth = np.full((h, w), np.inf)

    def project(self, pts):
        c = (pts - self.cam_p) @ self.cam_r
        z = -c[:, 2]
        safe = np.where(z > 1e-3, z, 1e-3)
        return np.stack([self.w / 2 + c[:, 0] / safe * self.f, self.h / 2 - c[:, 1] / safe * self.f, z], axis=1)

    def triangle(self, p, col, alpha):
        if (p[:, 2] < 0.15).any():
            return
        xmin, xmax = int(max(math.floor(p[:, 0].min()), 0)), int(min(math.ceil(p[:, 0].max()), self.w - 1))
        ymin, ymax = int(max(math.floor(p[:, 1].min()), 0)), int(min(math.ceil(p[:, 1].max()), self.h - 1))
        if xmin > xmax or ymin > ymax:
            return
        (x0, y0, z0), (x1, y1, z1), (x2, y2, z2) = p
        area = (x1 - x0) * (y2 - y0) - (x2 - x0) * (y1 - y0)
        if abs(area) < 1e-9:
            return
        ys, xs = np.mgrid[ymin:ymax + 1, xmin:xmax + 1] + 0.5
        w0 = ((x1 - xs) * (y2 - ys) - (x2 - xs) * (y1 - ys)) / area
        w1 = ((x2 - xs) * (y0 - ys) - (x0 - xs) * (y2 - ys)) / area
        w2 = 1 - w0 - w1
        inside = (w0 >= -1e-6) & (w1 >= -1e-6) & (w2 >= -1e-6)
        if not inside.any():
            return
        z = 1 / (w0 / z0 + w1 / z1 + w2 / z2)
        region = self.depth[ymin:ymax + 1, xmin:xmax + 1]
        mask = inside & (z < region)
        if alpha >= 0.99:
            region[mask] = z[mask]
            self.color[ymin:ymax + 1, xmin:xmax + 1][mask] = col
        else:
            c = self.color[ymin:ymax + 1, xmin:xmax + 1]
            c[mask] = c[mask] * (1 - alpha) + np.array(col) * alpha

    def draw(self, parts, lights, ambient=(0.30, 0.25, 0.22), sun=None):
        opaque, glass = [], []
        lpos = np.array([l["pos"][:3] for l in lights]) if lights else np.zeros((0, 3))
        lcol = np.array([l["color"] for l in lights]) if lights else np.zeros((0, 3))
        lbri = np.array([l["brightness"] for l in lights]) if lights else np.zeros(0)
        lran = np.array([l["range"] for l in lights]) if lights else np.zeros(0)
        for part in parts:
            alpha = 1 - part["t"]
            if part["material"] == "Glass":
                alpha = min(alpha, 0.45)
            if alpha <= 0.02:
                continue
            verts, tris = mesh(part)
            pos, rot = cf_parts(part["cf"])
            world = verts @ rot.T + pos
            proj = self.project(world)
            base = np.array(part["color"])
            for a, b, c in tris:
                tri = world[[a, b, c]]
                n = np.cross(tri[1] - tri[0], tri[2] - tri[0])
                ln = np.linalg.norm(n)
                if ln < 1e-12:
                    continue
                n /= ln
                centre = tri.mean(axis=0)
                if part["shape"] == "Block" and np.dot(n, self.cam_p - centre) <= 0:
                    continue
                if np.dot(n, self.cam_p - centre) < 0:
                    n = -n
                if part["material"] == "Neon":
                    col = np.clip(base * 1.25 + 0.08, 0, 1)
                else:
                    light = np.array(ambient) + 0.18 * max(n[1], 0)
                    if sun is not None:
                        light = light + 0.55 * max(0.0, float(np.dot(n, -np.array(sun))))
                    if len(lpos):
                        d = lpos - centre
                        dist = np.linalg.norm(d, axis=1) + 1e-6
                        lam = np.clip((d @ n) / dist, 0, 1)
                        att = np.clip(1 - dist / lran, 0, 1) ** 1.3 * lbri
                        light = light + ((att * lam)[:, None] * lcol).sum(axis=0) * 0.45
                    col = 1 - np.exp(-base * light * 1.25)
                (glass if alpha < 0.99 else opaque).append((proj[[a, b, c]], col, alpha))
        for p, col, alpha in opaque:
            self.triangle(p, col, alpha)
        glass.sort(key=lambda t: -t[0][:, 2].mean())
        for p, col, alpha in glass:
            self.triangle(p, col, alpha)

    def image(self):
        img = np.clip(self.color, 0, 1) ** (1 / 1.15)
        return Image.fromarray((img * 255).astype(np.uint8), "RGB")


# ------------------------------------------------------------------ Interfaz
def rgba(c, t=0.0):
    c = c or [1, 1, 1]
    return tuple(int(max(0, min(1, x)) * 255) for x in c) + (int((1 - t) * 255),)


def child(node, cls):
    return next((c for c in node["children"] if c["class"] == cls), None)


def strip_rich(text):
    return re.sub(r"<[^>]+>", "", text or "")


def wrap(text, fnt, width):
    lines = []
    for para in strip_rich(text).split("\n"):
        words, line = para.split(" "), ""
        for w in words:
            test = (line + " " + w) if line else w
            if fnt.getlength(test) <= width or not line:
                line = test
            else:
                lines.append(line)
                line = w
        lines.append(line)
    return lines


class GuiPainter:
    def __init__(self, img, s, scene_parts=None):
        self.img, self.s = img, s
        self.draw = ImageDraw.Draw(img, "RGBA")

    def text_size(self, node, w, h):
        bold = "Bold" in node.get("font", "") or "Black" in node.get("font", "")
        if node.get("scaled"):
            mx = (child(node, "UITextSizeConstraint") or {}).get("max", 100) * self.s
            size = mx
            while size > 7:
                f = font(bold, size)
                lines = wrap(node["text"], f, w)
                if len(lines) * size * 1.18 <= h and max(f.getlength(l) for l in lines) <= w + 1:
                    break
                size -= 1
            return bold, size
        return bold, node.get("tsize", 14) * self.s

    def auto_height(self, node, w):
        if node.get("text") is not None:
            bold, size = self.text_size(dict(node, scaled=False), w, 10000)
            return len(wrap(node["text"], font(bold, size), w)) * size * 1.18
        return None

    def measure(self, node, pw, ph):
        sx, ox, sy, oy = node["size"]
        w, h = pw * sx + ox * self.s, ph * sy + oy * self.s
        ratio = (child(node, "UIAspectRatioConstraint") or {}).get("ratio")
        if ratio:
            if w / max(h, 1) > ratio:
                w = h * ratio
            else:
                h = w / ratio
        if node.get("auto") in ("Y", "XY"):
            content = self.content_height(node, w)
            if content is not None:
                h = max(h, content)
        if node.get("auto") in ("X", "XY") and node.get("text") is not None:
            bold, size = self.text_size(dict(node, scaled=False), 10000, h)
            pad = child(node, "UIPadding")
            w = max(w, font(bold, size).getlength(strip_rich(node["text"])) + (pad["pad"][2] + pad["pad"][3]) * self.s if pad else 0)
        return w, h

    def content_height(self, node, w):
        pad = child(node, "UIPadding")
        p = [x * self.s for x in pad["pad"]] if pad else [0, 0, 0, 0]
        inner = w - p[2] - p[3]
        layout = child(node, "UIListLayout")
        grid = child(node, "UIGridLayout")
        kids = [c for c in node["children"] if "pos" in c and c.get("visible", True)]
        if node.get("text") is not None and not kids:
            return self.auto_height(node, inner)
        if layout and not layout["horizontal"]:
            gap = layout["padding"][1] * self.s
            total = sum(self.measure(c, inner, 0)[1] for c in kids) + gap * max(len(kids) - 1, 0)
            return total + p[0] + p[1]
        if grid:
            cw = inner * grid["cell"][0] + grid["cell"][1] * self.s
            ch = grid["cell"][3] * self.s
            per_row = max(1, int((inner + grid["cellpad"][1] * self.s) // (cw + inner * grid["cellpad"][0] + grid["cellpad"][1] * self.s)))
            rows = math.ceil(len(kids) / per_row)
            return rows * ch + max(rows - 1, 0) * grid["cellpad"][3] * self.s + p[0] + p[1]
        return None

    def paint(self, node, rect, place=None):
        x, y, w, h = rect
        if "pos" not in node:
            return
        if not node.get("visible", True):
            return
        if place is None:
            nw, nh = self.measure(node, w, h)
            px, ox, py, oy = node["pos"]
            ax, ay = node["anchor"]
            nx = x + w * px + ox * self.s - ax * nw
            ny = y + h * py + oy * self.s - ay * nh
        else:
            nx, ny, nw, nh = place
        box = [nx, ny, nx + nw, ny + nh]
        radius = (child(node, "UICorner") or {}).get("radius")
        if node["bgt"] < 1 and node["class"] != "ScrollingFrame":
            fill = rgba(node["bg"], node["bgt"])
            if radius is not None:
                self.draw.rounded_rectangle(box, radius=min(radius * self.s, nw / 2, nh / 2), fill=fill)
            else:
                self.draw.rectangle(box, fill=fill)
        stroke = child(node, "UIStroke")
        if stroke:
            self.draw.rounded_rectangle(box, radius=min((radius or 0) * self.s, nw / 2, nh / 2), outline=rgba(stroke["color"]), width=max(1, int(stroke["thickness"] * self.s)))
        if node["class"] == "ViewportFrame" and node.get("camera") and nw > 4 and nh > 4:
            r = Raster(int(nw), int(nh), node["camera"]["cf"], node["camera"]["fov"], bg=node["bg"])
            r.draw(node["parts"], [], ambient=tuple(np.array(node.get("ambient") or [0.6, 0.6, 0.6]) * 0.75), sun=(0.3, -0.8, -0.5))
            vp = r.image().convert("RGBA")
            mask = Image.new("L", vp.size, 0)
            ImageDraw.Draw(mask).rounded_rectangle([0, 0, vp.size[0] - 1, vp.size[1] - 1], radius=int((radius or 0) * self.s), fill=255)
            self.img.paste(vp, (int(nx), int(ny)), mask)
        if node.get("text") and node.get("ttrans", 0) < 0.99:
            pad = child(node, "UIPadding")
            p = [v * self.s for v in pad["pad"]] if pad else [0, 0, 0, 0]
            tw, th = nw - p[2] - p[3], nh - p[0] - p[1]
            bold, size = self.text_size(node, tw, th)
            f = font(bold, size)
            lines = wrap(node["text"], f, tw)
            total = len(lines) * size * 1.18
            ty = ny + p[0] + {"Top": 0, "Bottom": th - total}.get(node["yalign"], (th - total) / 2)
            for line in lines:
                lw = f.getlength(line)
                tx = nx + p[2] + {"Left": 0, "Right": tw - lw}.get(node["xalign"], (tw - lw) / 2)
                self.draw.text((tx, ty), line, font=f, fill=rgba(node["tcolor"], node.get("ttrans", 0)))
                ty += size * 1.18
        self.layout_children(node, (nx, ny, nw, nh))

    def layout_children(self, node, rect):
        x, y, w, h = rect
        pad = child(node, "UIPadding")
        if pad:
            t, b, l, r = [v * self.s for v in pad["pad"]]
            x, y, w, h = x + l, y + t, w - l - r, h - t - b
        kids = sorted([c for c in node["children"] if "pos" in c], key=lambda c: c.get("z", 1))
        layout, grid = child(node, "UIListLayout"), child(node, "UIGridLayout")
        clip = node["class"] == "ScrollingFrame"
        target = self
        if clip:
            layer = Image.new("RGBA", self.img.size, (0, 0, 0, 0))
            target = GuiPainter(layer, self.s)
        ordered = [c for c in node["children"] if "pos" in c and c.get("visible", True)]
        if layout:
            gap = (layout["padding"][0] * (w if layout["horizontal"] else h)) + layout["padding"][1] * self.s
            sizes = [self.measure(c, w, h) for c in ordered]
            if layout["horizontal"]:
                total = sum(s[0] for s in sizes) + gap * max(len(sizes) - 1, 0)
                cx = x + {"Center": (w - total) / 2, "Right": w - total}.get(layout["halign"], 0)
                for c, (cw, ch) in zip(ordered, sizes):
                    cy = y + {"Center": (h - ch) / 2, "Bottom": h - ch}.get(layout["valign"], 0)
                    target.paint(c, rect, (cx, cy, cw, ch))
                    cx += cw + gap
            else:
                total = sum(s[1] for s in sizes) + gap * max(len(sizes) - 1, 0)
                cy = y if clip or node.get("auto") in ("Y", "XY") else y + {"Center": (h - total) / 2, "Bottom": h - total}.get(layout["valign"], 0)
                for c, (cw, ch) in zip(ordered, sizes):
                    cx = x + {"Center": (w - cw) / 2, "Right": w - cw}.get(layout["halign"], 0)
                    target.paint(c, rect, (cx, cy, cw, ch))
                    cy += ch + gap
        elif grid:
            cw = w * grid["cell"][0] + grid["cell"][1] * self.s
            ch = h * grid["cell"][2] + grid["cell"][3] * self.s
            gx = w * grid["cellpad"][0] + grid["cellpad"][1] * self.s
            gy = grid["cellpad"][3] * self.s
            per_row = max(1, int((w + gx) // (cw + gx)))
            for i, c in enumerate(ordered):
                target.paint(c, rect, (x + (i % per_row) * (cw + gx), y + (i // per_row) * (ch + gy), cw, ch))
        else:
            for c in kids:
                target.paint(c, (x, y, w, h))
        if clip:
            mask = Image.new("L", self.img.size, 0)
            ImageDraw.Draw(mask).rectangle([x, y, x + w, y + h], fill=255)
            self.img.paste(layer, (0, 0), Image.composite(layer, Image.new("RGBA", self.img.size, (0, 0, 0, 0)), mask).getchannel("A"))


def face_corners(part, face):
    pos, rot = cf_parts(part["cf"])
    sx, sy, sz = [v / 2 for v in part["size"]]
    # (esquina sup-izq, sup-der, inf-der, inf-izq) en local, vistas desde fuera de la cara
    table = {
        "Back": [(-sx, sy, sz), (sx, sy, sz), (sx, -sy, sz), (-sx, -sy, sz)],
        "Front": [(sx, sy, -sz), (-sx, sy, -sz), (-sx, -sy, -sz), (sx, -sy, -sz)],
    }
    local = table.get(face)
    if not local:
        return None, None
    corners = np.array(local) @ rot.T + pos
    normal = rot @ np.array([0, 0, 1 if face == "Back" else -1])
    return corners, normal


def render(dump, out, device):
    W, H, S, (il, it, ir, ib) = DEVICES[device]
    w, h = W * S, H * S
    r = Raster(w, h, dump["camera"]["cf"], dump["camera"]["fov"], bg=(0.08, 0.07, 0.1))
    r.draw(dump["parts"], dump["lights"])
    img = r.image().convert("RGBA")
    # Corrección de color del juego (la apertura exclusiva atenúa el taller y lo tiñe de azul).
    grade = dump.get("grade")
    if grade and (abs(grade["brightness"]) > 0.005 or min(grade["tint"]) < 0.995):
        a = np.asarray(img).astype(np.float32) / 255
        a[..., :3] = np.clip(a[..., :3] * np.array(grade["tint"], np.float32) + grade["brightness"], 0, 1)
        img = Image.fromarray((a * 255).astype(np.uint8), "RGBA")
    # SurfaceGui sobre las piezas (cara del cliente, letrero, etiquetas)
    for surf in dump["surfaces"]:
        corners, normal = face_corners(surf["part"], surf["face"])
        if corners is None or np.dot(normal, r.cam_p - corners.mean(axis=0)) <= 0:
            continue
        proj = r.project(corners)
        if (proj[:, 2] < 0.2).any():
            continue
        cx, cy = proj[:, :2].mean(axis=0)
        if not (0 <= cx < w and 0 <= cy < h) or r.depth[int(cy), int(cx)] < proj[:, 2].mean() - 0.08:
            continue
        fw = np.linalg.norm(corners[1] - corners[0])
        fh = np.linalg.norm(corners[3] - corners[0])
        pps = min(surf["pps"], 300 / max(fw, fh))
        tex = Image.new("RGBA", (max(int(fw * pps), 2), max(int(fh * pps), 2)), (0, 0, 0, 0))
        GuiPainter(tex, pps / max(surf["pps"], 1) * 1.0).layout_children(surf["gui"], (0, 0, tex.size[0], tex.size[1]))
        src = [(0, 0), (tex.size[0], 0), (tex.size[0], tex.size[1]), (0, tex.size[1])]
        dst = [tuple(p) for p in proj[:, :2]]
        coeffs = perspective_coeffs(dst, src)
        warped = tex.transform((w, h), Image.PERSPECTIVE, coeffs, Image.BILINEAR)
        img.alpha_composite(warped)
    # Pantalla: zona segura del móvil y botones de Roblox
    gui_rect = (il * S, it * S, w - (il + ir) * S, h - (it + ib) * S)
    painter = GuiPainter(img, S)
    for bb in dump["billboards"]:
        at = np.array(bb["at"][:3]) + np.array(bb["offset"])
        p = r.project(at[None, :])[0]
        if p[2] <= 0.2:
            continue
        # Tamaño en studs (Scale) o en píxeles de pantalla (Offset, constante con la distancia).
        bw = bb["size"][0] * r.f / p[2] + bb["size"][1] * S
        bh = bb["size"][2] * r.f / p[2] + bb["size"][3] * S
        painter.layout_children(bb["gui"], (p[0] - bw / 2, p[1] - bh / 2, bw, bh))
    if dump["gui"].get("enabled", True):
        painter.layout_children(dump["gui"], gui_rect)
    d = ImageDraw.Draw(img, "RGBA")
    for i in range(2):
        d.rounded_rectangle([(il + 12 + i * 48) * S, 12 * S, (il + 52 + i * 48) * S, 52 * S], radius=12 * S, fill=(20, 20, 20, 170))
    img.convert("RGB").save(out)


def perspective_coeffs(dst, src):
    m = []
    for (x, y), (u, v) in zip(dst, src):
        m.append([x, y, 1, 0, 0, 0, -u * x, -u * y])
        m.append([0, 0, 0, x, y, 1, -v * x, -v * y])
    a = np.array(m, float)
    b = np.array(src, float).reshape(8)
    return np.linalg.solve(a, b).tolist()


if __name__ == "__main__":
    src, dst = Path(sys.argv[1]), Path(sys.argv[2])
    device = sys.argv[3] if len(sys.argv) > 3 else "movil"
    dst.mkdir(parents=True, exist_ok=True)
    for f in sorted(src.glob("*.json")):
        render(json.loads(f.read_text(encoding="utf-8")), dst / (f.stem + "_" + device + ".png"), device)
        print("  ", f.stem)
