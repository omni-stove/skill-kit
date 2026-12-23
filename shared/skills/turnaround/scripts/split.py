# /// script
# requires-python = ">=3.11"
# dependencies = ["numpy==2.*", "pillow==12.*", "scipy==1.*"]
# ///
"""Finds the shapes on a sheet of views, and cuts the ones named into a picture each.

Usage: split.py find <sheet.png> <numbered.png>
       split.py cut <sheet.png> <directory> <view>=<number>[+<number>]...
find draws each shape's box and number, and prints a shape line with its number, left, top, width
and height in % of the sheet. cut writes <view>.png, 1280x720 for a sheet wider than high, else
720x1280.
"""
import os
import sys

import numpy as np
from PIL import Image, ImageDraw, ImageFont
from scipy import ndimage

SIDES = ("front", "left", "back", "right")
VIEWS = (*SIDES, "top", "quarter", "bottom")


def shapes(sheet):
    data = np.asarray(sheet, dtype=np.int16)
    edge = np.concatenate([data[:4].reshape(-1, 3), data[-4:].reshape(-1, 3), data[:, :4].reshape(-1, 3), data[:, -4:].reshape(-1, 3)])
    ground = np.median(edge, axis=0)
    mask = np.abs(data - ground).max(axis=2) > 20
    # Grown a little, so that a thin gap does not part a shape and its soft edge is cut with it.
    grown = ndimage.binary_dilation(mask, iterations=max(2, len(data) // 300))
    labels, _ = ndimage.label(grown)
    boxes = ndimage.find_objects(labels)
    sizes = np.bincount(labels[mask], minlength=len(boxes) + 1)[1:]
    large = [i for i, size in enumerate(sizes) if size > sizes.max(initial=0) * 0.02]
    owner = {i: i for i in large}
    # A small part drawn apart from its body, such as an antenna, goes with the nearest shape; what
    # is smaller still is noise.
    for i, size in enumerate(sizes):
        if i not in owner and size > mask.size * 0.00001:
            owner[i] = min(large, key=lambda k: gap(boxes[i], boxes[k]))
    joined = {
        k: tuple(slice(min(boxes[i][a].start for i in owner if owner[i] == k), max(boxes[i][a].stop for i in owner if owner[i] == k)) for a in (0, 1))
        for k in large
    }

    def place(k):
        rows, columns = joined[k]
        return (rows.start + rows.stop) // len(data), columns.start + columns.stop

    order = {k: number for number, k in enumerate(sorted(large, key=place), 1)}
    numbers = np.zeros(len(boxes) + 1, dtype=np.int32)
    for i, k in owner.items():
        numbers[i + 1] = order[k]
    return ground, numbers[labels], [joined[k] for k in order]


def gap(one, other):
    apart = [max(a.start - b.stop, b.start - a.stop, 0) for a, b in zip(one, other)]
    return apart[0] ** 2 + apart[1] ** 2


def find(path, output):
    sheet = Image.open(path).convert("RGB")
    _, _, boxes = shapes(sheet)
    if not boxes:
        sys.exit("split.py: no shape stands out from the background; run sheet.sh again with another background color")
    width, height = sheet.size
    draw = ImageDraw.Draw(sheet)
    font = ImageFont.load_default(size=height // 18)
    for number, (rows, columns) in enumerate(boxes, 1):
        draw.rectangle((columns.start, rows.start, columns.stop, rows.stop), outline=(255, 0, 255), width=height // 300)
        draw.text((columns.start + 8, rows.start + 4), str(number), fill=(255, 0, 255), font=font, stroke_width=4, stroke_fill="white")
        box = (columns.start / width, rows.start / height, (columns.stop - columns.start) / width, (rows.stop - rows.start) / height)
        print(f"shape\t{number}\t" + "\t".join(f"{100 * v:.0f}%" for v in box))
    sheet.thumbnail((1920, 1920))
    sheet.save(output)


def cut(path, folder, names):
    sheet = Image.open(path).convert("RGB")
    ground, numbers, boxes = shapes(sheet)
    wanted, used = {}, set()
    for name in names:
        view, _, picked = name.partition("=")
        parts = [int(p) if p.isdigit() else 0 for p in picked.split("+")]
        if view not in VIEWS or view in wanted or not all(1 <= p <= len(boxes) for p in parts):
            sys.exit(f"split.py: {name} must be one of {', '.join(VIEWS)}, once, = shapes from 1 to {len(boxes)}")
        if used & set(parts):
            sys.exit(f"split.py: {name} takes a shape another view has")
        used |= set(parts)
        wanted[view] = parts
    if "front" not in wanted:
        sys.exit("split.py: no front; run sheet.sh again when the sheet lacks it")

    data = np.asarray(sheet)
    pieces = {}
    for view, parts in wanted.items():
        rows = slice(min(boxes[p - 1][0].start for p in parts), max(boxes[p - 1][0].stop for p in parts))
        columns = slice(min(boxes[p - 1][1].start for p in parts), max(boxes[p - 1][1].stop for p in parts))
        inside = np.isin(numbers[rows, columns], parts)[..., None]
        pieces[view] = Image.fromarray(np.where(inside, data[rows, columns], ground).astype(np.uint8))

    frame = (1280, 720) if sheet.width > sheet.height else (720, 1280)
    room = (0.92 * frame[0], 0.92 * frame[1])
    tall = min([0.8 * frame[1], *(room[0] * p.height / p.width for v, p in pieces.items() if v in SIDES)])
    for view, piece in pieces.items():
        if view in SIDES:
            scale = tall / piece.height
        else:
            # Seen from above or below, the subject is as wide as it is from the front.
            like = pieces["front"].width * tall / pieces["front"].height / piece.width if view != "quarter" else tall / piece.height
            scale = min(like, room[0] / piece.width, room[1] / piece.height)
        size = (max(1, round(piece.width * scale)), max(1, round(piece.height * scale)))
        picture = Image.new("RGB", frame, tuple(int(c) for c in ground))
        picture.paste(piece.resize(size, Image.Resampling.LANCZOS), ((frame[0] - size[0]) // 2, (frame[1] - size[1]) // 2))
        picture.save(os.path.join(folder, f"{view}.png"))


if sys.argv[1] == "find":
    find(*sys.argv[2:])
else:
    cut(sys.argv[2], sys.argv[3], sys.argv[4:])
