import argparse
import base64
import math
import pathlib
import random
import tempfile
from io import BytesIO

from PIL import Image

from render import chrome

SOURCE = pathlib.Path(__file__).resolve().parent
MEDIA = SOURCE.parent
ICON = SOURCE / "raw" / "keyart" / "icon.png"
DUO = SOURCE / "raw" / "duo"
BEZEL = SOURCE / "raw" / "bezel" / "iPhone Duo - Night Sky - Inner Open Landscape.png"
BEZEL_INSET = 120

PAPER = "#fbf5ea"
CREAM = "#f3e7cf"
MUSTARD = "#e3b04b"
OLIVE = "#8fa84e"
TEAL = "#4f9a90"
DENIM = "#5f86b3"
PLUM = "#9a5f82"
BACKGROUND = "radial-gradient(70% 80% at 50% 45%, #4a9ad6 0%, #2477b8 42%, #17507f 100%)"
SHADOW = "rgba(8, 30, 60, 0.45)"
METAL = ("#0b2238", "#4f86b4", "#1d4469")

DUO_SCALE = 3
DUO_POINTS = 951

SHOWCASE = [
    ("fold-feed-post", (4, 170, 392, 352), 1.42, -3),
    ("fold-feed-post", (494, 36, 852, 232), 1.32, 2),
    ("fold-feed-post", (494, 300, 852, 410), 1.38, -2),
]


def page(width, height, body, rays=None):
    burst = ""
    if rays:
        cx, cy, radius = rays
        stops = ",".join(
            f"rgba(251,245,234,{0.16 if i % 2 == 0 else 0}) {i * 10}deg {(i + 1) * 10}deg" for i in range(36)
        )
        burst = (
            f"<div style='position:absolute;left:{cx - radius}px;top:{cy - radius}px;width:{radius * 2}px;height:{radius * 2}px;"
            f"border-radius:50%;background:conic-gradient({stops});"
            f"-webkit-mask:radial-gradient(circle, #000 0%, #000 35%, transparent 70%);mask:radial-gradient(circle, #000 0%, #000 35%, transparent 70%)'></div>"
        )
    return f"""<!doctype html><html><head><meta charset="utf-8"><style>
html, body {{ margin: 0; width: {width}px; height: {height}px; overflow: hidden; }}
body {{ position: relative; background: {BACKGROUND}; }}
.glow {{ position: absolute; inset: 0; background: radial-gradient(35% 45% at 50% 48%, rgba(255, 236, 200, 0.35), transparent 70%); }}
.abs {{ position: absolute; }}
.icon img {{ width: 100%; height: 100%; display: block; filter: drop-shadow(0 {height * 0.03:.0f}px {height * 0.05:.0f}px {SHADOW}); }}
svg {{ overflow: visible; }}
</style></head><body>{burst}<div class="glow"></div>{body}</body></html>"""


def icon(cx, cy, size):
    data = base64.b64encode(ICON.read_bytes()).decode()
    return (
        f"<div class='abs icon' style='left:{cx - size / 2}px;top:{cy - size / 2}px;width:{size}px;height:{size}px'>"
        f"<img src='data:image/png;base64,{data}'></div>"
    )


def shape(size, color, kind):
    if kind == "circle":
        return f"<svg width='{size}' height='{size}'><circle cx='{size / 2}' cy='{size / 2}' r='{size / 2}' fill='{color}'/></svg>", size, size
    if kind == "pill":
        return f"<svg width='{size}' height='{size * 0.4}'><rect width='{size}' height='{size * 0.4}' rx='{size * 0.2}' fill='{color}'/></svg>", size, size * 0.4
    return f"<svg width='{size}' height='{size}'><rect width='{size}' height='{size}' rx='{size * 0.2}' fill='{color}'/></svg>", size, size


def overlaps(box, boxes, margin):
    x, y, w, h = box
    for bx, by, bw, bh in boxes:
        if x < bx + bw + margin and x + w + margin > bx and y < by + bh + margin and y + h + margin > by:
            return True
    return False


def confetti(width, height, blocked, count, scale, seed, center=None, spread=None):
    rng = random.Random(seed)
    placed = list(blocked)
    out = ""
    colors = [MUSTARD, PAPER, OLIVE, TEAL, DENIM, PLUM, CREAM]
    attempts = 0
    while count > 0 and attempts < 8000:
        attempts += 1
        svg, w, h = shape(scale * rng.uniform(0.14, 0.32), rng.choice(colors), rng.choice(["circle", "pill", "square"]))
        if center:
            angle = rng.uniform(0, math.tau)
            radius = rng.uniform(spread[0], spread[1])
            x = center[0] + math.cos(angle) * radius * (width / height if width > height else 1) - w / 2
            y = center[1] + math.sin(angle) * radius - h / 2
        else:
            x, y = rng.uniform(-w * 0.3, width - w * 0.7), rng.uniform(-h * 0.3, height - h * 0.7)
        if x < -w * 0.4 or y < -h * 0.4 or x > width - w * 0.6 or y > height - h * 0.6:
            continue
        if overlaps((x, y, w, h), placed, scale * 0.12):
            continue
        placed.append((x, y, w, h))
        rotation = rng.uniform(-35, 35)
        out += f"<div class='abs' style='left:{x}px;top:{y}px;transform:rotate({rotation:.1f}deg)'>{svg}</div>"
        count -= 1
    return out


def duo_uri(screen, box=None):
    image = Image.open(DUO / f"{screen}.png").convert("RGB")
    if box:
        image = image.crop(tuple(round(v * DUO_SCALE) for v in box))
    buffer = BytesIO()
    image.save(buffer, "PNG")
    return "data:image/png;base64," + base64.b64encode(buffer.getvalue()).decode(), image.width / image.height


def duo(cx, top, width, screen):
    bezel = Image.open(BEZEL).convert("RGBA")
    shot = Image.open(DUO / f"{screen}.png").convert("RGBA")
    device = Image.new("RGBA", bezel.size, (0, 0, 0, 0))
    device.paste(shot, (BEZEL_INSET, BEZEL_INSET))
    device.alpha_composite(bezel)
    buffer = BytesIO()
    device.save(buffer, "PNG")
    uri = "data:image/png;base64," + base64.b64encode(buffer.getvalue()).decode()
    height = width * bezel.height / bezel.width
    inset = width * BEZEL_INSET / bezel.width
    points = width * shot.width / bezel.width / DUO_POINTS
    html = (
        f"<img class='abs' src='{uri}' style='left:{cx - width / 2}px;top:{top}px;width:{width}px;height:{height}px;"
        f"filter:drop-shadow(0 {width * 0.035}px {width * 0.05}px rgba(8,30,60,0.55))'>"
    )
    return html, height, inset, points


def header(width, height):
    u = height
    device = min(u * 1.12, width * 0.5)
    cx = width / 2
    html, device_h, _, _ = duo(cx, 0, device, "fold-feed-post")
    top = (height - device_h) / 2
    html, device_h, _, _ = duo(cx, top, device, "fold-feed-post")
    size = device * 0.2
    badge_x, badge_y = cx - device / 2 - size * 1.25, top + device_h * 0.08
    blocked = [(badge_x - size * 0.1, top - size * 0.2, device + size * 1.5, device_h + size * 0.4)]
    body = confetti(width, height, blocked, 120, u * 0.09, 7, center=(cx, height / 2), spread=(device * 0.58, width * 0.62))
    body += html + icon(badge_x + size / 2, badge_y + size / 2, size)
    return page(width, height, body, rays=(cx, height * 0.5, width * 0.62))


def lifted(x, y, width, screen, box, rotation):
    uri, ratio = duo_uri(screen, box)
    height = width / ratio
    return (
        f"<div class='abs' style='left:{x}px;top:{y}px;width:{width}px;height:{height}px;border-radius:{width * 0.04}px;overflow:hidden;"
        f"transform:rotate({rotation}deg);box-shadow:0 {width * 0.04}px {width * 0.1}px -{width * 0.02}px rgba(8,30,60,0.6), "
        f"0 0 0 {width * 0.002}px rgba(255,255,255,0.6)'><img src='{uri}' style='display:block;width:100%;height:100%'></div>"
    )


def search(width, height):
    k = width / 3840
    device = 2650 * k
    cx = width / 2
    top = 560 * k
    html, device_h, inset, points = duo(cx, top, device, "fold-feed-post")
    body = confetti(width, height, [(cx - device * 0.56, top - 120 * k, device * 1.12, height)], 26, 220 * k, 3)
    heroes = ""
    for screen, box, grow, tilt in SHOWCASE:
        source_x = cx - device / 2 + inset + (box[0] + box[2]) / 2 * points
        source_y = top + inset + (box[1] + box[3]) / 2 * points
        card_w = (box[2] - box[0]) * points * grow
        card_h = (box[3] - box[1]) * points * grow
        heroes += lifted(source_x - card_w / 2, source_y - card_h / 2, card_w, screen, box, tilt)
    return page(width, height, body + html + heroes, rays=(cx, height * 0.5, 2600 * k))


TARGETS = {
    "header-3840x1646": (header, 3840, 1646),
    "header-5244x2950": (header, 5244, 2950),
    "search-3840x2560": (search, 3840, 2560),
    "search-1920x1280": (search, 1920, 1280),
}


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("targets", nargs="*", default=list(TARGETS), help=", ".join(TARGETS))
    args = parser.parse_args()
    unknown = set(args.targets) - set(TARGETS)
    if unknown:
        parser.error(f"unknown targets: {', '.join(sorted(unknown))}")
    with tempfile.TemporaryDirectory() as work:
        for name in args.targets:
            builder, width, height = TARGETS[name]
            path = pathlib.Path(work) / f"{name}.html"
            path.write_text(builder(width, height))
            folder = "header" if name.startswith("header") else "search"
            out = MEDIA / folder / f"{name}.png"
            chrome(path, out, width, height)
            print(out)


if __name__ == "__main__":
    main()
