import json
import shutil
import sys
from pathlib import Path

ORIGIN, SIDE = 100.0, 824.0
TAB_HEIGHT, TAB_START, TAB_END = 130.0, 372.0, 520.0
CORNER_HALF = [(0, 258.43), (0.12, 236.4), (0.58, 216.18), (1.13, 201.81), (1.77, 187.29), (2.48, 174.31),
               (3.23, 162.81), (4.24, 151.08), (5.73, 139.08), (7.66, 127.19), (9.83, 116.81),
               (12.21, 108.26), (14.89, 99.86), (18.86, 89.99), (22.68, 82.33), (26.13, 76.32),
               (30.68, 69.34), (37.2, 60.96), (42.99, 54.36), (48.65, 48.65)]
CORNER = CORNER_HALF + [(y, x) for x, y in reversed(CORNER_HALF[:-1])]

AWNING_TOP, AWNING_BASE = 325.0, 433.0
AWNING_TOP_L, AWNING_TOP_R = 180.0, 844.0
AWNING_BASE_L, AWNING_BASE_R = 126.0, 898.0
SCALLOP_DEPTH = 48.0
STRIPES = 5

INTERIOR = (184.0, 418.0, 656.0, 357.0)
PAPER = (236.0, 523.0, 560.0, 252.0)
SHELF = (168.0, 773.0, 688.0, 46.0)


def f(v):
    return f"{v:.1f}"


def smooth(points):
    parts = []
    for (x0, y0), (x1, y1) in zip(points, points[1:]):
        parts.append(f"Q{f(x0)} {f(y0)} {f((x0 + x1) / 2)} {f((y0 + y1) / 2)}")
    x, y = points[-1]
    parts.append(f"L{f(x)} {f(y)}")
    return " ".join(parts)


def corner(transform):
    return [transform(x, y) for x, y in CORNER]


def folder():
    o, w, t = ORIGIN, SIDE, TAB_HEIGHT
    top_left = corner(lambda x, y: (o + x, o + y))
    top_right = corner(lambda x, y: (o + w - y, o + t + x))
    bottom_right = corner(lambda x, y: (o + w - x, o + w - y))
    bottom_left = corner(lambda x, y: (o + y, o + w - x))
    start, end = o + TAB_START, o + TAB_END
    return " ".join([
        f"M{f(top_left[0][0])} {f(top_left[0][1])}",
        smooth(top_left),
        f"L{f(start - 50.0)} {f(o)}",
        f"C{f(start + 20.0)} {f(o)} {f(end - 70.0)} {f(o + t)} {f(end)} {f(o + t)}",
        f"L{f(top_right[0][0])} {f(top_right[0][1])}",
        smooth(top_right),
        f"L{f(bottom_right[0][0])} {f(bottom_right[0][1])}",
        smooth(bottom_right),
        f"L{f(bottom_left[0][0])} {f(bottom_left[0][1])}",
        smooth(bottom_left),
        "Z",
    ])


def top_x(i):
    return AWNING_TOP_L + (AWNING_TOP_R - AWNING_TOP_L) * i / STRIPES


def base_x(i):
    return AWNING_BASE_L + (AWNING_BASE_R - AWNING_BASE_L) * i / STRIPES


def scallop_radius():
    return (AWNING_BASE_R - AWNING_BASE_L) / STRIPES / 2


def scallop(to_x):
    return f"A{f(scallop_radius())} {f(SCALLOP_DEPTH)} 0 0 1 {f(to_x)} {f(AWNING_BASE)}"


def awning():
    c = 30.0
    parts = [
        f"M{f(AWNING_TOP_L - 4.0)} {f(AWNING_TOP + c)}",
        f"Q{f(AWNING_TOP_L)} {f(AWNING_TOP)} {f(AWNING_TOP_L + c)} {f(AWNING_TOP)}",
        f"L{f(AWNING_TOP_R - c)} {f(AWNING_TOP)}",
        f"Q{f(AWNING_TOP_R)} {f(AWNING_TOP)} {f(AWNING_TOP_R + 4.0)} {f(AWNING_TOP + c)}",
        f"L{f(AWNING_BASE_R)} {f(AWNING_BASE)}",
    ]
    parts += [scallop(base_x(i - 1)) for i in range(STRIPES, 0, -1)]
    parts.append("Z")
    return " ".join(parts)


def stripe(i):
    return " ".join([
        f"M{f(top_x(i))} {f(AWNING_TOP)}",
        f"L{f(top_x(i + 1))} {f(AWNING_TOP)}",
        f"L{f(base_x(i + 1))} {f(AWNING_BASE)}",
        scallop(base_x(i)),
        "Z",
    ])


def rrect(x, y, w, h, r):
    return (f"M{f(x + r)} {f(y)} L{f(x + w - r)} {f(y)} Q{f(x + w)} {f(y)} {f(x + w)} {f(y + r)} "
            f"L{f(x + w)} {f(y + h - r)} Q{f(x + w)} {f(y + h)} {f(x + w - r)} {f(y + h)} "
            f"L{f(x + r)} {f(y + h)} Q{f(x)} {f(y + h)} {f(x)} {f(y + h - r)} "
            f"L{f(x)} {f(y + r)} Q{f(x)} {f(y)} {f(x + r)} {f(y)} Z")


def paper(dx=0.0, dy=0.0):
    x, y, w, h = PAPER
    return rrect(x + dx, y + dy, w, h - dy, 22.0)


def print_marks():
    x, y, w, h = PAPER
    image = rrect(x + 54.0, y + 48.0, 174.0, 162.0, 14.0)
    lx = x + 262.0
    lw = x + w - 54.0 - lx
    lines = [rrect(lx, y + 50.0, lw, 36.0, 10.0),
             rrect(lx, y + 115.0, lw, 18.0, 9.0),
             rrect(lx, y + 155.0, lw, 18.0, 9.0),
             rrect(lx, y + 194.0, lw * 0.72, 18.0, 9.0)]
    return " ".join([image] + lines)


def interior():
    x, y, w, h = INTERIOR
    return rrect(x, y, w, h, 18.0)


def shelf():
    x, y, w, h = SHELF
    return rrect(x, y, w, h, 14.0)


def svg(path):
    return ('<svg width="1024" height="1024" viewBox="0 0 1024 1024" fill="none" '
            'xmlns="http://www.w3.org/2000/svg">\n'
            f'<path d="{path}" fill="#000000"/>\n</svg>\n')


def rgb(hex_value):
    v = int(hex_value, 16)
    return ((v >> 16) & 255) / 255, ((v >> 8) & 255) / 255, (v & 255) / 255


def mix(hex_value, other, amount):
    a, b = rgb(hex_value), rgb(other)
    return "".join(f"{round((x + (y - x) * amount) * 255):02X}" for x, y in zip(a, b))


def srgb(hex_value):
    r, g, b = rgb(hex_value)
    return f"srgb:{r:.5f},{g:.5f},{b:.5f},1.00000"


def layer(name, colors, glass, opacity=1.0):
    light, dark = colors
    item = {
        "fill-specializations": [{"value": {"solid": srgb(light)}},
                                 {"appearance": "dark", "value": {"solid": srgb(dark)}}],
        "glass": glass, "image-name": f"{name}.svg", "name": name,
        "position": {"scale": 1, "translation-in-points": [0, 0]},
    }
    if opacity < 1:
        item["opacity"] = opacity
    return item


def group(name, layers, shadow, translucency):
    return {"layers": layers, "name": name, "shadow": {"kind": "neutral", "opacity": shadow},
            "translucency": {"enabled": translucency > 0, "value": translucency or 0.5}}


CREAM = ("FBF4E6", "F3E6CC")
PRINT = ("D2BA94", "C6AE88")


def document(tint):
    light, dark = tint
    interior_tone = (mix(light, "3A1A0A", 0.32), mix(dark, "1C0E06", 0.45))
    shelf_tone = (mix(light, "FBF4E6", 0.38), mix(dark, "F3E6CC", 0.3))
    return {
        "fill-specializations": [
            {"value": {"linear-gradient": [srgb("F6EBD3"), srgb("EBD9B6")]}},
            {"appearance": "dark", "value": {"linear-gradient": [srgb("2A201B"), srgb("1C1512")]}},
        ],
        "groups": [
            group("Awning", [layer("Stripes", CREAM, True, 0.6), layer("Awning", tint, True)], 0.4, 0.2),
            group("Paper", [layer("Print", PRINT, False), layer("Paper", CREAM, False),
                            layer("BackSheet", CREAM, False, 0.7)], 0.3, 0),
            group("Stall", [layer("Shelf", shelf_tone, True), layer("Interior", interior_tone, False, 0.55)],
                  0.2, 0),
            group("Folder", [layer("Folder", tint, True)], 0.5, 0.4),
        ],
        "supported-platforms": {"circles": ["watchOS"], "squares": "shared"},
    }


def write(target, tint):
    target = Path(target)
    if target.exists():
        shutil.rmtree(target)
    assets = target / "Assets"
    assets.mkdir(parents=True)
    shapes = {
        "Folder": folder(),
        "Interior": interior(),
        "Shelf": shelf(),
        "BackSheet": paper(-22.0, 14.0),
        "Paper": paper(),
        "Print": print_marks(),
        "Awning": awning(),
        "Stripes": " ".join(stripe(i) for i in range(1, STRIPES, 2)),
    }
    for name, path in shapes.items():
        (assets / f"{name}.svg").write_text(svg(path))
    (target / "icon.json").write_text(json.dumps(document(tint), indent=2) + "\n")


if __name__ == "__main__":
    if len(sys.argv) != 4:
        sys.exit("usage: app-icon.py <output.icon> <light hex> <dark hex>")
    write(sys.argv[1], (sys.argv[2], sys.argv[3]))
