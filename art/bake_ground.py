"""Bake twelve ground albedos from the same authored routes used by the field.

Run with Python 3, NumPy and ImageMagick from any directory.
"""

from pathlib import Path
import sys
import json
import os
import subprocess as sp
import numpy as np

os.chdir(Path(__file__).resolve().parents[1])


def mag(*arguments, **options):
    return sp.run(["magick", *map(str, arguments)], check=True, **options)


files = [f"assets/tile-{i}.jpg" for i in range(8)]
files += [
    f"art/materials/{name}.jpg"
    for name in ("salt-verge", "forest-floor", "kiln-earth", "alpine-scree")
]
files.append("assets/paint-shelf.jpg")
maps = [
    np.frombuffer(
        mag(f, "-resize", "512x512!", "-depth", "8", "rgb:-", stdout=sp.PIPE).stdout,
        np.uint8,
    ).reshape(512, 512, 3)
    for f in files
]
routes = json.loads(Path("assets/routes.json").read_text())
scenes = [
    json.loads(Path(f"assets/scenes/site{i}.json").read_text())["root"]["children"]
    for i in range(8)
]


def smooth_path(points):
    # Cut the corners of natural banks. The survey court retains its engineered alignments.
    result = [points[0]]
    for a, b in zip(points, points[1:]):
        result.extend([(a * 0.75 + b * 0.25), (a * 0.25 + b * 0.75)])
    return [*result, points[-1]]


def distance_to_routes(region, x, z):
    nearest = np.full_like(x, 99.0)
    for index, path in enumerate(routes[region]["roads"]):
        pts = np.asarray(path, dtype=np.float32)
        if region not in (5, 7):
            pts = smooth_path(pts)
        for a, b in zip(pts, pts[1:]):
            dx, dz = b - a
            along = np.clip(
                ((x - a[0]) * dx + (z - a[1]) * dz) / (dx * dx + dz * dz), 0, 1
            )
            d = np.hypot(x - a[0] - along * dx, z - a[1] - along * dz)
            nearest = np.minimum(nearest, d * (1.30 if index else 1.0))
    return nearest


def soft(t):
    t = np.clip(t, 0, 1)
    return t * t * (3 - 2 * t)


def mix(a, b, w):
    return a + (b - a) * np.asarray(w)[..., None]


def tex(i, x, z, unit, angle=0):
    c, s = np.cos(angle), np.sin(angle)
    u, v = (x * c + z * s) / unit, (z * c - x * s) / unit

    def coord(t):
        return (
            (511 * np.abs(t - 2 * np.floor((t + 1) / 2))).astype("int32").clip(0, 511)
        )

    return maps[i][coord(v), coord(u)].astype("float32")


def field(x, z):
    return (
        0.49 * np.sin(0.81 * x + 0.67 * z)
        + 0.32 * np.cos(1.5 * z - 0.62 * x)
        + 0.22 * np.sin(2.35 * x + 1.54 * z)
        + 0.13 * np.cos(4.88 * z - 3.64 * x)
    )


def stamp(i, x, z, unit):
    f = field(x * 0.43, z * 0.54)
    return mix(
        tex(i, x, z, unit, 0.17),
        tex(i, x + 1.5, z - 2, unit * 1.11, -1.09),
        soft(0.5 + f),
    )


chosen = sys.argv[1:]
for id in ([int(n) for n in chosen if n != "ridges"] if chosen else range(12)):
    rows = []
    W, H = 3072, 1920
    for y in range(0, H, 64):
        x, z = np.meshgrid(
            np.linspace(-14, 14, W, dtype="float32"),
            -9 + 17 * np.arange(y, min(y + 64, H), dtype="float32") / (H - 1),
        )
        n = field(x, z)
        fine = field(x * 1.9, z * 1.9)
        if id < 8:
            road = stamp(0, x, z, 3.25)
            base = stamp([8, 4, 9, 10, 6, 11, 11, 2][id], x, z, 3.8)
            d = distance_to_routes(id, x, z)
            # In the open country the tread wanders between clumps. The
            # fixed road control points still locate each crossing and gate.
            if id in (1, 2, 4, 6):
                d = distance_to_routes(id, x, z + 0.18*np.sin(1.28*x + id) + 0.09*np.sin(2.9*x))
            if id in (0, 3, 5):
                margin = stamp([8, 10, 11][[0, 3, 5].index(id)], x, z, 3.45)
                apron = soft((z + 3) / 3 + 0.31 * n)
                base = mix(
                    base,
                    stamp(1 if id != 3 else 8, x, z, 4.57),
                    soft((z - 2.15) * 0.32 + 0.28 * n) * 0.63,
                )
                base = mix(base, margin, soft((3.24 - d + n * 0.54) * 0.43) * 0.75)
                # Use actual stone faces and their joints to break up the edge.
                high = (road.mean(2) - 112) / 72
                coverage = soft(
                    (1.86 - d + 0.59 * n + 0.33 * fine + 0.36 * high) * 0.72
                )
                base = mix(base, road, coverage * (0.79 + 0.15 * apron))
            elif id == 1:
                wash = soft((z - 1.9) * 0.31 + 0.19 * n)
                base = mix(
                    base, stamp(8, x, z, 4.5), soft(0.49 - 0.18 * z + 0.57 * n) * 0.84
                )
                base = mix(
                    base, stamp(11, x, z, 4.0), soft(0.12 - 0.19 * z + 0.38 * n) * 0.58
                )
                base = mix(base, stamp(4, x, z, 5.5), soft(1.42 - d + 0.43 * n) * 0.67)
                rear = -7.99 - 1.30 * np.sin(x * 0.37)
                damp = np.maximum(wash, soft((rear - z + 2.04) * 0.48))
                base *= 1 - damp[..., None] * 0.27
            elif id == 2:
                base = mix(
                    base,
                    stamp(1, x, z, 3.39),
                    soft(0.31 + 0.28 * (d - 0.5) + 0.40 * n) * 0.83,
                )
                base = mix(
                    base,
                    stamp(10, x, z, 4.41) * [0.66, 0.66, 0.61],
                    soft((1.58 - d + 0.43 * n + 0.21 * fine) * 0.75) * 0.83,
                )
                creek = 0.69 + 0.44 * x + 0.16 * np.sin(1.2 * x)
                wet = (
                    soft((0.65 - np.abs(z - creek)) / 0.60)
                    * soft((x + 4.33) * 1.4)
                    * soft((3.7 - x) * 1.65)
                )
                base = mix(base, stamp(11, x, z, 2.45) * [0.64, 0.68, 0.59], wet * 0.81)
            elif id == 4:
                base = mix(base, stamp(9, x, z, 4.63), soft(0.44 + 0.57 * n) * 0.39)
                base = mix(
                    base,
                    stamp(10, x, z, 4.77),
                    soft((1.42 - d + 0.45 * n + 0.29 * fine) * 0.76) * 0.87,
                )
                lip = 5.33 + .68*np.sin(x*.38) + .19*np.sin(x*.94+.4)
                waterline = lip + (.49 + .14*np.cos(x*.37))/1.16
                damp = soft((z - waterline + 1.0 + .18*n)*1.35)
                base = mix(base, stamp(8, x, z, 2.74)*[.63,.70,.60], damp)
                base *= 1 - .16*soft((z-waterline+.36)*2.5)[...,None]
            elif id == 6:
                base = mix(
                    base,
                    stamp(8, x, z, 3.66),
                    soft((1.33 - d + 0.63 * n) * 0.49) * 0.81,
                )
            elif id == 7:
                base = mix(
                    stamp(11, x, z, 3.0) * [0.79, 0.75, 0.70],
                    base,
                    soft((1.7 - d + 0.28 * n) * 0.71),
                )
            # Damp weathering where cargo, plants and buildings meet the street.
            for obj in scenes[id]:
                conf = obj["components"][0]["values"]
                name = obj.get("children", [{"instance": "structure"}])[0]["instance"]
                radius = (
                    1.75
                    if name
                    in (
                        "beacon",
                        "drivehouse",
                        "loading",
                        "market",
                        "furnace_bank",
                        "house",
                    )
                    else 0.77
                )
                dx, dz = x - conf.get("x", 0), z - conf.get("z", 0)
                base *= (
                    1
                    - (
                        0.16
                        * np.exp(-((dx / radius) ** 2 + (dz / (radius * 0.67)) ** 2))
                    )[..., None]
                )
            # A quieter shared pigment range ties stone, sand and verge
            # together while the light, worn center stays legible at play scale.
            cool = np.array([(45,68,69),(47,74,77),(39,62,54),(78,58,59),
                             (57,69,56),(58,62,78),(51,64,77),(53,61,68)])[id]
            warm = np.array([(206,186,150),(217,202,166),(176,161,107),(220,171,124),
                             (210,187,123),(196,178,158),(188,177,160),(191,153,110)])[id]
            pigment = soft((base.mean(2) - 27) / 170)
            base = mix(base, cool + pigment[...,None]*(warm-cool), 0.49)
            tread = soft((1.18-d+0.21*n)*1.04)
            base += (8.5*tread - 6.0*(1-tread))[...,None]
            base *= 0.97 + 0.032 * n[..., None]
        else:
            k = [2, 10, 7, 11][id - 8]
            base = tex(k, x, z, 4.91)
            footing = soft((np.abs(x) - 3.0) * 0.31 + (-z - 1.5) * 0.32 + 0.17 * n)
            base = mix(base, stamp(8 if id != 11 else 9, x, z, 3.71), footing * 0.26)
            base *= 0.93 + 0.04 * n[..., None]
        rows.append(np.clip(base, 0, 255).astype("uint8"))
    mag(
        "-size",
        f"{W}x{H}",
        "-depth",
        "8",
        "rgb:-",
        "-blur", "0x1.55",
        "-quality",
        "88",
        f"assets/ground-{id}.jpg",
        input=np.concatenate(rows).tobytes(),
    )


# Slope-space albedos run from the foot to the skyline of the real lofted
# ridge. Breaks in the meadow strips follow the drainage folds on the slope.
if not chosen or "ridges" in chosen:
    x, h = np.meshgrid(np.linspace(-38, 38, 1536, dtype="float32"),
                       np.linspace(0, 11, 384, dtype="float32"))
    grain = field(x * .72, h * 1.14)
    crag = mix(stamp(11, x, h, 5.6), tex(12, x, h + .43*np.sin(x*.7), 5.4), .62)
    scrub = stamp(1, x, h, 3.7)
    for region in range(8):
        ridge = h + .95*np.sin(x*.38 + region) + .55*grain
        fell = mix(crag * [.69,.74,.71], scrub * [.66,.73,.59],
                   soft(1.27 - .105*ridge + .65*grain))
        if region in (0, 1, 5, 6, 7):
            seams = soft(.34 + .54*np.cos(ridge*2.87 + .29*x) + .33*grain)
            fell = mix(fell, crag * [1.03,1.01,.94], seams*.54)
        elif region == 4:
            contour = h*.53 + .26*np.sin(x*.45) + .09*grain
            lengths = np.floor((x + 1.7*np.sin(h*.31) + 40)/5.8)
            strip = np.sin(np.floor(contour)*2.57 + lengths*4.1)
            tilth = mix(scrub * [.86,.94,.65], stamp(6,x,h,4.9)*[1.12,1.02,.77],
                        soft(.49 + .54*strip + .16*grain))
            hedge = soft((.17 - np.abs(contour - np.round(contour)))*6.2)
            tilth = mix(tilth, scrub*[.44,.55,.38], hedge*.73)
            fell = mix(fell, tilth, soft((8.8-ridge)*.41 + .36*grain))
        elif region == 3:
            fell = mix(fell, stamp(10,x,h,4.7)*[.95,.84,.71],
                       soft(.63 + .45*grain - .025*h)*.79)
        else:
            fell = mix(fell, scrub*[.43,.60,.42], soft(.74 + .41*grain)*.82)
        mag("-size", "1536x384", "-depth", "8", "rgb:-", "-quality", "85",
            f"assets/ridge-{region}.jpg", input=np.clip(fell,0,255).astype("uint8").tobytes())
