"""Project-original picture stories for "What happens first?": eight short sequences of four
frames each, drawn in the alphabet cards' style (dark green outline, soft fills, 300x250 box).
Writes assets/ui/sequences/<id>_<n>.svg."""
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / 'assets' / 'ui' / 'sequences'
INK = '#496557'


def svg(body):
    return ('<svg xmlns="http://www.w3.org/2000/svg" width="600" height="500" viewBox="0 0 300 250">'
            f'<g stroke="{INK}" stroke-width="4" stroke-linecap="round" stroke-linejoin="round">{body}</g></svg>\n')


def ground(color='#b9d49a'):
    return f'<path d="M20 205Q150 188 280 205V232H20Z" fill="{color}"/>'


def soil():
    return '<path d="M80 205Q150 178 220 205Z" fill="#bd926f"/>'


def plant(stage):
    body = ground() + soil()
    if stage == 0:
        body += '<ellipse cx="150" cy="190" rx="13" ry="9" fill="#e6b661"/>'
    if stage >= 1:
        height = [0, 40, 80, 105][stage]
        body += f'<path d="M150 196V{196 - height}" fill="none"/>'
        body += f'<path d="M150 {200 - height * 0.55}Q122 {184 - height * 0.6} 116 {196 - height * 0.75}Q140 {204 - height * 0.6} 150 {200 - height * 0.55}Z" fill="#a9c58c"/>'
        if stage >= 2:
            body += f'<path d="M150 {200 - height * 0.4}Q180 {186 - height * 0.45} 186 {200 - height * 0.6}Q160 {206 - height * 0.45} 150 {200 - height * 0.4}Z" fill="#a9c58c"/>'
    if stage == 2:
        body += '<ellipse cx="150" cy="112" rx="13" ry="18" fill="#e9a0b8"/>'
    if stage == 3:
        top = 91
        for angle in range(0, 360, 60):
            import math
            x = 150 + 22 * math.cos(math.radians(angle))
            y = top + 22 * math.sin(math.radians(angle))
            body += f'<circle cx="{x:.1f}" cy="{y:.1f}" r="16" fill="#e9a0b8"/>'
        body += f'<circle cx="150" cy="{top}" r="14" fill="#efce67"/>'
    return body


def snowman(stage):
    body = ground('#eef4f6')
    if stage == 0:
        body += '<circle cx="150" cy="178" r="28" fill="#fff8ec"/>'
    if stage >= 1:
        body += '<circle cx="150" cy="168" r="38" fill="#fff8ec"/>'
    if stage >= 2:
        body += '<circle cx="150" cy="104" r="28" fill="#fff8ec"/>'
    if stage == 3:
        body += '<path d="M126 80H174M134 80V52H166V80" fill="#657978"/>'
        body += '<circle cx="140" cy="98" r="3" fill="' + INK + '"/><circle cx="160" cy="98" r="3" fill="' + INK + '"/>'
        body += '<path d="M150 106L176 112L150 114Z" fill="#edb36c"/>'
        body += '<path d="M112 160L84 140M188 160L216 140" fill="none"/>'
    return body


def day(stage):
    sky = ['#f7d6c4', '#cfe6f3', '#f3c7a5', '#3f5873'][stage]
    body = f'<rect x="20" y="20" width="260" height="190" rx="24" fill="{sky}"/>'
    if stage == 0:
        body += '<path d="M110 180A40 40 0 0 1 190 180Z" fill="#efce67"/>'
    if stage == 1:
        body += '<circle cx="150" cy="78" r="34" fill="#efce67"/>'
        body += ''.join(f'<path d="M{150 + 48 * c:.0f} {78 + 48 * s:.0f}L{150 + 60 * c:.0f} {78 + 60 * s:.0f}" fill="none"/>'
                        for c, s in [(1, 0), (-1, 0), (0, 1), (0, -1), (0.7, 0.7), (-0.7, 0.7), (0.7, -0.7), (-0.7, -0.7)])
    if stage == 2:
        body += '<path d="M200 180A34 34 0 0 1 268 180Z" fill="#edb36c"/>'
    if stage == 3:
        body += '<path d="M180 52A32 32 0 1 0 208 104A26 26 0 1 1 180 52Z" fill="#fff8ec"/>'
        for x, y in [(70, 60), (110, 90), (90, 130), (230, 140)]:
            body += f'<path d="M{x} {y - 8}L{x + 3} {y - 2}L{x + 9} {y}L{x + 3} {y + 2}L{x} {y + 8}L{x - 3} {y + 2}L{x - 9} {y}L{x - 3} {y - 2}Z" fill="#efce67" stroke-width="2"/>'
    body += '<path d="M20 180Q150 160 280 180V210Q150 230 20 210Z" fill="#a9c58c"/>'
    return body


def icecream(stage):
    body = '<path d="M122 140L150 232L178 140Z" fill="#edc9a7"/><path d="M130 160L170 160M136 184L164 184" fill="none" stroke-width="3"/>'
    scoops = [3, 2, 1, 0][stage]
    colors = ['#e9a0b8', '#fff8ec', '#efce67']
    for index in range(scoops):
        body += f'<circle cx="150" cy="{126 - index * 38}" r="31" fill="{colors[index]}"/>'
    return body


def egg(stage):
    body = ground('#efe3c4') + '<ellipse cx="150" cy="208" rx="70" ry="12" fill="#d6c39f"/>'
    if stage <= 2:
        body += '<path d="M150 70C118 70 104 130 108 160C112 190 188 190 192 160C196 130 182 70 150 70Z" fill="#fff8ec"/>'
    if stage == 1:
        body += '<path d="M128 120L140 132L150 118L160 134L172 120" fill="none" stroke-width="3"/>'
    if stage == 2:
        body += '<path d="M110 128L126 140L138 124L150 142L162 124L174 140L190 128" fill="none"/>'
        body += '<circle cx="150" cy="112" r="22" fill="#efce67"/><circle cx="143" cy="108" r="3" fill="' + INK + '"/><path d="M156 112L166 116L156 120Z" fill="#edb36c"/>'
    if stage == 3:
        body += '<path d="M112 160C112 130 128 110 150 110C176 110 190 132 190 160C190 186 112 186 112 160Z" fill="#efce67"/>'
        body += '<circle cx="168" cy="108" r="24" fill="#efce67"/><circle cx="174" cy="102" r="3" fill="' + INK + '"/>'
        body += '<path d="M190 106L204 111L190 116Z" fill="#edb36c"/><path d="M128 150Q140 136 154 150" fill="none"/>'
        body += '<path d="M90 196Q100 176 112 192M196 192Q206 178 214 194" fill="#fff8ec"/>'
    return body


def balloon(stage):
    radius = [0, 26, 44, 62][stage]
    body = '<path d="M150 228Q140 200 150 190" fill="none"/>'
    if stage == 0:
        body += '<path d="M136 190Q150 160 164 190Q150 200 136 190Z" fill="#e9a0b8"/>'
    else:
        cy = 190 - radius * 1.15
        body += f'<ellipse cx="150" cy="{cy:.0f}" rx="{radius}" ry="{radius * 1.15:.0f}" fill="#e9a0b8"/>'
        body += f'<path d="M144 {cy + radius * 1.15 + 2:.0f}L150 {cy + radius * 1.15 - 6:.0f}L156 {cy + radius * 1.15 + 2:.0f}Z" fill="#e9a0b8"/>'
        body += f'<path d="M{150 - radius * 0.45:.0f} {cy - radius * 0.4:.0f}Q{150 - radius * 0.25:.0f} {cy - radius * 0.7:.0f} {150:.0f} {cy - radius * 0.7:.0f}" fill="none" stroke="#fff8ec" stroke-width="5"/>'
    return body


def cake(stage):
    body = '<ellipse cx="150" cy="200" rx="96" ry="18" fill="#fff8ec"/>'
    if stage == 0:
        body += '<path d="M92 196V136H208V196Z" fill="#edc9a7"/><path d="M92 136Q150 116 208 136Q150 154 92 136Z" fill="#e9a0b8"/>'
        body += '<path d="M150 116V92" fill="none"/><path d="M150 92Q142 80 150 70Q158 80 150 92Z" fill="#efce67"/>'
    if stage == 1:
        body += '<path d="M92 196V136H208V196Z" fill="#edc9a7"/><path d="M92 136Q150 116 208 136Q150 154 92 136Z" fill="#e9a0b8"/>'
        body += '<path d="M150 116V92" fill="none"/><path d="M150 84Q140 72 152 62Q162 52 152 40" fill="none" stroke="#b5c0ba" stroke-width="5"/>'
    if stage == 2:
        body += '<path d="M92 196V136H160L150 196Z" fill="#edc9a7"/><path d="M92 136Q126 122 160 130L150 150Q120 148 92 136Z" fill="#e9a0b8"/>'
    if stage == 3:
        for x, y in [(118, 192), (140, 196), (170, 190), (186, 197)]:
            body += f'<circle cx="{x}" cy="{y}" r="4" fill="#edc9a7" stroke-width="2"/>'
        body += '<path d="M196 168L222 150M202 176L230 160" fill="none"/>'
    return body


STORIES = {'plant': plant, 'snowman': snowman, 'day': day, 'icecream': icecream, 'egg': egg,
           'balloon': balloon, 'cake': cake}


# Tile icons for the new games.
ICONS = {
    'first_sound': '<path d="M70 70H190Q214 70 214 94V150Q214 174 190 174H118L86 204V174H70Q46 174 46 150V94Q46 70 70 70Z" fill="#fff8ec"/>'
                   '<path d="M92 104Q112 122 92 140M112 92Q142 122 112 152" fill="none"/>'
                   '<path d="M238 98Q258 122 238 146M256 84Q286 122 256 160" fill="none" stroke="#efce67" stroke-width="6"/>',
    'syllable_claps': '<ellipse cx="150" cy="96" rx="92" ry="30" fill="#fff8ec"/><path d="M58 96V170Q150 210 242 170V96" fill="#edb36c"/>'
                      '<path d="M58 96Q150 130 242 96" fill="none"/><path d="M80 120L110 186M150 130V196M220 120L190 186" fill="none" stroke-width="3"/>'
                      '<path d="M200 40L150 90M100 40L150 90" fill="none" stroke-width="6"/><circle cx="200" cy="40" r="9" fill="#e9a0b8"/><circle cx="100" cy="40" r="9" fill="#e9a0b8"/>',
    'patterns': '<path d="M24 120Q150 150 276 120" fill="none" stroke-width="3"/>'
                + ''.join(f'<circle cx="{40 + i * 44}" cy="{124 + 6 * __import__("math").sin(i):.0f}" r="20" fill="{["#e9a0b8", "#bfd2df"][i % 2]}"/>' for i in range(5))
                + '<circle cx="260" cy="120" r="20" fill="#fff8ec" stroke-dasharray="6 6"/>',
}


# Feelings: one friendly round face, six expressions.
def face(mood):
    body = '<circle cx="150" cy="128" r="96" fill="#efce67"/>'
    body += '<ellipse cx="96" cy="150" rx="16" ry="10" fill="#e9a0b8" stroke="none" opacity=".7"/><ellipse cx="204" cy="150" rx="16" ry="10" fill="#e9a0b8" stroke="none" opacity=".7"/>'
    eyes = {
        'happy': '<path d="M100 112Q114 96 128 112M172 112Q186 96 200 112" fill="none"/>',
        'sad': '<circle cx="114" cy="114" r="8" fill="#496557"/><circle cx="186" cy="114" r="8" fill="#496557"/><path d="M96 100L128 90M204 100L172 90" fill="none"/>'
               '<path d="M194 128Q190 142 194 150Q200 142 194 128Z" fill="#bfd2df" stroke-width="2"/>',
        'angry': '<circle cx="114" cy="118" r="8" fill="#496557"/><circle cx="186" cy="118" r="8" fill="#496557"/><path d="M94 92L130 106M206 92L170 106" fill="none" stroke-width="6"/>',
        'scared': '<circle cx="114" cy="112" r="14" fill="#fff8ec"/><circle cx="186" cy="112" r="14" fill="#fff8ec"/><circle cx="114" cy="114" r="6" fill="#496557"/><circle cx="186" cy="114" r="6" fill="#496557"/>'
                  '<path d="M98 88Q114 80 130 90M170 90Q186 80 202 88" fill="none"/>',
        'surprised': '<circle cx="114" cy="110" r="10" fill="#496557"/><circle cx="186" cy="110" r="10" fill="#496557"/><path d="M98 84Q114 74 130 84M170 84Q186 74 202 84" fill="none"/>',
        'sleepy': '<path d="M100 116Q114 126 128 116M172 116Q186 126 200 116" fill="none"/>'
                  '<path d="M222 52H244L222 74H244M250 30H264L250 44H264" fill="none" stroke-width="3"/>',
    }[mood]
    mouth = {
        'happy': '<path d="M108 156Q150 200 192 156Z" fill="#fff8ec"/>',
        'sad': '<path d="M116 180Q150 152 184 180" fill="none"/>',
        'angry': '<path d="M118 176H182" fill="none"/><path d="M118 176Q150 164 182 176" fill="none"/>',
        'scared': '<path d="M116 174Q128 164 140 174Q152 184 164 174Q176 164 186 174" fill="none"/>',
        'surprised': '<ellipse cx="150" cy="170" rx="18" ry="22" fill="#8c5a4a"/>',
        'sleepy': '<ellipse cx="150" cy="170" rx="12" ry="8" fill="#8c5a4a"/>',
    }[mood]
    return body + eyes + mouth


FEELINGS = ['happy', 'sad', 'angry', 'scared', 'surprised', 'sleepy']


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    (ROOT / 'assets' / 'ui' / 'feelings').mkdir(parents=True, exist_ok=True)
    for mood in FEELINGS:
        (ROOT / 'assets' / 'ui' / 'feelings' / f'{mood}.svg').write_text(svg(face(mood)), encoding='utf-8')
    for name, body in ICONS.items():
        (ROOT / 'assets' / 'ui' / f'{name}.svg').write_text(svg(body), encoding='utf-8')
    for name, draw in STORIES.items():
        for stage in range(4):
            (OUT / f'{name}_{stage}.svg').write_text(svg(draw(stage)), encoding='utf-8')
    print('SEQUENCE ART:', len(STORIES), 'stories x 4 frames')


if __name__ == '__main__':
    main()
