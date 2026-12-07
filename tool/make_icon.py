"""Draws the dayline icon and writes every platform size.

Same brush as the onboarding scenes (lib/features/onboarding/onboarding_art.dart):
a lavender ground, paper-white quote marks, one charcoal line for the day and a
green reminder dot on it. Run from the repo root: python3 tool/make_icon.py
"""

import math
from pathlib import Path

from PIL import Image, ImageDraw

INK = (42, 43, 41, 255)
PAPER = (253, 255, 247, 255)
LAVENDER = (180, 173, 234, 255)
GREEN = (89, 255, 160, 255)
S = 2048  # drawn large, scaled down for every size


def catmull(points, steps=24):
    out = []
    for i in range(len(points) - 1):
        p0 = points[max(0, i - 1)]
        p1, p2 = points[i], points[i + 1]
        p3 = points[min(len(points) - 1, i + 2)]
        for j in range(steps):
            t = j / steps
            out.append(tuple(
                0.5 * (2 * p1[k] + (p2[k] - p0[k]) * t + (2 * p0[k] - 5 * p1[k] + 4 * p2[k] - p3[k]) * t * t
                       + (3 * p1[k] - p0[k] - 3 * p2[k] + p3[k]) * t ** 3)
                for k in (0, 1)))
    out.append(points[-1])
    return out


def brush(draw, points, width, color, seed=0):
    """Tapered brush stroke: lands quickly, swells a little, lifts into a tail."""
    pts = catmull([(x * S, y * S) for x, y in points]) if len(points) > 2 else [
        (points[0][0] * S + (points[1][0] - points[0][0]) * S * i / 24,
         points[0][1] * S + (points[1][1] - points[0][1]) * S * i / 24) for i in range(25)]
    lengths = [0.0]
    for a, b in zip(pts, pts[1:]):
        lengths.append(lengths[-1] + math.dist(a, b))
    total = lengths[-1]
    left, right = [], []
    for i, p in enumerate(pts):
        a, b = pts[max(0, i - 1)], pts[min(len(pts) - 1, i + 1)]
        dx, dy = b[0] - a[0], b[1] - a[1]
        n = math.hypot(dx, dy) or 1
        nx, ny = -dy / n, dx / n
        u = lengths[i] / total
        taper = max(0.12, min(1, u / 0.08, (1 - u) / 0.28)) ** 0.75
        half = width * S / 2 * taper * (1 + 0.12 * math.sin(u * 11 + seed * 1.7))
        left.append((p[0] + nx * half, p[1] + ny * half))
        right.append((p[0] - nx * half, p[1] - ny * half))
    draw.polygon(left + right[::-1], fill=color)


def dot(draw, cx, cy, r, color):
    draw.ellipse([(cx - r) * S, (cy - r) * S, (cx + r) * S, (cy + r) * S], fill=color)


def foreground(scale=1.0):
    """The mark on a transparent square. [scale] shrinks it toward the centre
    for the adaptive icon, whose mask can crop a third of the edges."""
    img = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)

    def at(x, y):
        return 0.5 + (x - 0.5) * scale, 0.5 + (y - 0.5) * scale

    for ox in (0.0, 0.2):
        cx, cy = at(0.38 + ox, 0.40)
        dot(d, cx, cy, 0.075 * scale, PAPER)
        brush(d, [at(0.325 + ox, 0.39), at(0.335 + ox, 0.25), at(0.43 + ox, 0.16)], 0.06 * scale, PAPER, seed=3)
    brush(d, [at(0.08, 0.70), at(0.3, 0.62), at(0.5, 0.71), at(0.7, 0.61), at(0.92, 0.66)], 0.07 * scale, INK, seed=8)
    gx, gy = at(0.7, 0.61)
    dot(d, gx, gy - 0.004 * scale, 0.05 * scale, GREEN)
    return img


def full(scale=1.0, radius=0.0):
    img = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    ImageDraw.Draw(img).rounded_rectangle([0, 0, S - 1, S - 1], radius=int(radius * S), fill=LAVENDER)
    img.alpha_composite(foreground(scale))
    return img


def save(img, path, size):
    path.parent.mkdir(parents=True, exist_ok=True)
    img.resize((size, size), Image.LANCZOS).save(path)


def main():
    root = Path(__file__).resolve().parent.parent
    square = full()
    rounded = full(radius=0.22)
    res = root / "android/app/src/main/res"
    for density, size in {"mdpi": 48, "hdpi": 72, "xhdpi": 96, "xxhdpi": 144, "xxxhdpi": 192}.items():
        save(rounded, res / f"mipmap-{density}/ic_launcher.png", size)
        save(foreground(0.74), res / f"mipmap-{density}/ic_launcher_foreground.png", size * 108 // 48)
    # Every existing iOS, macOS and web icon keeps its size and gets the new art.
    for pattern, art in [("ios/Runner/Assets.xcassets/AppIcon.appiconset/*.png", square),
                         ("macos/Runner/Assets.xcassets/AppIcon.appiconset/*.png", rounded),
                         ("web/icons/Icon-maskable-*.png", full(0.8)),
                         ("web/icons/Icon-[0-9]*.png", rounded),
                         ("web/favicon.png", rounded)]:
        for path in root.glob(pattern):
            save(art, path, Image.open(path).size[0])
    save(rounded, root / "docs/icon.png", 512)


if __name__ == "__main__":
    main()
