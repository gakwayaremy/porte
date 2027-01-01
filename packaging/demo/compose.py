# Puts the recorded screens on a desk, moves a camera between them and draws the
# pointer, clicks and captions. The screens' contents are exactly as recorded.
import re
import subprocess
import sys

from PIL import Image, ImageDraw, ImageFilter, ImageFont

out = sys.argv[1]
W, H, FPS = 1920, 1080, 30
SCENE_X, SCENE_Y = -400, -1600
MONITORS = [(0, 0), (1700, 0), (3400, 0)]
STUDIO = (1900, -860, 1200, 675)
# Where the camera looks: middle x, middle y, width, in the room's units.
CAMERAS = {
    "all": (2500, 110, 5500),
    "main": (2500, 470, 2100),
    "chat": (800, 480, 1900),
    "site": (4200, 480, 1900),
    "desk": (2500, 30, 3500),
    "remote": (2500, -10, 3100),
}

events = []
for line in open(f"{out}/marks"):
    at, kind, value, text = line.rstrip("\n").split("|")
    events.append((float(at), kind, value, text))


def started(log):
    return float(re.search(r"start: ([0-9.]+)", open(log).read()).group(1))


desk_start, studio_start = started(f"{out}/desk.log"), started(f"{out}/studio-ff.log")
first = events[0][0]
last = next(e[0] for e in events if e[1] == "end")

pointers = []
for line in open(f"{out}/pointer"):
    found = re.findall(r"x:(\d+) y:(\d+)", line)
    if len(found) == 2:
        pointers.append((float(line.split()[0]), [(int(x), int(y)) for x, y in found]))


def frames(path, w, h):
    run = subprocess.Popen(
        ["ffmpeg", "-loglevel", "error", "-i", path, "-vf", f"fps={FPS}", "-f", "rawvideo", "-pix_fmt", "rgb24", "-"],
        stdout=subprocess.PIPE)
    while True:
        data = run.stdout.read(w * h * 3)
        if len(data) < w * h * 3:
            return
        yield Image.frombuffer("RGB", (w, h), data, "raw", "RGB", 0, 1)


class Feed:
    """The frame a recording showed at a moment of the story."""

    def __init__(self, path, w, h, start):
        self.source, self.start, self.count, self.image = frames(path, w, h), start, -1, None

    def at(self, moment):
        want = int((moment - self.start) * FPS)
        while self.count < want or self.image is None:
            image = next(self.source, None)
            if image is None:
                break
            self.image, self.count = image, self.count + 1
        return self.image


def font(size, weight="Regular"):
    path = subprocess.check_output(["fc-match", "-f", "%{file}", f"Inter:style={weight}"]).decode()
    face = ImageFont.truetype(path, size)
    if path.endswith(("Variable.ttf", "Variable.ttc")) or "[" in path:
        face.set_variation_by_name(weight)
    return face


caption_font, key_font = font(40, "SemiBold"), font(34, "Bold")
title_font, line_font, small_font = font(150, "ExtraBold"), font(50, "Medium"), font(34, "Regular")


def ease(p):
    p = min(max(p, 0.0), 1.0)
    return p * p * (3 - 2 * p)


cameras = [(at, CAMERAS[value]) for at, kind, value, _ in events if kind == "camera"]


def camera(moment):
    now = cameras[0][1]
    for at, target in cameras[1:]:
        if moment < at:
            break
        p = ease((moment - at) / 1.0)
        wide = now[2] * (target[2] / now[2]) ** p
        now = (now[0] + (target[0] - now[0]) * p, now[1] + (target[1] - now[1]) * p, wide)
    return now


def paste(canvas, image, rect, view):
    """Draws the part of `image`, filling `rect` in the room, that the camera sees."""
    left, top, scale = view
    x, y = (rect[0] - left) * scale, (rect[1] - top) * scale
    w, h = rect[2] * scale, rect[3] * scale
    x0, y0, x1, y1 = max(round(x), 0), max(round(y), 0), min(round(x + w), W), min(round(y + h), H)
    if x1 <= x0 or y1 <= y0:
        return
    fx, fy = image.width / w, image.height / h
    box = (max((x0 - x) * fx, 0), max((y0 - y) * fy, 0),
           min((x1 - x) * fx, image.width), min((y1 - y) * fy, image.height))
    canvas.paste(image.resize((x1 - x0, y1 - y0), Image.BICUBIC, box=box, reducing_gap=2.0), (x0, y0))


ARROW = [(0, 0), (0, 17), (4, 13.4), (7, 20), (10, 18.6), (7.2, 12.4), (12.6, 12.4)]


def arrow(draw, x, y, size):
    points = [(x + px * size, y + py * size) for px, py in ARROW]
    draw.polygon([(px + 3, py + 4) for px, py in points], fill=(0, 0, 0, 90))
    draw.polygon(points, fill=(255, 255, 255, 255))
    draw.line(points + [points[0]], fill=(12, 12, 20, 255), width=max(round(size * 1.4), 2), joint="curve")


def pill(draw, text, face, y, alpha, fill):
    w = draw.textlength(text, font=face)
    draw.rounded_rectangle([W / 2 - w / 2 - 34, y, W / 2 + w / 2 + 34, y + 76], 38, fill=(*fill, int(235 * alpha)))
    draw.text((W / 2, y + 38), text, font=face, fill=(255, 255, 255, int(255 * alpha)), anchor="mm")


scene = Image.open(f"{out}/scene.png").convert("RGB")
icon = Image.open("/demo-icon.png").convert("RGBA").resize((220, 220), Image.LANCZOS)
desk = Feed(f"{out}/desk.mkv", 4800, 900, desk_start)
studio = Feed(f"{out}/studio.mkv", 1600, 900, studio_start)

encoder = subprocess.Popen(
    ["ffmpeg", "-loglevel", "error", "-y", "-f", "rawvideo", "-pix_fmt", "rgb24", "-s", f"{W}x{H}", "-r", str(FPS),
     "-i", "-", "-c:v", "libx264", "-preset", "slow", "-crf", "21", "-pix_fmt", "yuv420p", "-movflags", "+faststart",
     f"{out}/porte-demo.mp4"], stdin=subprocess.PIPE)

captions = []
for at, kind, _, text in events:
    if kind == "camera" and (not captions or captions[-1][1] != text):
        captions.append((at, text))
clicks = [e[0] for e in events if e[1] == "click"]
keys = [(e[0], e[2]) for e in events if e[1] == "key"]
remote_from = next(at for at, kind, value, _ in events if kind == "camera" and value == "remote")
remote_to = next(at for at, kind, _, _ in events if kind == "camera" and at > remote_from)

spot = 0
for number in range(int((last - first + 3.2) * FPS)):
    moment = first + number / FPS
    cx, cy, wide = camera(moment)
    scale = W / wide
    view = (cx - wide / 2, cy - H / scale / 2, scale)
    box = (view[0] - SCENE_X, view[1] - SCENE_Y, view[0] - SCENE_X + wide, view[1] - SCENE_Y + H / scale)
    canvas = scene.resize((W, H), Image.BICUBIC, box=box, reducing_gap=2.0)

    local = desk.at(moment)
    for i, (x, y) in enumerate(MONITORS):
        paste(canvas, local.crop((i * 1600, 0, (i + 1) * 1600, 900)), (x, y, 1600, 900), view)
    paste(canvas, studio.at(moment), STUDIO, view)

    draw = ImageDraw.Draw(canvas, "RGBA")
    while spot + 1 < len(pointers) and pointers[spot + 1][0] <= moment:
        spot += 1
    (px, py), (rx, ry) = pointers[spot][1]
    monitor = min(px // 1600, 2)
    places = [(MONITORS[monitor][0] + px - monitor * 1600, MONITORS[monitor][1] + py)]
    if remote_from + 0.6 <= moment < remote_to:
        places.append((STUDIO[0] + rx * STUDIO[2] / 1600, STUDIO[1] + ry * STUDIO[3] / 900))
    size = max(2.6 * scale, 1.5)
    for wx, wy in places:
        x, y = (wx - view[0]) * scale, (wy - view[1]) * scale
        for at in clicks:
            age = (moment - at) / 0.55
            if 0 <= age < 1:
                r = (12 + 58 * ease(age)) * max(scale, 0.6)
                draw.ellipse([x - r, y - r, x + r, y + r], outline=(255, 190, 70, int(255 * (1 - age))), width=7)
        arrow(draw, x, y, size)

    for at, text in keys:
        age = moment - at
        if 0 <= age < 1.5:
            pill(draw, text, key_font, 856, min(1, age / 0.15, (1.5 - age) / 0.3), (232, 100, 60))

    shown = [c for c in captions if c[0] <= moment]
    if shown and moment < last:
        at, text = shown[-1]
        rise = ease((moment - at) / 0.35)
        pill(draw, text, caption_font, 962 + int(22 * (1 - rise)), rise, (17, 20, 34))

    if moment >= last:
        p = ease((moment - last) / 0.7)
        card = Image.new("RGB", (W, H), (20, 23, 40))
        pen = ImageDraw.Draw(card)
        card.paste(icon, (W // 2 - 110, 150), icon)
        pen.text((W / 2, 500), "Porte", font=title_font, fill="white", anchor="mm")
        pen.text((W / 2, 660), "See the screen you're reaching for.", font=line_font, fill=(235, 238, 250), anchor="mm")
        pen.text((W / 2, 790), "Free and open source. Mac, Linux, Windows preview.", font=small_font, fill=(160, 168, 200), anchor="mm")
        pen.text((W / 2, 850), "gakwayaremy.github.io/porte", font=small_font, fill=(122, 154, 255), anchor="mm")
        canvas = Image.blend(canvas.convert("RGB"), card, p)

    canvas = canvas.convert("RGB")
    if number == int(4.6 * FPS):
        canvas.save(f"{out}/porte.png", optimize=True)
    encoder.stdin.write(canvas.tobytes())

encoder.stdin.close()
if encoder.wait() != 0:
    sys.exit("encoding failed")
