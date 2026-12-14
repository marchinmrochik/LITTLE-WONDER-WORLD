"""Pre-writing shapes for "Trace the shapes", graded from straight lines to spirals.
Coordinates share the letter tracing box (x 20..380, y 0..440)."""
from pathlib import Path
import json, math
ROOT = Path(__file__).resolve().parents[1]

def r(points):
    return [[round(x, 2), round(y, 2)] for x, y in points]

def arc(cx, cy, rx, ry, start, end, steps):
    return [(cx + rx * math.cos(math.radians(start + (end - start) * i / steps)),
             cy + ry * math.sin(math.radians(start + (end - start) * i / steps))) for i in range(steps + 1)]

def shape(sid, level, word, strokes):
    return {'id': sid, 'level': level, 'word_key': word, 'strokes': [r(s) for s in strokes]}

shapes = [
    shape('line_down', 'easy', 'TRACE_SHAPE_LINE', [[(200, 20), (200, 420)]]),
    shape('line_across', 'easy', 'TRACE_SHAPE_LINE', [[(30, 220), (370, 220)]]),
    shape('line_slope', 'easy', 'TRACE_SHAPE_LINE', [[(50, 400), (350, 40)]]),
    shape('rainbow', 'easy', 'TRACE_SHAPE_RAINBOW', [arc(200, 330, 170, 230, 180, 360, 40)]),
    shape('circle', 'easy', 'SHAPE_WORD_CIRCLE', [arc(200, 220, 165, 165, -90, 270, 64)]),
    shape('square', 'easy', 'SHAPE_WORD_SQUARE', [[(40, 60), (360, 60), (360, 380), (40, 380), (40, 60)]]),
    shape('smile', 'easy', 'TRACE_SHAPE_SMILE', [arc(200, 130, 165, 230, 180, 0, 40)]),
    shape('zigzag', 'normal', 'TRACE_SHAPE_ZIGZAG', [[(25, 320), (85, 120), (145, 320), (205, 120), (265, 320), (325, 120), (380, 300)]]),
    shape('wave', 'normal', 'TRACE_SHAPE_WAVE', [[(25 + 355 * i / 80, 220 - 95 * math.sin(i / 80 * 4 * math.pi)) for i in range(81)]]),
    shape('triangle', 'normal', 'SHAPE_WORD_TRIANGLE', [[(200, 30), (370, 400), (30, 400), (200, 30)]]),
    shape('cross', 'normal', 'TRACE_SHAPE_CROSS', [[(200, 30), (200, 410)], [(30, 220), (370, 220)]]),
    shape('rectangle', 'normal', 'SHAPE_WORD_RECTANGLE', [[(30, 110), (370, 110), (370, 330), (30, 330), (30, 110)]]),
    shape('loops', 'advanced', 'TRACE_SHAPE_LOOPS',
          [[(30 + 320 * t / 120 + 55 * math.sin(t / 120 * 6 * math.pi + math.pi), 260 - 110 * (1 - math.cos(t / 120 * 6 * math.pi)) / 2) for t in range(121)]]),
    shape('spiral', 'advanced', 'TRACE_SHAPE_SPIRAL',
          [[(200 + (12 + 160 * t / 150) * math.cos(t / 150 * 5 * math.pi), 220 + (12 + 160 * t / 150) * math.sin(t / 150 * 5 * math.pi)) for t in range(151)]]),
    shape('star', 'advanced', 'SHAPE_WORD_STAR',
          [[(200 + 185 * math.cos(math.radians(-90 + 144 * k)), 225 + 185 * math.sin(math.radians(-90 + 144 * k))) for k in range(6)]]),
    shape('heart', 'advanced', 'SHAPE_WORD_HEART',
          [[(200 + 11.5 * 16 * math.sin(t) ** 3, 200 - 11.5 * (13 * math.cos(t) - 5 * math.cos(2 * t) - 2 * math.cos(3 * t) - math.cos(4 * t)))
            for t in [math.pi * i / 60 for i in range(121)]]]),
    shape('cloud', 'advanced', 'TRACE_SHAPE_CLOUD',
          [[(200 + 1.3 * (118 + 34 * abs(math.sin(2.5 * t))) * math.cos(t + math.pi / 2), 235 + 0.95 * (118 + 34 * abs(math.sin(2.5 * t))) * math.sin(t + math.pi / 2))
            for t in [2 * math.pi * i / 150 for i in range(151)]]]),
]
target = ROOT / 'data/game_content/trace_shapes.json'
target.write_text(json.dumps({'version': 1, 'shapes': shapes}, ensure_ascii=False, indent=1) + '\n', encoding='utf-8')
print(f'TRACE SHAPES: {len(shapes)} shapes')
