"""Keep SVG artwork sharp on high-density screens.

The game is laid out at 1280x800 and the tablet shows it at 2560x1600, so a picture
rasterized once at its SVG size looks soft wherever it is drawn larger than half of
that size. Importing SVGs as DPITexture keeps their logical size (layout is unchanged)
while Godot rasterizes them again at the screen's oversampling factor.

Usage:
  python tools/texture_sharpness.py            # convert every SVG under assets/
  python tools/texture_sharpness.py PATH...    # convert only these SVG files
  python tools/texture_sharpness.py --check    # fail if an SVG is outside the policy

Measured on-screen sizes come from tests/texture_sharpness_audit.tscn
(.local/qa/texture-sharpness.json); pictures painted from custom _draw() code
(characters, the van, the basket, pond and trail pictures) are covered by the same rule.
"""
from pathlib import Path
import re
import sys

ROOT = Path(__file__).resolve().parents[1]

# Imported as ordinary textures on purpose.
KEEP_RASTER = {
    # Project and export icon: platform exporters read it as an image.
    'assets/ui/app_icon.svg',
    # 1800x1920 source shown as a cropped region; already larger than any 2x view of it.
    'assets/objects/world/body.svg',
}

PARAMS = ['base_scale=1.0', 'saturation=1.0', 'color_map={}', 'compress=true',
          'fix_alpha_border=true', 'premult_alpha=false']


def svg_files():
    return sorted(p for p in (ROOT / 'assets').rglob('*.svg'))


def relative(path):
    return path.resolve().relative_to(ROOT).as_posix()


def is_dpi(import_text):
    return 'importer="svg"' in import_text and 'type="DPITexture"' in import_text


def dpi_import(source, import_text):
    uid = re.search(r'^uid="([^"]+)"', import_text, re.M)
    lines = ['[remap]', '', 'importer="svg"', 'type="DPITexture"']
    if uid:
        lines.append('uid="%s"' % uid.group(1))
    # Godot fills in the imported file paths on the next import.
    lines += ['', '[deps]', '', 'source_file="res://%s"' % source, '', '[params]', ''] + PARAMS
    return '\n'.join(lines) + '\n'


def convert(paths):
    changed = 0
    for path in paths:
        source = relative(path)
        if source in KEEP_RASTER:
            continue
        target = path.with_name(path.name + '.import')
        raw = target.read_bytes() if target.exists() else b''
        newline = '\r\n' if b'\r\n' in raw else '\n'
        text = raw.decode('utf-8').replace('\r\n', '\n')
        if is_dpi(text):
            continue
        target.write_bytes(dpi_import(source, text).replace('\n', newline).encode('utf-8'))
        changed += 1
    return changed


def problems():
    found = []
    for path in svg_files():
        source = relative(path)
        target = path.with_name(path.name + '.import')
        if not target.exists():
            found.append('%s: missing .import' % source)
            continue
        text = target.read_text(encoding='utf-8')
        if source in KEEP_RASTER:
            if is_dpi(text):
                found.append('%s: must stay an ordinary texture' % source)
        elif not is_dpi(text):
            found.append('%s: not imported as DPITexture' % source)
        elif not re.search(r'^uid="uid://', text, re.M):
            found.append('%s: lost its uid' % source)
    return found


def main(argv):
    if argv[:1] == ['--check']:
        found = problems()
        for line in found:
            print(line)
        print('TEXTURE SHARPNESS: %d SVG files; %d problems' % (len(svg_files()), len(found)))
        return 1 if found else 0
    paths = [ROOT / a for a in argv] if argv else svg_files()
    print('TEXTURE SHARPNESS: converted %d files' % convert(paths))
    return 0


if __name__ == '__main__':
    sys.exit(main(sys.argv[1:]))
