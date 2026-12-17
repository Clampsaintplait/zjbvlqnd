#!/usr/bin/env python3
"""Offline perspective inspection of exported Roblox primitive data."""

import argparse
import json
import math
import os
from pathlib import Path
import subprocess
import tempfile

from PIL import Image, ImageDraw, ImageFont

ROOT = Path(__file__).resolve().parent
SHAPES = ("Block", "Ball", "Cylinder", "Wedge", "CornerWedge")
MARK = "GEOMETRY PREVIEW  ·  NOT A STUDIO CAPTURE"


def renderer():
    src, exe = ROOT / "trace.cpp", ROOT / "trace"
    if not exe.exists() or exe.stat().st_mtime_ns < src.stat().st_mtime_ns:
        with tempfile.TemporaryDirectory(dir=ROOT) as tmp:
            out = Path(tmp) / "trace"
            subprocess.run(
                ["g++", "-std=c++17", "-O3", "-march=native", "-fno-math-errno",
                 "-fopenmp", "-Wall", "-Wextra", str(src), "-o", str(out)],
                env={**os.environ, "TMPDIR": tmp}, check=True,
            )
            os.replace(out, exe)
    return exe


def watermark(image):
    draw = ImageDraw.Draw(image, "RGBA")
    font = ImageFont.truetype("/usr/share/fonts/opentype/inter/Inter-SemiBold.otf", 16)
    x, y = image.width // 2, image.height - 23
    left, top, right, bottom = draw.textbbox((x, y), MARK, font=font, anchor="mm")
    draw.rounded_rectangle((left-10, top-7, right+10, bottom+7), 4, fill=(10, 16, 26, 215))
    draw.text((x, y), MARK, fill="white", font=font, anchor="mm")


def main():
    ap = argparse.ArgumentParser(description=__doc__)
    ap.add_argument("data", type=Path)
    ap.add_argument("out", type=Path)
    for name in ("px", "py", "pz", "tx", "ty", "tz", "fov"):
        ap.add_argument(name, type=float)
    ap.add_argument("--portrait", action="store_true", help="800×1400 instead of 1400×800")
    args = ap.parse_args()
    camera = [args.px, args.py, args.pz, args.tx, args.ty, args.tz, args.fov]
    if not all(map(math.isfinite, camera)) or not 0 < args.fov < 180 or camera[:3] == camera[3:6]:
        ap.error("expected finite camera coordinates, distinct eye/target and 0 < vertical FOV < 180")
    width, height = (800, 1400) if args.portrait else (1400, 800)
    parts = json.loads(args.data.read_bytes())
    rows = [" ".join(map(str, (width, height, len(parts), *camera)))]
    for i, part in enumerate(parts):
        if (len(part) != 21 or part[0] not in SHAPES or not isinstance(part[1], str)
                or len(part[1].split()) != 1 or not all(map(math.isfinite, part[2:]))
                or min(part[2:5]) <= 0 or min(part[17:]) < 0 or max(part[17:]) > 1):
            ap.error(f"invalid part at zero-based index {i}")
        rows.append(" ".join(map(str, (SHAPES.index(part[0]), *part[1:]))))
    pixels = subprocess.run([renderer()], input="\n".join(rows).encode(),
                            stdout=subprocess.PIPE, check=True).stdout
    image = Image.frombytes("RGB", (width, height), pixels)
    watermark(image)
    image.save(args.out, format="PNG", compress_level=3)
    print(f"{len(parts)} exported parts, {width}×{height}: {args.out} (offline geometry preview)")


if __name__ == "__main__":
    main()
