"""Original flat artwork for the pet corner (tool icons and things to wear) and the sprout
of the round-progress garden.

Writes assets/ui/pet/*.svg in the project's soft style (rounded shapes, warm outlines).
Run again after editing; Godot imports the files as DPITexture (see tools/texture_sharpness.py).
"""
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / 'assets' / 'ui' / 'pet'
INK = '#6b4a3f'
W = 'stroke="%s" stroke-width="6" stroke-linejoin="round" stroke-linecap="round"' % INK


def svg(body, size=200):
    return (f'<svg xmlns="http://www.w3.org/2000/svg" width="{size}" height="{size}" '
            f'viewBox="0 0 200 200">\n{body}\n</svg>\n')


ART = {
    # Tools (round buttons at the bottom)
    'tool_food': f'''
 <ellipse cx="100" cy="150" rx="76" ry="16" fill="#e8d6b8"/>
 <path d="M30 106h140q-6 52-70 52T30 106Z" fill="#f08a6c" {W}/>
 <path d="M48 128q52 14 104 0" fill="none" stroke="#ffd2b8" stroke-width="7" stroke-linecap="round"/>
 <circle cx="78" cy="86" r="26" fill="#e9564f" {W}/>
 <path d="M78 60q2-12 12-16" fill="none" {W}/>
 <path d="M92 50q14-6 20 6q-14 4-20-6Z" fill="#7cb46b" stroke="{INK}" stroke-width="4" stroke-linejoin="round"/>
 <path d="M104 104l38-52q8-6 12 2l-26 50Z" fill="#f4a443" {W}/>
 <path d="M146 52l6-14m-2 18 14-6" fill="none" stroke="#5f9e5a" stroke-width="7" stroke-linecap="round"/>''',
    'tool_bath': f'''
 <rect x="38" y="82" width="104" height="74" rx="22" fill="#f6d461" {W}/>
 <path d="M52 100h76" stroke="#fff1a8" stroke-width="8" stroke-linecap="round"/>
 <circle cx="62" cy="124" r="6" fill="#d8b23e"/><circle cx="96" cy="136" r="7" fill="#d8b23e"/><circle cx="122" cy="118" r="5" fill="#d8b23e"/>
 <circle cx="140" cy="62" r="24" fill="#dff4fb" {W}/>
 <circle cx="100" cy="52" r="16" fill="#dff4fb" {W}/>
 <circle cx="164" cy="100" r="13" fill="#dff4fb" {W}/>
 <path d="M132 52q6-6 14-4M94 46q4-4 9-3" fill="none" stroke="#ffffff" stroke-width="5" stroke-linecap="round"/>''',
    'tool_ball': f'''
 <ellipse cx="100" cy="170" rx="54" ry="10" fill="#e0d2b4"/>
 <circle cx="100" cy="98" r="64" fill="#5fa8d9" {W}/>
 <path d="M40 80q60 30 120 0" fill="none" stroke="#ffe27a" stroke-width="18"/>
 <path d="M44 120q56 28 112 0" fill="none" stroke="#f0776d" stroke-width="16"/>
 <circle cx="100" cy="98" r="64" fill="none" {W}/>
 <path d="M66 58q14-12 34-14" fill="none" stroke="#ffffff" stroke-width="8" stroke-linecap="round" opacity="0.8"/>''',
    'tool_dress': f'''
 <path d="M100 100 34 62q-14-6-16 10v52q2 16 16 10Z" fill="#ef7ea6" {W}/>
 <path d="M100 100l66-38q14-6 16 10v52q-2 16-16 10Z" fill="#ef7ea6" {W}/>
 <path d="M40 80l28 18M160 80l-28 18" stroke="#ffc1d6" stroke-width="7" stroke-linecap="round"/>
 <rect x="80" y="78" width="40" height="44" rx="14" fill="#d9557f" {W}/>''',
    'tool_sleep': f'''
 <path d="M118 34C58 26 34 96 74 132c30 26 80 18 98-20C122 134 82 84 118 34Z" fill="#9f93cf" {W}/>
 <path d="M146 40l6 14 15 2-11 10 3 15-13-8-13 8 3-15-11-10 15-2Z" fill="#f6cd5a" stroke="{INK}" stroke-width="4" stroke-linejoin="round"/>
 <circle cx="160" cy="104" r="6" fill="#f6cd5a"/><circle cx="44" cy="52" r="5" fill="#f6cd5a"/>''',
    # Round progress: an empty place in the little garden (it blooms into a flower)
    'sprout': f'''
 <ellipse cx="100" cy="164" rx="58" ry="16" fill="#c9a77c" {W}/>
 <path d="M100 160V104" fill="none" stroke="#5f9e5a" stroke-width="9" stroke-linecap="round"/>
 <path d="M100 118Q66 116 54 84Q90 80 100 112Z" fill="#8cc47a" {W}/>
 <path d="M100 108Q128 98 140 66Q106 64 100 100Z" fill="#a6d48f" {W}/>''',
    # Things in the hand
    'sponge': f'''
 <rect x="30" y="58" width="140" height="92" rx="26" fill="#f6d461" {W}/>
 <path d="M48 78h104" stroke="#fff1a8" stroke-width="9" stroke-linecap="round"/>
 <circle cx="62" cy="112" r="8" fill="#d8b23e"/><circle cx="104" cy="126" r="9" fill="#d8b23e"/><circle cx="142" cy="106" r="7" fill="#d8b23e"/><circle cx="86" cy="98" r="5" fill="#d8b23e"/>''',
    'shower': f'''
 <path d="M58 34h26q14 0 14 14v34" fill="none" stroke="#8fb6c4" stroke-width="16" stroke-linecap="round"/>
 <path d="M58 34h26q14 0 14 14v34" fill="none" {W}/>
 <path d="M60 86h76q8 0 6 8l-6 14H60l-6-14q-2-8 6-8Z" fill="#a9d6e6" {W}/>
 <g fill="#69bdda"><circle cx="70" cy="128" r="6"/><circle cx="92" cy="140" r="6"/><circle cx="114" cy="128" r="6"/><circle cx="132" cy="144" r="6"/><circle cx="80" cy="160" r="6"/><circle cx="106" cy="166" r="6"/><circle cx="126" cy="176" r="5"/></g>''',
    'ball': f'''
 <circle cx="100" cy="100" r="88" fill="#5fa8d9" {W}/>
 <path d="M18 78q82 40 164 0" fill="none" stroke="#ffe27a" stroke-width="24"/>
 <path d="M22 130q78 38 156 0" fill="none" stroke="#f0776d" stroke-width="22"/>
 <circle cx="100" cy="100" r="88" fill="none" {W}/>
 <path d="M54 46q20-16 46-18" fill="none" stroke="#ffffff" stroke-width="10" stroke-linecap="round" opacity="0.8"/>''',
    # Things to wear (anchored by the code: head items on top, neck items below the face)
    'wear_party_hat': f'''
 <path d="M100 14 154 168H46Z" fill="#6fbfae" {W}/>
 <path d="M80 70l40 0M66 112h68M56 146h88" stroke="#fbe18a" stroke-width="10" stroke-linecap="round"/>
 <circle cx="100" cy="16" r="14" fill="#f0776d" {W}/>
 <path d="M42 170q58 18 116 0" fill="none" stroke="#f0776d" stroke-width="12" stroke-linecap="round"/>''',
    'wear_crown': f'''
 <path d="M30 150 22 56l44 40 34-58 34 58 44-40-8 94Z" fill="#f6cd5a" {W}/>
 <rect x="28" y="140" width="144" height="26" rx="10" fill="#e9b43f" {W}/>
 <circle cx="100" cy="112" r="12" fill="#ef7ea6" stroke="{INK}" stroke-width="4"/>
 <circle cx="58" cy="122" r="9" fill="#5fa8d9" stroke="{INK}" stroke-width="4"/>
 <circle cx="142" cy="122" r="9" fill="#7cc58a" stroke="{INK}" stroke-width="4"/>''',
    'wear_bow': f'''
 <path d="M100 100 28 58q-16-6-18 12v60q2 18 18 12Z" fill="#ef7ea6" {W}/>
 <path d="M100 100l72-42q16-6 18 12v60q-2 18-18 12Z" fill="#ef7ea6" {W}/>
 <path d="M34 78l30 20M166 78l-30 20" stroke="#ffc1d6" stroke-width="8" stroke-linecap="round"/>
 <rect x="80" y="76" width="40" height="48" rx="15" fill="#d9557f" {W}/>''',
    'wear_glasses': f'''
 <circle cx="58" cy="104" r="31" fill="#dff4fb" fill-opacity="0.45" stroke="#e0705f" stroke-width="7"/>
 <circle cx="142" cy="104" r="31" fill="#dff4fb" fill-opacity="0.45" stroke="#e0705f" stroke-width="7"/>
 <path d="M89 100q11-10 22 0" fill="none" stroke="#e0705f" stroke-width="7" stroke-linecap="round"/>
 <path d="M44 90q8-6 18-5M128 90q8-6 18-5" fill="none" stroke="#ffffff" stroke-width="5" stroke-linecap="round"/>''',
    'wear_scarf': f'''
 <path d="M18 66q82 40 164 0l6 30q-88 44-176 0Z" fill="#f0776d" {W}/>
 <path d="M120 92l10 78 34-6-12-80Z" fill="#f0776d" {W}/>
 <path d="M40 84l8-14M70 96l6-16M100 100v-18M130 96l-4-16M160 84l-8-14" stroke="#ffd0c0" stroke-width="6" stroke-linecap="round"/>
 <path d="M134 168v14M146 166v14M158 164v14" stroke="{INK}" stroke-width="5" stroke-linecap="round"/>''',
    'wear_wreath': f'''
 <path d="M14 120q86-50 172 0" fill="none" stroke="#7cb46b" stroke-width="14" stroke-linecap="round"/>
 <g stroke="{INK}" stroke-width="4">
  <circle cx="34" cy="108" r="17" fill="#f6cd5a"/><circle cx="68" cy="88" r="19" fill="#ef7ea6"/>
  <circle cx="100" cy="82" r="20" fill="#ffffff"/><circle cx="132" cy="88" r="19" fill="#9f93cf"/>
  <circle cx="166" cy="108" r="17" fill="#f6cd5a"/>
 </g>
 <g fill="#e9a13b"><circle cx="34" cy="108" r="6"/><circle cx="68" cy="88" r="7"/><circle cx="100" cy="82" r="7"/><circle cx="132" cy="88" r="7"/><circle cx="166" cy="108" r="6"/></g>''',
}


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    for name, body in ART.items():
        (OUT / f'{name}.svg').write_text(svg(body), encoding='utf-8')
    print(f'PET ART: {len(ART)} pictures in {OUT.relative_to(ROOT)}')


if __name__ == '__main__':
    main()
