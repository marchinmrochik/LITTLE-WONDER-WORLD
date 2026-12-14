"""Outline strokes for the seasonal living drawings, taken from each part's own artwork.

The first stroke of a part used to be a rough circle, oval or box around the picture (the moon
was a circle, the gift and the flowers a rectangle). This tool rasterizes the SVG the scene draws
for the part, at the size and place the board draws it, and follows its silhouette a little
outside the edge: the moon becomes a crescent, the sun gets its rays, the boots their toes.
The line is simplified so a 3-5 year old can still follow it with the tracing lane.

Each stroke keeps the start point and direction of the stroke it replaces. The zoom view of a
part grows when the new outline would not fit in it. Check the result with --preview.

Needs rsvg-convert (librsvg) and OpenCV (cv2) on the machine that runs it.
Usage: python tools/prepare_living_outlines.py [--preview DIR]
"""
from pathlib import Path
import json
import re
import subprocess
import sys
import tempfile

import cv2
import numpy as np

ROOT = Path(__file__).resolve().parents[1]
STORIES = ('spring', 'autumn', 'winter')
SCALE = 4          # raster pixels per world unit
PAD = 60           # world units of empty border around the picture
DEFAULT = {
    'alpha': 150,      # opaque parts only: soft ground shadows stay out of the outline
    'close': 4.0,      # world units; joins pieces that almost touch (sun rays, apple stems)
    'dilate': 5.0,     # the line runs this far outside the drawing
    'eps': 0.010,      # simplification, as a share of the outline length
    'min_share': 0.12, # separate pieces smaller than this share of the largest are left out
}
# Per-part tuning: bumpy shapes keep more points, busy shapes are joined into a simpler line.
PARAMS = {
    'tree': {'eps': 0.006},
    'cloud': {'eps': 0.005},
    'pond': {'eps': 0.006},
    'puddle': {'eps': 0.006},
    'hedgehog': {'eps': 0.008},
    'flowers': {'close': 9.0},
    'snowflake': {'close': 7.0},
}
MARGIN = 30        # world units kept free around the outline inside the zoom view
MIN_START_EDGE = 24  # world units: the start is placed on an edge at least this long


def texture_for(story, part_id, overrides):
    entry = overrides.get(f'story/{story}/{part_id}')
    assert entry, (story, part_id)
    return ROOT / entry['texture'].replace('res://', '')


def svg_size(path):
    text = path.read_text(encoding='utf-8')
    box = re.search(r'viewBox="([-\d.\s]+)"', text)
    if box:
        values = [float(v) for v in box.group(1).split()]
        return values[2], values[3]
    return (float(re.search(r'width="([\d.]+)', text).group(1)),
            float(re.search(r'height="([\d.]+)', text).group(1)))


def silhouette(svg, part, settings):
    """Alpha mask of the picture as the board draws it (fitted into the box, centred on the marker)."""
    width, height = svg_size(svg)
    box_w, box_h = part['box'][2], part['box'][3]
    fit = min(box_w / width, box_h / height)
    shown = (width * fit, height * fit)
    origin = (part['marker'][0] - shown[0] / 2, part['marker'][1] - shown[1] / 2)
    with tempfile.TemporaryDirectory() as folder:
        png = Path(folder) / 'part.png'
        subprocess.run(['rsvg-convert', '-w', str(round(shown[0] * SCALE)), '-h', str(round(shown[1] * SCALE)),
                        str(svg), '-o', str(png)], check=True)
        alpha = cv2.imread(str(png), cv2.IMREAD_UNCHANGED)[:, :, 3]
    pad = PAD * SCALE
    mask = np.zeros((alpha.shape[0] + 2 * pad, alpha.shape[1] + 2 * pad), np.uint8)
    mask[pad:pad + alpha.shape[0], pad:pad + alpha.shape[1]] = (alpha > settings['alpha']).astype(np.uint8) * 255
    return mask, origin


def disc(radius):
    size = 2 * int(radius * SCALE) + 1
    return cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (size, size))


def outlines(svg, part, settings):
    mask, origin = silhouette(svg, part, settings)
    if settings['close'] > 0:
        mask = cv2.morphologyEx(mask, cv2.MORPH_CLOSE, disc(settings['close']))
    if settings['dilate'] > 0:
        mask = cv2.dilate(mask, disc(settings['dilate']))
    contours, _ = cv2.findContours(mask, cv2.RETR_EXTERNAL, cv2.CHAIN_APPROX_NONE)
    contours = sorted(contours, key=cv2.contourArea, reverse=True)
    largest = cv2.contourArea(contours[0])
    strokes = []
    for contour in contours:
        if cv2.contourArea(contour) < settings['min_share'] * largest:
            continue
        length = cv2.arcLength(contour, True)
        simple = cv2.approxPolyDP(contour, max(2.5 * SCALE, settings['eps'] * length), True)[:, 0, :]
        strokes.append([[round(x / SCALE - PAD + origin[0], 1), round(y / SCALE - PAD + origin[1], 1)]
                        for x, y in simple.astype(float)])
    return strokes


def signed_area(points):
    return sum(points[i][0] * points[(i + 1) % len(points)][1] - points[(i + 1) % len(points)][0] * points[i][1]
               for i in range(len(points))) / 2


def follow(new, old):
    """Same direction as the authored stroke, starting near its start; the outline is closed.

    The start sits in the middle of a straight stretch, never on a corner or a ray tip, so a
    child can set off either way round and the tracer still tells the two directions apart."""
    if old and old[0] == old[-1]:
        old = old[:-1]
    if old and (signed_area(new) > 0) != (signed_area(old) > 0):
        new = new[::-1]
    start = old[0] if old else new[0]
    edges = [(i, ((new[i][0] - new[i - 1][0]) ** 2 + (new[i][1] - new[i - 1][1]) ** 2) ** 0.5) for i in range(len(new))]
    longest = max(length for _, length in edges)
    candidates = [i for i, length in edges if length >= min(MIN_START_EDGE, longest * 0.8)]

    def middle(i):
        return [round((new[i - 1][0] + new[i][0]) / 2, 1), round((new[i - 1][1] + new[i][1]) / 2, 1)]

    best = min(candidates, key=lambda i: (middle(i)[0] - start[0]) ** 2 + (middle(i)[1] - start[1]) ** 2)
    mid = middle(best)
    ring = new[best:] + new[:best]
    return [mid] + ring + [mid]


def fit_zoom(part):
    points = [p for stroke in part['strokes'] for p in stroke]
    left = min(p[0] for p in points) - MARGIN
    top = min(p[1] for p in points) - MARGIN
    right = max(p[0] for p in points) + MARGIN
    bottom = max(p[1] for p in points) + MARGIN
    x, y, w, h = part['zoom']
    nx, ny = min(x, left), min(y, top)
    part['zoom'] = [round(nx, 1), round(ny, 1), round(max(x + w, right) - nx, 1), round(max(y + h, bottom) - ny, 1)]


def preview(story, data, overrides, folder):
    tiles = []
    for part in data['parts']:
        svg = texture_for(story, part['id'], overrides)
        width, height = svg_size(svg)
        x, y, w, h = part['zoom']
        size = 4.0
        with tempfile.TemporaryDirectory() as tmp:
            png = Path(tmp) / 'p.png'
            fit = min(part['box'][2] / width, part['box'][3] / height)
            shown = (width * fit, height * fit)
            subprocess.run(['rsvg-convert', '-w', str(round(shown[0] * size)), '-h', str(round(shown[1] * size)),
                            str(svg), '-o', str(png)], check=True)
            art = cv2.imread(str(png), cv2.IMREAD_UNCHANGED)
        canvas = np.full((round(h * size), round(w * size), 3), 246, np.uint8)
        ox = round((part['marker'][0] - shown[0] / 2 - x) * size)
        oy = round((part['marker'][1] - shown[1] / 2 - y) * size)
        alpha = art[:, :, 3:4] / 255.0
        region = canvas[oy:oy + art.shape[0], ox:ox + art.shape[1]]
        region[:] = (art[:region.shape[0], :region.shape[1], :3] * alpha[:region.shape[0], :region.shape[1]]
                     + region * (1 - alpha[:region.shape[0], :region.shape[1]])).astype(np.uint8)
        for stroke in part['strokes']:
            line = np.array([[(px - x) * size, (py - y) * size] for px, py in stroke], np.int32)
            cv2.polylines(canvas, [line], False, (60, 140, 50), 5)
            cv2.circle(canvas, tuple(int(v) for v in line[0]), 10, (40, 40, 220), -1)
        tile = cv2.resize(canvas, (320, round(320 * canvas.shape[0] / canvas.shape[1])))
        tile = tile[:360] if tile.shape[0] >= 360 else np.vstack([tile, np.full((360 - tile.shape[0], 320, 3), 255, np.uint8)])
        cv2.putText(tile, part['id'], (6, 22), 0, 0.6, (0, 0, 0), 2)
        tiles.append(tile)
    while len(tiles) % 4:
        tiles.append(np.full((360, 320, 3), 255, np.uint8))
    rows = [np.hstack(tiles[i:i + 4]) for i in range(0, len(tiles), 4)]
    cv2.imwrite(str(Path(folder) / f'living_outlines_{story}.png'), np.vstack(rows))


def main():
    folder = sys.argv[sys.argv.index('--preview') + 1] if '--preview' in sys.argv else None
    overrides = json.loads((ROOT / 'data' / 'game_content' / 'design_visual_overrides.json').read_text(encoding='utf-8'))['overrides']
    for story in STORIES:
        path = ROOT / 'data' / 'game_content' / f'living_{story}.json'
        raw = path.read_bytes()
        newline = '\r\n' if b'\r\n' in raw else '\n'
        data = json.loads(raw.decode('utf-8'))
        for part in data['parts']:
            settings = {**DEFAULT, **PARAMS.get(part['id'], {})}
            found = outlines(texture_for(story, part['id'], overrides), part, settings)
            part.pop('details', None)
            old = part['strokes']
            part['strokes'] = [follow(stroke, old[i] if i < len(old) else None) for i, stroke in enumerate(found)]
            fit_zoom(part)
        text = json.dumps(data, ensure_ascii=False, indent=2) + '\n'
        path.write_bytes(text.replace('\n', newline).encode('utf-8'))
        print(story, {part['id']: [len(s) for s in part['strokes']] for part in data['parts']})
        if folder:
            Path(folder).mkdir(parents=True, exist_ok=True)
            preview(story, data, overrides, folder)


if __name__ == '__main__':
    main()
