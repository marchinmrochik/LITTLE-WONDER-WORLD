"""Project-original sound pack: interface sounds and calm music themes, synthesized in code.

Everything here is generated from numbers (sines, filtered noise, simple envelopes), so the
files carry no third-party rights. Output is 22050 Hz mono 16-bit WAV; Godot imports music
with QOA compression. Deterministic: the same script writes the same files.

Usage: python tools/generate_sound_pack.py [--only ID ...]
"""
from pathlib import Path
import json
import sys
import wave

import numpy as np

ROOT = Path(__file__).resolve().parents[1]
RATE = 22050
SFX_DIR = ROOT / 'assets' / 'audio' / 'sfx'
MUSIC_DIR = ROOT / 'assets' / 'audio' / 'music'
FOUNDATION = ROOT / 'data' / 'game_content' / 'foundation.json'


def t_axis(seconds):
    return np.arange(int(seconds * RATE)) / RATE


def midi(note):
    return 440.0 * 2 ** ((note - 69) / 12)


def env_ad(n, attack, decay_time):
    t = np.arange(n) / RATE
    a = np.clip(t / max(attack, 1e-4), 0, 1)
    return a * np.exp(-np.maximum(t - attack, 0) / max(decay_time, 1e-4))


def env_adsr(n, attack, release, sustain_level=1.0):
    t = np.arange(n) / RATE
    total = n / RATE
    a = np.clip(t / max(attack, 1e-4), 0, 1)
    r = np.clip((total - t) / max(release, 1e-4), 0, 1)
    return a * r * sustain_level




def lowpass_fast(x, cutoff):
    # Moving-average approximation, vectorized; good enough for noise colouring.
    width = max(1, int(RATE / max(cutoff, 1) / 2))
    kernel = np.ones(width) / width
    return np.convolve(x, kernel, mode='same')


def noise(n, seed):
    return np.random.default_rng(seed).uniform(-1, 1, n)


# ---------------------------------------------------------------- instruments

def bell(freq, seconds, decay=0.9, bright=0.35):
    t = t_axis(seconds)
    partials = [(1.0, 1.0), (2.0, bright * 0.6), (3.01, bright * 0.25), (4.17, bright * 0.12)]
    out = sum(a * np.sin(2 * np.pi * freq * r * t) * np.exp(-t * (1 + r) / (decay * 2.2)) for r, a in partials)
    return out * env_ad(len(t), 0.004, decay * 3)


def marimba(freq, seconds):
    t = t_axis(seconds)
    body = np.sin(2 * np.pi * freq * t) * np.exp(-t * 5.0)
    knock = 0.35 * np.sin(2 * np.pi * freq * 3.98 * t) * np.exp(-t * 28)
    return (body + knock) * env_ad(len(t), 0.003, 2.0)


def pluck(freq, seconds):
    t = t_axis(seconds)
    tone = sum(np.sin(2 * np.pi * freq * k * t) / k ** 1.3 * np.exp(-t * (3 + k * 1.6)) for k in range(1, 6))
    return tone * env_ad(len(t), 0.002, 3.0)


def keys(freq, seconds):
    t = t_axis(seconds)
    tone = np.sin(2 * np.pi * freq * t + 0.8 * np.sin(2 * np.pi * freq * t) * np.exp(-t * 3))
    tone += 0.25 * np.sin(2 * np.pi * freq * 2 * t)
    return tone * np.exp(-t * 1.6) * env_adsr(len(t), 0.01, 0.08)


def flute(freq, seconds):
    t = t_axis(seconds)
    vib = 1 + 0.004 * np.sin(2 * np.pi * 5.0 * t) * np.clip(t / 0.25, 0, 1)
    phase = 2 * np.pi * np.cumsum(freq * vib) / RATE
    tone = np.sin(phase) + 0.12 * np.sin(2 * phase) + 0.05 * np.sin(3 * phase)
    breath = lowpass_fast(noise(len(t), int(freq)), 3000) * 0.03
    return (tone + breath) * env_adsr(len(t), 0.06, 0.12)


def pad(freqs, seconds):
    t = t_axis(seconds)
    out = np.zeros(len(t))
    for f in freqs:
        for detune in (-0.7, 0.7):
            ph = 2 * np.pi * (f + detune) * t
            out += (np.sin(ph) + 0.18 * np.sin(2 * ph) + 0.06 * np.sin(3 * ph)) / len(freqs)
    return out * env_adsr(len(t), 0.35, 0.5)


def bass(freq, seconds):
    t = t_axis(seconds)
    tone = np.sin(2 * np.pi * freq * t) + 0.3 * np.sin(4 * np.pi * freq * t)
    return tone * env_adsr(len(t), 0.01, 0.12) * np.exp(-t * 1.2)


def shaker(seconds, seed):
    n = int(seconds * RATE)
    x = noise(n, seed)
    x = x - lowpass_fast(x, 4000)
    return x * env_ad(n, 0.004, 0.035) * 0.5


def soft_kick(seconds=0.25):
    t = t_axis(seconds)
    f = 90 * np.exp(-t * 18) + 45
    return np.sin(2 * np.pi * np.cumsum(f) / RATE) * np.exp(-t * 14)


def clap_sound(seed=3):
    n = int(0.18 * RATE)
    x = noise(n, seed)
    x = lowpass_fast(x, 5000) - lowpass_fast(x, 900)
    e = np.zeros(n)
    for start in (0, 0.012, 0.024):
        s = int(start * RATE)
        e[s:] += env_ad(n - s, 0.001, 0.03)
    return x * e * 0.9


# ---------------------------------------------------------------- sound effects

def place(buffer, sound, at):
    start = int(at * RATE)
    end = min(len(buffer), start + len(sound))
    buffer[start:end] += sound[:end - start]


def sfx_pick():
    t = t_axis(0.16)
    f = 420 + 520 * t / 0.16
    return np.sin(2 * np.pi * np.cumsum(f) / RATE) * env_ad(len(t), 0.004, 0.05)


def sfx_drop():
    t = t_axis(0.2)
    f = 260 * np.exp(-t * 8) + 120
    return np.sin(2 * np.pi * np.cumsum(f) / RATE) * env_ad(len(t), 0.002, 0.05)


def sfx_snap():
    out = np.zeros(int(0.3 * RATE))
    place(out, marimba(midi(79), 0.25) * 0.7, 0)
    place(out, marimba(midi(86), 0.25) * 0.6, 0.06)
    return out


def sfx_correct():
    out = np.zeros(int(1.0 * RATE))
    for i, note in enumerate((72, 76, 79, 84)):
        place(out, bell(midi(note), 0.8, 0.5) * 0.55, i * 0.085)
    return out


def sfx_try():
    # A soft, friendly "hmm": two low notes going down, never a buzzer.
    out = np.zeros(int(0.6 * RATE))
    place(out, marimba(midi(64), 0.4) * 0.6, 0)
    place(out, marimba(midi(60), 0.45) * 0.55, 0.14)
    return out


def sfx_hint():
    out = np.zeros(int(0.9 * RATE))
    for i, note in enumerate((88, 91, 95)):
        place(out, bell(midi(note), 0.6, 0.4, 0.2) * 0.35, i * 0.07)
    return out


def sfx_page():
    n = int(0.35 * RATE)
    x = lowpass_fast(noise(n, 11), 2500) - lowpass_fast(noise(n, 11), 300)
    t = np.arange(n) / RATE
    return x * np.sin(np.pi * t / (n / RATE)) ** 2 * 0.8


def sfx_star(step):
    note = (76, 79, 84)[step - 1]
    out = np.zeros(int(1.0 * RATE))
    place(out, bell(midi(note), 0.9, 0.6) * 0.6, 0)
    place(out, bell(midi(note + 12), 0.7, 0.4, 0.2) * 0.25, 0.03)
    return out


def sfx_confetti():
    n = int(1.1 * RATE)
    out = np.zeros(n)
    rng = np.random.default_rng(21)
    for i in range(14):
        note = rng.choice([84, 86, 88, 91, 93, 96])
        place(out, bell(midi(note), 0.35, 0.18, 0.15) * 0.22, 0.02 + i * 0.055)
    hiss = lowpass_fast(noise(n, 5), 7000) - lowpass_fast(noise(n, 5), 2500)
    return out + hiss * env_ad(n, 0.01, 0.25) * 0.15


def sfx_sticker():
    out = np.zeros(int(1.0 * RATE))
    place(out, sfx_pick() * 0.6, 0)
    for i, note in enumerate((79, 84, 88)):
        place(out, bell(midi(note), 0.7, 0.5) * 0.45, 0.1 + i * 0.07)
    return out


def sfx_whoosh():
    n = int(0.45 * RATE)
    x = noise(n, 13)
    t = np.arange(n) / RATE
    out = np.zeros(n)
    # Sweep the colour of the noise from dark to bright.
    for k, cut in enumerate((400, 900, 1800, 3200)):
        part = lowpass_fast(x, cut)
        w = np.exp(-((t - (0.08 + k * 0.08)) / 0.08) ** 2)
        out += part * w
    return out * 0.9


def sfx_bubble():
    t = t_axis(0.18)
    f = 300 + 900 * (t / 0.18) ** 1.5
    return np.sin(2 * np.pi * np.cumsum(f) / RATE) * env_ad(len(t), 0.005, 0.05) * 0.8


def sfx_drum():
    t = t_axis(0.45)
    f = 170 * np.exp(-t * 9) + 95
    body = np.sin(2 * np.pi * np.cumsum(f) / RATE) * np.exp(-t * 7)
    skin = lowpass_fast(noise(len(t), 17), 1800) * np.exp(-t * 30) * 0.4
    return body + skin


def sfx_boing():
    t = t_axis(0.5)
    f = 220 + 140 * np.sin(2 * np.pi * 9 * t) * np.exp(-t * 4)
    return np.sin(2 * np.pi * np.cumsum(f) / RATE) * env_ad(len(t), 0.003, 0.18)


def sfx_chalk():
    n = int(0.25 * RATE)
    x = lowpass_fast(noise(n, 19), 6000) - lowpass_fast(noise(n, 19), 1500)
    return x * env_adsr(n, 0.03, 0.08) * 0.5


def sfx_breath(rising):
    seconds = 3.5
    t = t_axis(seconds)
    base = 196.0
    glide = (1 + 0.5 * t / seconds) if rising else (1.5 - 0.5 * t / seconds)
    phase = 2 * np.pi * np.cumsum(base * glide) / RATE
    tone = np.sin(phase) + 0.3 * np.sin(1.5 * phase) + 0.15 * np.sin(2 * phase)
    air = lowpass_fast(noise(len(t), 23 if rising else 29), 1200) * 0.15
    shape = np.sin(np.pi * t / seconds) ** 1.5
    return (tone * 0.5 + air) * shape


def sfx_rain():
    n = int(2.5 * RATE)
    out = lowpass_fast(noise(n, 31), 4000) * 0.12
    rng = np.random.default_rng(37)
    for _ in range(60):
        at = rng.uniform(0, 2.4)
        place(out, sfx_bubble()[:int(0.08 * RATE)] * rng.uniform(0.05, 0.15), at)
    return out * env_adsr(n, 0.3, 0.6)


def sfx_wind():
    n = int(2.5 * RATE)
    x = lowpass_fast(noise(n, 41), 600)
    t = np.arange(n) / RATE
    return x * (0.5 + 0.5 * np.sin(2 * np.pi * 0.6 * t)) * env_adsr(n, 0.5, 0.8) * 2.0


def sfx_snow():
    out = np.zeros(int(2.0 * RATE))
    rng = np.random.default_rng(43)
    for i in range(10):
        place(out, bell(midi(rng.choice([91, 93, 96, 98, 100])), 0.5, 0.35, 0.1) * 0.15, i * 0.17)
    return out


def sfx_open():
    out = np.zeros(int(0.7 * RATE))
    place(out, sfx_bubble() * 0.5, 0)
    place(out, bell(midi(81), 0.6, 0.4) * 0.4, 0.08)
    return out


SFX = {
    'pick': sfx_pick, 'drop': sfx_drop, 'snap': sfx_snap, 'correct': sfx_correct, 'try': sfx_try,
    'hint': sfx_hint, 'page': sfx_page, 'star1': lambda: sfx_star(1), 'star2': lambda: sfx_star(2),
    'star3': lambda: sfx_star(3), 'confetti': sfx_confetti, 'sticker': sfx_sticker, 'whoosh': sfx_whoosh,
    'bubble': sfx_bubble, 'drum': sfx_drum, 'clap': clap_sound, 'boing': sfx_boing, 'chalk': sfx_chalk,
    'breathe_in': lambda: sfx_breath(True), 'breathe_out': lambda: sfx_breath(False), 'rain': sfx_rain,
    'wind': sfx_wind, 'snow': sfx_snow, 'open': sfx_open,
}


# ---------------------------------------------------------------- music

MAJOR = [0, 2, 4, 5, 7, 9, 11]
PENTA = [0, 2, 4, 7, 9]


def chord_notes(root, degree, scale=MAJOR):
    # Triad on a scale degree (0 = I) as MIDI notes.
    idx = [degree, degree + 2, degree + 4]
    return [root + scale[i % 7] + 12 * (i // 7) for i in idx]


RHYTHMS = [
    [(0, 1), (1, 1), (2, 2)],
    [(0, 1.5), (1.5, 0.5), (2, 1), (3, 1)],
    [(0, 2), (2, 1), (3, 1)],
    [(0, 1), (1, 0.5), (1.5, 0.5), (2, 2)],
    [(0, 3), (3, 1)],
    [(0, 0.5), (0.5, 0.5), (1, 1), (2, 1), (3, 1)],
]


def melody_bar(rng, root, chord, rhythm, register):
    notes = []
    tones = [n % 12 for n in chord]
    for at, length in rhythm:
        if rng.random() < 0.65:
            pc = rng.choice(tones)
        else:
            pc = (root + rng.choice(PENTA)) % 12
        notes.append((at, length, register + pc))
    return notes


THEMES = {
    # id: key root, bpm, beats per bar, progression (scale degrees), lead instrument, extras, seed
    'home': dict(root=60, bpm=94, beats=4, prog=[0, 4, 5, 3], lead='marimba', bass=True, perc='shaker', pad=True, seed=1),
    'creative': dict(root=65, bpm=78, beats=4, prog=[0, 2, 3, 4], lead='bell', bass=True, perc=None, pad=True, seed=2),
    'thinking': dict(root=67, bpm=104, beats=4, prog=[0, 5, 3, 4], lead='pluck', bass=True, perc='shaker+kick', pad=False, seed=3),
    'learning': dict(root=62, bpm=84, beats=4, prog=[0, 3, 5, 4], lead='keys', bass=True, perc=None, pad=True, seed=4),
    'lullaby': dict(root=63, bpm=66, beats=3, prog=[0, 3, 0, 4], lead='musicbox', bass=False, perc=None, pad=True, seed=5),
    'movement': dict(root=60, bpm=112, beats=4, prog=[0, 3, 4, 0], lead='flute', bass=True, perc='clap+kick', pad=False, seed=6),
}

LEADS = {
    'marimba': lambda f, s: marimba(f, s) * 0.55,
    'bell': lambda f, s: bell(f, max(s, 0.8), 0.9) * 0.45,
    'pluck': lambda f, s: pluck(f, max(s, 0.6)) * 0.5,
    'keys': lambda f, s: keys(f, s + 0.3) * 0.45,
    'musicbox': lambda f, s: bell(f * 2, max(s, 1.0), 0.7, 0.2) * 0.38,
    'flute': lambda f, s: flute(f, s) * 0.32,
}


def render_theme(spec, bars=24):
    rng = np.random.default_rng(spec['seed'])
    beat = 60.0 / spec['bpm']
    bar_len = beat * spec['beats']
    total = bars * bar_len
    tail = 3.0
    out = np.zeros(int((total + tail) * RATE))
    root = spec['root']
    # Phrase plan: A A B A, each 4 bars over the progression; A is reused for familiarity.
    phrases = {}
    plan = ['A', 'A', 'B', 'A', 'C', 'A'][: bars // 4]
    for p_index, label in enumerate(plan):
        if label not in phrases:
            bars_notes = []
            for b in range(4):
                chord = chord_notes(root, spec['prog'][b % len(spec['prog'])])
                rhythm = RHYTHMS[rng.integers(len(RHYTHMS))]
                if spec['beats'] == 3:
                    rhythm = [(a * 0.75, l * 0.75) for a, l in rhythm]
                register = 72 if label != 'B' else 76
                bars_notes.append(melody_bar(rng, root, chord, rhythm, register - 12 if spec['lead'] == 'musicbox' else register))
            phrases[label] = bars_notes
        for b in range(4):
            bar_index = p_index * 4 + b
            start = bar_index * bar_len
            degree = spec['prog'][b % len(spec['prog'])]
            chord = chord_notes(root, degree)
            # Leave every fourth phrase's last bar sparse so the loop breathes.
            for at, length, note in phrases[label][b]:
                if label == 'A' and p_index == len(plan) - 1 and b == 3 and at > 0:
                    continue
                place(out, LEADS[spec['lead']](midi(note), length * beat), start + at * beat)
            if spec['pad']:
                place(out, pad([midi(n - 12) for n in chord], bar_len + 0.4) * 0.2, start)
            if spec['bass']:
                bass_note = midi(chord[0] - 24)
                for k in range(0, spec['beats'], 2):
                    place(out, bass(bass_note, beat * 1.8) * 0.33, start + k * beat)
            perc = spec['perc'] or ''
            for k in range(spec['beats'] * 2):
                at = start + k * beat / 2
                if 'shaker' in perc:
                    place(out, shaker(0.12, bar_index * 16 + k) * (0.12 if k % 2 else 0.07), at)
                if 'kick' in perc and k % 4 == 0:
                    place(out, soft_kick() * 0.25, at)
                if 'clap' in perc and k % 4 == 2:
                    place(out, clap_sound(bar_index + k) * 0.18, at)
    # Seamless loop: fold the tail back onto the start.
    loop = out[: int(total * RATE)].copy()
    tail_part = out[int(total * RATE):]
    loop[: len(tail_part)] += tail_part
    return loop


def finish(x, peak=0.6, rms=None):
    x = x - np.mean(x)
    if rms is not None:
        current = np.sqrt(np.mean(x ** 2)) + 1e-9
        x = x * (rms / current)
    top = np.max(np.abs(x)) + 1e-9
    if top > peak:
        x = x * (peak / top)
    return x


def write(path, x):
    path.parent.mkdir(parents=True, exist_ok=True)
    data = (np.clip(x, -1, 1) * 32767).astype('<i2')
    with wave.open(str(path), 'wb') as f:
        f.setnchannels(1)
        f.setsampwidth(2)
        f.setframerate(RATE)
        f.writeframes(data.tobytes())


def update_foundation(sfx_ids, music_ids):
    raw = FOUNDATION.read_bytes()
    newline = '\r\n' if b'\r\n' in raw else '\n'
    data = json.loads(raw.decode('utf-8'))
    for sid in sfx_ids:
        data['sfx'][sid] = 'res://assets/audio/sfx/%s.wav' % sid
    for mid in music_ids:
        data['music'][mid] = 'res://assets/audio/music/%s.wav' % mid
    text = json.dumps(data, ensure_ascii=False, indent=2) + '\n'
    FOUNDATION.write_bytes(text.replace('\n', newline).encode('utf-8'))


def main(argv):
    only = set(argv[1:]) if argv[:1] == ['--only'] else None
    for sid, make in SFX.items():
        if only and sid not in only:
            continue
        write(SFX_DIR / (sid + '.wav'), finish(make(), peak=0.7))
        print('sfx', sid)
    for mid, spec in THEMES.items():
        if only and mid not in only:
            continue
        bars = 24 if spec['beats'] == 4 else 32
        write(MUSIC_DIR / (mid + '.wav'), finish(render_theme(spec, bars), peak=0.3, rms=0.045))
        print('music', mid)
    update_foundation(list(SFX), list(THEMES))
    return 0


if __name__ == '__main__':
    sys.exit(main(sys.argv[1:]))
