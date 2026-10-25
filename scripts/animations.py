#!/usr/bin/env python3
import json
import os
import subprocess
import tempfile

W, H, FPS, END = 320, 180, 60, 150
CX, CY = W / 2, H / 2
ROOT = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(ROOT, "animations")
SWIFT = os.path.join(ROOT, "..", "TablyKit/Sources/TablyResource/TablyResourceAnimation.swift")
PREVIEW = os.path.join(ROOT, "animations-preview.html")
SYMBOL_SOURCE = os.path.join(ROOT, "symbols.swift")
SYMBOL_MAP = os.path.join(ROOT, "symbols-map.json")

# EASE is a fluid ease-in-out with a soft landing; SNAP leaves quickly; FALL accelerates like gravity.
EASE = ((0.2, 1.0), (0.4, 0.0))
SNAP = ((0.1, 1.0), (0.6, 0.0))
FALL = ((0.9, 0.7), (0.6, 0.0))
KAPPA = 0.5523

PALETTE = {
    "olive": (0x5F, 0x7A, 0x2E), "mustard": (0xB8, 0x84, 0x1C), "rust": (0xA6, 0x3D, 0x2C),
    "orange": (0xC2, 0x60, 0x2A), "teal": (0x2A, 0x70, 0x69), "denim": (0x3D, 0x5F, 0x86),
    "plum": (0x74, 0x41, 0x5F), "brown": (0x7E, 0x55, 0x36), "tint": (0xC2, 0x60, 0x2A),
    "ink": (0x1C, 0x1C, 0x1E), "paper": (0xFF, 0xFF, 0xFF), "cream": (0xF0, 0xE6, 0xD2),
}

GLYPHS = {}
MISSING = set()


# --- SF Symbol outlines ---------------------------------------------------------------------


def symbols_binary():
    binary = os.path.join(tempfile.gettempdir(), "tably-symbols")
    if not os.path.exists(binary) or os.path.getmtime(binary) < os.path.getmtime(SYMBOL_SOURCE):
        subprocess.run(["swiftc", "-O", "-o", binary, SYMBOL_SOURCE], check=True)
    return binary


def load_glyphs(weight, names):
    with tempfile.NamedTemporaryFile(suffix=".json") as handle:
        subprocess.run([symbols_binary(), weight, SYMBOL_MAP, handle.name, *sorted(names)], check=True)
        with open(handle.name) as output:
            GLYPHS.setdefault(weight, {}).update(json.load(output))


def scaled_path(part, factor):
    def points(values):
        return [[round(x * factor, 2), round(y * factor, 2)] for x, y in values]
    return {"c": part["c"], "v": points(part["v"]), "i": points(part["i"]), "o": points(part["o"])}


def symbol(name, color, height, weight="Semibold", opacity=100, position=(0, 0), rotation=0, flip=False):
    glyph = GLYPHS.get(weight, {}).get(name)
    if glyph is None:
        MISSING.add((weight, name))
        return group([], name)
    factor = height / glyph["h"]
    shapes = [{"ty": "sh", "d": 1, "ks": const(scaled_path(part, factor))} for part in glyph["paths"]]
    scale = const([-100 if flip else 100, 100])
    return group(shapes + [fill(color, opacity), transform(position, scale=scale, rotation=const(rotation))], name)


# --- Lottie primitives ----------------------------------------------------------------------


def rgb(name):
    r, g, b = PALETTE[name]
    return [r / 255, g / 255, b / 255, 1]


def const(value):
    return {"a": 0, "k": value}


def anim(frames, ease=EASE):
    keys = []
    for index, frame in enumerate(frames):
        time, value = frame[0], frame[1]
        segment = frame[2] if len(frame) > 2 else ease
        values = value if isinstance(value, list) else [value]
        key = {"t": round(time), "s": values}
        if index < len(frames) - 1:
            key["i"] = {"x": [segment[0][0]] * len(values), "y": [segment[0][1]] * len(values)}
            key["o"] = {"x": [segment[1][0]] * len(values), "y": [segment[1][1]] * len(values)}
        keys.append(key)
    return {"a": 1, "k": keys}


def move(frames, ease=EASE):
    return anim([(frame[0], [frame[1][0], frame[1][1], 0], *frame[2:]) for frame in frames], ease)


def fill(color, opacity=100):
    return {"ty": "fl", "c": const(rgb(color)), "o": const(opacity), "r": 1}


def transform(position=(0, 0), scale=None, rotation=None, opacity=None, anchor=(0, 0)):
    return {
        "ty": "tr", "p": position if isinstance(position, dict) else const(list(position)),
        "a": const(list(anchor)), "s": scale if scale is not None else const([100, 100]),
        "r": rotation if rotation is not None else const(0),
        "o": opacity if opacity is not None else const(100),
    }


def rect(size, radius=0, position=(0, 0)):
    return {"ty": "rc", "d": 1, "s": const(list(size)), "p": const(list(position)), "r": const(radius)}


def ellipse(diameter, position=(0, 0)):
    return {"ty": "el", "d": 1, "s": const([diameter, diameter]), "p": const(list(position))}


def group(items, name="group"):
    return {"ty": "gr", "nm": name, "it": items}


def box_path(x0, y0, x1, y1):
    return {"c": True, "v": [[x0, y0], [x1, y0], [x1, y1], [x0, y1]], "i": [[0, 0]] * 4, "o": [[0, 0]] * 4}


def pocket_path(width, height, radius, lip, dip):
    w, h, k = width / 2, height / 2, KAPPA
    vertices = [
        ((-w, -h + lip), (0, 0), (0, -lip * k)), ((-w + lip, -h), (-lip * k, 0), (0, 0)),
        ((-dip, -h), (0, 0), (0, dip * k)), ((0, -h + dip), (-dip * k, 0), (dip * k, 0)), ((dip, -h), (0, dip * k), (0, 0)),
        ((w - lip, -h), (0, 0), (lip * k, 0)), ((w, -h + lip), (0, -lip * k), (0, 0)),
        ((w, h - radius), (0, 0), (0, radius * k)), ((w - radius, h), (radius * k, 0), (0, 0)),
        ((-w + radius, h), (0, 0), (-radius * k, 0)), ((-w, h - radius), (0, radius * k), (0, 0)),
    ]
    path = {"c": True, "v": [list(v) for v, _, _ in vertices], "i": [list(i) for _, i, _ in vertices], "o": [list(o) for _, _, o in vertices]}
    return {"ty": "sh", "d": 1, "ks": const(path)}


def wipe(delay, length, size, direction="right", ease=EASE):
    w, h = size[0] / 2 + 2, size[1] / 2 + 2
    full = box_path(-w, -h, w, h)
    start = {
        "right": box_path(-w, -h, -w, h), "left": box_path(w, -h, w, h),
        "up": box_path(-w, h, w, h), "down": box_path(-w, -h, w, -h),
    }[direction]
    path = {"a": 1, "k": [
        {"t": delay, "s": [start], "i": {"x": [ease[0][0]], "y": [ease[0][1]]}, "o": {"x": [ease[1][0]], "y": [ease[1][1]]}},
        {"t": delay + length, "s": [full]},
    ]}
    return {"inv": False, "mode": "a", "pt": path, "o": const(100), "x": const(0), "nm": "wipe"}


def layer(name, shapes, position=(CX, CY), scale=None, rotation=None, opacity=None, anchor=(0, 0), mask=None):
    item = {
        "ddd": 0, "ind": 1, "ty": 4, "nm": name, "sr": 1, "ao": 0, "ip": 0, "op": END, "st": 0, "bm": 0,
        "ks": {
            "o": opacity if opacity is not None else const(100),
            "r": rotation if rotation is not None else const(0),
            "p": position if isinstance(position, dict) else const([position[0], position[1], 0]),
            "a": const([anchor[0], anchor[1], 0]),
            "s": scale if scale is not None else const([100, 100, 100]),
        },
        "shapes": shapes,
    }
    if mask is not None:
        item["hasMask"] = True
        item["masksProperties"] = [mask]
    return item


def animation(name, layers):
    layers = list(reversed(layers))
    for index, item in enumerate(layers):
        item["ind"] = index + 1
    return {"v": "5.9.0", "fr": FPS, "ip": 0, "op": END, "w": W, "h": H, "nm": name, "ddd": 0, "assets": [], "layers": layers}


# --- Motion language --------------------------------------------------------------------------


def appear(delay, length=28, overshoot=104, start=60):
    peak = delay + round(length * 0.65)
    return anim([(delay, [start, start, 100]), (peak, [overshoot, overshoot, 100]), (delay + length, [100, 100, 100])])


def fade(delay, length=14):
    return anim([(delay, 0), (delay + length, 100)])


def wave(start, values, step, end=END):
    frames = [(start + index * step, value) for index, value in enumerate(values)]
    if frames[-1][0] < end:
        frames.append((end, values[0]))
    return frames


def breathe(start=0, amount=3, step=37, until=END):
    frames = wave(start, [100, 100 + amount], step, until)
    return anim([(time, [value, value, 100]) for time, value in frames])


def float_y(x, y, amount, start=0, step=37, until=END):
    return move([(time, (x, y + offset)) for time, offset in wave(start, [0, -amount], step, until)])


def settle(delay, angles, step=14):
    return anim([(delay + index * step, angle) for index, angle in enumerate(angles + [0])])


def icon(name, color, height, position, delay=None, weight="Semibold", alpha=100, flip=False, **keys):
    if delay is not None:
        keys.setdefault("scale", appear(delay))
        keys.setdefault("opacity", fade(delay))
    return layer(color, [symbol(name, color, height, weight, alpha, flip=flip)], position=position, **keys)


def bar(color, center, ratio, delay, width=120, height=12, length=40, track="ink"):
    x, y = center
    track_layer = layer(track, [group([rect((width, height), height / 2), fill(track, 12), transform()])], position=(x, y))
    grow = anim([(delay, [0, 100]), (delay + length, [ratio * 100, 100])])
    fill_layer = layer(color, [group([rect((width, height), height / 2, (width / 2, 0)), fill(color), transform(scale=grow)])], position=(x - width / 2, y))
    return [track_layer, fill_layer]


def dot(color, diameter, opacity=100):
    return group([ellipse(diameter), fill(color, opacity), transform()])


# --- Animations ------------------------------------------------------------------------------


def done():
    check = icon("checkmark.circle.fill", "olive", 96, (160, 90), delay=0)
    check["ks"]["s"] = appear(0, 34, overshoot=110, start=40)
    layers = []
    for index, (name, dx, dy) in enumerate([("tint", -94, -46), ("mustard", 98, -40), ("mustard", -90, 50), ("tint", 96, 54)]):
        delay = 24 + index * 4
        path = move([(delay, (160 + dx * 0.4, 90 + dy * 0.4)), (delay + 36, (160 + dx, 90 + dy))])
        layers.append(layer(name, [dot(name, 12)], position=path, scale=appear(delay, 16, overshoot=120, start=0),
                            opacity=anim([(delay, 100), (delay + 40, 100), (delay + 60, 0)])))
    sparks = [icon("sparkles", "mustard", 44, (90, 54), delay=30), icon("sparkles", "mustard", 44, (232, 60), delay=42, flip=True)]
    for index, spark in enumerate(sparks):
        spark["ks"]["s"] = appear(30 + index * 12, 26, overshoot=120, start=40)
    return [check] + layers + sparks


def editor():
    pencil = icon("square.and.pencil", "tint", 84, (124, 90), delay=0)
    folder = icon("folder.fill", "olive", 44, (232, 66), delay=26)
    folder["ks"]["s"] = appear(26, overshoot=110, start=40)
    tag = icon("tag.fill", "mustard", 40, (236, 124), delay=44, rotation=settle(44, [-12, 5]))
    tag["ks"]["s"] = appear(44, overshoot=112, start=40)
    return [pencil, folder, tag]


def launch():
    card = icon("app.fill", "tint", 84, float_y(150, 92, 5, step=75), scale=breathe(0, 3, step=75))
    star = icon("star.fill", "mustard", 36, move([(0, (204, 120)), (75, (220, 42)), (END, (204, 120))]),
                rotation=anim([(0, -14), (75, 10), (END, -14)]))
    spark_right = icon("sparkles", "ink", 36, (250, 60), alpha=45, scale=breathe(0, -20, step=75),
                       opacity=anim([(0, 0), (30, 100), (90, 100), (120, 0), (END, 0)]))
    spark_left = icon("sparkles", "ink", 26, (70, 126), alpha=45, scale=breathe(0, -20, step=75),
                      opacity=anim([(0, 100), (40, 100), (70, 0), (110, 0), (END, 100)]))
    paper = icon("newspaper.fill", "paper", 38, float_y(150, 92, 5, step=75), scale=breathe(0, 3, step=75))
    return [spark_left, star, card, paper, spark_right]

def privacy():
    shield = icon("lock.shield.fill", "tint", 88, (130, 90), delay=0)
    shield["ks"]["s"] = appear(0, 32, overshoot=106, start=50)
    face = icon("faceid", "ink", 46, (236, 90), alpha=55, scale=breathe(70, 4, step=40),
                opacity=anim([(36, 0), (48, 100), (100, 100), (112, 55), (124, 100)]))
    return [shield, face]


def conversation():
    left = icon("bubble.left.fill", "tint", 72, float_y(118, 84, 4, start=40, step=60), delay=0)
    left["ks"]["s"] = appear(0, 30, overshoot=108, start=40)
    right = icon("bubble.right.fill", "denim", 58, float_y(214, 104, 4, start=60, step=60), delay=18)
    right["ks"]["s"] = appear(18, 30, overshoot=110, start=40)
    dots = icon("ellipsis", "paper", 10, (118, 78), alpha=100,
                opacity=anim([(30, 0), (44, 100), (100, 100), (112, 40), (124, 100)]))
    return [left, right, dots]


def posts():
    page = icon("doc.text.fill", "tint", 84, float_y(150, 90, 4, start=40, step=60), delay=0)
    page["ks"]["s"] = appear(0, 30, overshoot=106, start=50)
    spark = icon("sparkles", "mustard", 36, (222, 52), delay=30)
    spark["ks"]["s"] = appear(30, 26, overshoot=120, start=40)
    pencil = icon("pencil", "ink", 32, (92, 128), delay=44, alpha=55, rotation=settle(44, [-10, 4]))
    return [page, spark, pencil]


def account():
    person = icon("person.crop.circle.fill", "tint", 88, float_y(140, 90, 4, start=40, step=60), delay=0)
    person["ks"]["s"] = appear(0, 32, overshoot=106, start=50)
    vote = icon("arrow.up.circle.fill", "olive", 40, (232, 56), delay=26)
    vote["ks"]["s"] = appear(26, overshoot=114, start=40)
    reply = icon("bubble.left.fill", "denim", 40, (238, 124), delay=40)
    reply["ks"]["s"] = appear(40, overshoot=112, start=40)
    pencil = icon("pencil", "ink", 30, (64, 128), delay=54, alpha=55, rotation=settle(54, [-10, 4]))
    return [person, vote, reply, pencil]


def voices():
    phones = icon("headphones", "tint", 84, float_y(136, 90, 4, start=40, step=60), delay=0)
    phones["ks"]["s"] = appear(0, 32, overshoot=106, start=50)
    wave = icon("waveform", "olive", 44, (238, 60), delay=26, scale=breathe(60, 6, step=30))
    wave["ks"]["s"] = appear(26, overshoot=114, start=40)
    quote = icon("quote.bubble.fill", "denim", 38, (242, 126), delay=40)
    quote["ks"]["s"] = appear(40, overshoot=112, start=40)
    spark = icon("sparkles", "ink", 28, (60, 128), delay=54, alpha=55)
    spark["ks"]["s"] = appear(54, overshoot=118, start=40)
    return [phones, wave, quote, spark]


def tabcoins():
    up = icon("arrowtriangle.up.circle.fill", "tint", 84, float_y(132, 88, 4, start=60, step=60), delay=0)
    up["ks"]["s"] = appear(0, 32, overshoot=108, start=50)
    down = icon("arrowtriangle.down.circle.fill", "ink", 34, (236, 128), delay=34, alpha=35)
    down["ks"]["s"] = appear(34, overshoot=112, start=40)
    layers = [up, down]
    for index, x in enumerate([212, 240, 268]):
        delay = 22 + index * 10
        coin = icon("circle.fill", "mustard", 22, move([(delay, (x, 74)), (delay + 26, (x, 56 - index * 8))]),
                    opacity=anim([(delay, 0), (delay + 10, 100)]))
        coin["ks"]["s"] = appear(delay, 20, overshoot=120, start=30)
        layers.append(coin)
    spark = icon("sparkles", "mustard", 28, (70, 52), delay=60)
    spark["ks"]["s"] = appear(60, overshoot=120, start=40)
    return layers + [spark]


def tabcash():
    spent = anim([(0, 0), (10, 100), (50, 100), (64, 40)])
    first = icon("circle.fill", "mustard", 34, (78, 76), opacity=spent)
    first["ks"]["s"] = appear(0, 24, overshoot=112, start=40)
    second = icon("circle.fill", "mustard", 34, (96, 108), opacity=anim([(6, 0), (16, 100), (50, 100), (64, 40)]))
    second["ks"]["s"] = appear(6, 24, overshoot=112, start=40)
    arrow = icon("arrow.right", "ink", 30, move([(24, (140, 92)), (50, (160, 92))]), alpha=40,
                 opacity=anim([(24, 0), (38, 100)]))
    gift = icon("gift.fill", "tint", 80, float_y(236, 90, 4, start=96, step=60), delay=56)
    gift["ks"]["s"] = appear(56, 32, overshoot=112, start=40)
    spark = icon("sparkles", "mustard", 30, (284, 46), delay=80)
    spark["ks"]["s"] = appear(80, overshoot=120, start=40)
    return [first, second, arrow, gift, spark]


def offline():
    cloud = icon("icloud.fill", "denim", 84, float_y(142, 90, 4, start=40, step=60), delay=0)
    cloud["ks"]["s"] = appear(0, 30, overshoot=106, start=50)
    wifi = icon("wifi.slash", "ink", 40, (240, 116), delay=28, alpha=55)
    wifi["ks"]["s"] = appear(28, overshoot=114, start=40)
    return [cloud, wifi]


def trouble():
    sign = icon("exclamationmark.triangle.fill", "mustard", 80, (138, 88), delay=0,
                rotation=settle(10, [-6, 4, -2]))
    sign["ks"]["s"] = appear(0, 30, overshoot=110, start=50)
    retry = icon("arrow.clockwise", "tint", 40, (240, 112), delay=34,
                 rotation=anim([(40, 0), (100, 360)]))
    retry["ks"]["s"] = appear(34, overshoot=114, start=40)
    return [sign, retry]


def block():
    hand = icon("hand.raised.fill", "tint", 84, (130, 90), delay=0)
    hand["ks"]["s"] = appear(0, 30, overshoot=110, start=50)
    person = icon("person.crop.circle.badge.xmark", "ink", 44, (240, 70), delay=26, alpha=55)
    person["ks"]["s"] = appear(26, overshoot=112, start=40)
    hidden = icon("eye.slash.fill", "denim", 34, (244, 128), delay=42)
    hidden["ks"]["s"] = appear(42, overshoot=114, start=40)
    return [hand, person, hidden]


def search():
    glass = icon("magnifyingglass", "tint", 84, float_y(132, 90, 4, start=40, step=60), delay=0,
                 rotation=settle(10, [-8, 4]))
    glass["ks"]["s"] = appear(0, 32, overshoot=106, start=50)
    paper = icon("newspaper.fill", "denim", 42, (236, 64), delay=26)
    paper["ks"]["s"] = appear(26, overshoot=112, start=40)
    person = icon("person.fill", "olive", 36, (240, 126), delay=40)
    person["ks"]["s"] = appear(40, overshoot=114, start=40)
    spark = icon("sparkles", "mustard", 28, (62, 52), delay=54)
    spark["ks"]["s"] = appear(54, overshoot=120, start=40)
    return [glass, paper, person, spark]


def pro():
    crown = icon("crown.fill", "mustard", 84, float_y(140, 90, 4, start=40, step=60), delay=0,
                 rotation=settle(10, [-6, 3]))
    crown["ks"]["s"] = appear(0, 32, overshoot=108, start=50)
    saved = icon("bookmark.fill", "tint", 40, (240, 62), delay=26)
    saved["ks"]["s"] = appear(26, overshoot=114, start=40)
    cloud = icon("icloud.fill", "denim", 40, (244, 126), delay=40)
    cloud["ks"]["s"] = appear(40, overshoot=112, start=40)
    spark = icon("sparkles", "mustard", 30, (60, 52), delay=54)
    spark["ks"]["s"] = appear(54, overshoot=120, start=40)
    return [crown, saved, cloud, spark]


ANIMATIONS = {
    "account": account,
    "block": block,
    "conversation": conversation,
    "posts": posts,
    "done": done,
    "editor": editor,
    "launch": launch,
    "offline": offline,
    "privacy": privacy,
    "pro": pro,
    "search": search,
    "tabcash": tabcash,
    "tabcoins": tabcoins,
    "trouble": trouble,
    "voices": voices,
}


# --- Output ----------------------------------------------------------------------------------


def build_all():
    documents = {name: animation(name, build()) for name, build in ANIMATIONS.items()}
    while MISSING:
        by_weight = {}
        for weight, name in MISSING:
            by_weight.setdefault(weight, set()).add(name)
        MISSING.clear()
        for weight, names in by_weight.items():
            load_glyphs(weight, names)
        documents = {name: animation(name, build()) for name, build in ANIMATIONS.items()}
    return documents


def write_swift(texts):
    lines = ["import Foundation", "", "public enum TablyResourceAnimation {",
             "    public static func json(named name: String) -> String? {", "        switch name {"]
    for name, text in texts.items():
        lines += [f'        case "{name}":', f'            #"{text}"#']
    lines += ["        default: nil", "        }", "    }", "}", ""]
    with open(SWIFT, "w") as handle:
        handle.write("\n".join(lines))


def write_preview(texts):
    cards = "\n".join(f'<figure><div class="stage" data-name="{name}"></div><figcaption>{name}</figcaption></figure>' for name in texts)
    data = json.dumps(texts, separators=(",", ":")).replace("</", "<\\/")
    page = f"""<!doctype html>
<html lang="en">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>Tably animations</title>
<style>
  :root {{ --bg: #F5F1EA; --fg: #1C1C1E; --card: #FFFFFF; }}
  body.dark {{ --bg: #1C1C1E; --fg: #F5F1EA; --card: #2C2C2E; }}
  body {{ margin: 0; padding: 24px; background: var(--bg); color: var(--fg); font: 14px -apple-system, system-ui, sans-serif; }}
  header {{ display: flex; gap: 16px; align-items: center; margin-bottom: 20px; }}
  button {{ font: inherit; padding: 6px 12px; border-radius: 8px; border: 1px solid currentColor; background: transparent; color: inherit; }}
  main {{ display: grid; grid-template-columns: repeat(auto-fill, minmax(260px, 1fr)); gap: 20px; }}
  figure {{ margin: 0; }}
  .stage {{ aspect-ratio: 16 / 9; background: var(--card); border-radius: 16px; overflow: hidden; }}
  figcaption {{ margin-top: 8px; font-family: ui-monospace, monospace; }}
</style>
</head>
<body>
<header><strong>Tably animations</strong><button id="theme">Dark</button><button id="restart">Restart</button></header>
<main>
{cards}
</main>
<script src="https://cdnjs.cloudflare.com/ajax/libs/lottie-web/5.12.2/lottie.min.js"></script>
<script>
const animations = {data};
const ink = {{ light: [0.11, 0.11, 0.12, 1], dark: [0.96, 0.95, 0.92, 1] }};
let players = [];
function recolor(items, color) {{
  items.forEach((item) => {{
    if (item.ty === "fl" || item.ty === "st") item.c.k = color;
    if (item.it) recolor(item.it, color);
  }});
}}
function load() {{
  players.forEach((player) => player.destroy());
  players = [];
  const theme = document.body.classList.contains("dark") ? "dark" : "light";
  document.querySelectorAll(".stage").forEach((stage) => {{
    const data = JSON.parse(animations[stage.dataset.name]);
    data.layers.filter((item) => item.nm === "ink").forEach((item) => recolor(item.shapes, ink[theme]));
    players.push(lottie.loadAnimation({{ container: stage, renderer: "svg", loop: true, autoplay: true, animationData: data }}));
  }});
}}
load();
document.getElementById("theme").addEventListener("click", () => {{ document.body.classList.toggle("dark"); load(); }});
document.getElementById("restart").addEventListener("click", () => players.forEach((player) => player.goToAndPlay(0, true)));
</script>
</body>
</html>
"""
    with open(PREVIEW, "w") as handle:
        handle.write(page)


if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True)
    texts = {}
    for name, document in build_all().items():
        text = json.dumps(document, separators=(",", ":"))
        with open(os.path.join(OUT, name + ".json"), "w") as handle:
            handle.write(text + "\n")
        texts[name] = text
    write_swift(texts)
    write_preview(texts)
    print(f"{len(ANIMATIONS)} animations written to {os.path.abspath(OUT)}, {os.path.abspath(SWIFT)} and {os.path.abspath(PREVIEW)}")
