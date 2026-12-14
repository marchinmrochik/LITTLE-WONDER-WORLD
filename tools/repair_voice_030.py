"""Carrier-phrase speech repair, version 030 (PC-only, existing local models).

Short words are synthesized at the end of a natural carrier phrase in the SAME voice as the
game prompts ("This is the eye." / "Це око.") and cut at the model's own phoneme boundary,
so they keep sentence-final intonation and are not clipped. The EN "...in the basket." prompts
are re-rendered from IPA with an alternative vowel for "basket".
A candidate replaces a runtime clip only when independent ASR triage does not get worse
(and must improve unless the clip is a known defect). ASR is a review aid, not a listening
approval: every replaced clip stays marked listening_status=unreviewed.
"""
import argparse, hashlib, json, re, shutil, subprocess, sys, unicodedata, wave
from pathlib import Path
ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / 'tools'))
import letter_aligned as aligned
import ukrainian_pronunciation as ukp
import audit_spoken_words as asr
from voice_processing import normalize
np = aligned.np
OUT = ROOT / '.local/qa/voice-030'
EXE = ROOT / '.tools/whisper-cpp/Release/whisper-cli.exe'
MODEL = ROOT / '.tools/whisper-cpp/ggml-base.bin'
ALTERNATIVE_BASKET = ('bˈɑːskɪt', 'bˈæskɪt')

def read(path):
    return json.loads(Path(path).read_text(encoding='utf-8'))

def write_json(path, data):
    target = Path(path)
    newline = '\r\n' if target.exists() and b'\r\n' in target.read_bytes() else '\n'
    target.write_bytes((json.dumps(data, ensure_ascii=False, indent=2) + '\n').replace('\n', newline).encode('utf-8'))

def digest(path):
    return hashlib.sha256(Path(path).read_bytes()).hexdigest()

def cer(expected, actual):
    a = expected.replace(' ', ''); b = actual.replace(' ', '')
    row = list(range(len(b) + 1))
    for i, ch in enumerate(a, 1):
        current = [i]
        for j, other in enumerate(b, 1):
            current.append(min(current[-1] + 1, row[j] + 1, row[j - 1] + (ch != other)))
        row = current
    return round(row[-1] / max(1, len(a)), 3)

def score(text, locale, transcript):
    expected = asr.normalized(text, locale); actual = asr.normalized(transcript, locale)
    return {'transcript': transcript, 'wer': asr.word_error_rate(expected, actual), 'cer': cer(expected, actual), 'match': expected == actual and bool(actual)}

def rank(locale, result):
    # Ukrainian ASR often splits words, so characters decide there; words decide for English.
    return (result['cer'], result['wer']) if locale == 'uk' else (result['wer'], result['cer'])

CARRIERS = {'en': ['This is the', 'Look at the', 'I can see the', 'Here is the'], 'uk': ['Це', 'Ось', 'Дивись,', 'Я бачу']}

def carrier_with(locale, text, prefix_text):
    word = text.strip()
    word = word if word.endswith('.') else word + '.'
    if locale == 'uk':
        return ukp.phonemes(prefix_text) + ' ', ukp.phonemes(word)
    return aligned.ipa(prefix_text) + ' ', aligned.ipa(word)

def carrier(locale, text):
    word = text.strip()
    if locale == 'uk':
        return ukp.phonemes('Це') + ' ', ukp.phonemes(word if word.endswith('.') else word + '.')
    if re.search(r'^(Red|Blue|Yellow|Green|Orange|Pink|Purple|Brown)\.?$', word):
        prefix = 'It is'
    elif re.search(r'^(One|Two|Three|Four|Five|Six|Seven|Eight|Nine|Ten|Zero)\.?$', word):
        prefix = 'Number'
    else:
        prefix = 'This is the'
    return aligned.ipa(prefix) + ' ', aligned.ipa(word if word.endswith('.') else word + '.')

def synthesize(locale, prefix, target, path, length=1.12):
    session, config, duration_name = aligned.model(locale)
    symbols = prefix + target
    ids = [1, 0]; start = None
    for index, symbol in enumerate(symbols):
        if index == len(prefix):
            start = len(ids)
        if symbol not in config['phoneme_id_map']:
            raise ValueError(f'Unknown phoneme {symbol!r}')
        ids.extend(config['phoneme_id_map'][symbol]); ids.append(0)
    ids.append(2)
    if start is None:
        start = 2
    feeds = {'input': np.asarray([ids], dtype=np.int64), 'input_lengths': np.asarray([len(ids)], dtype=np.int64),
             'scales': np.asarray([.35, length, .4], dtype=np.float32), 'letter_duration_mask': np.ones((1, 1, len(ids)), dtype=np.float32)}
    output, durations = session.run([session.get_outputs()[0].name, duration_name], feeds)
    audio = output.reshape(-1); durations = durations.reshape(-1)
    hop = len(audio) / sum(durations)
    rate = config['audio']['sample_rate']
    left = 0 if not prefix else max(0, int(sum(durations[:start]) * hop) - int(rate * .02))
    clip = audio[left:]
    gain = 32767 / max(.01, float(np.max(np.abs(audio))))
    pcm = np.clip(clip * gain, -32767, 32767).astype('<i2')
    path.parent.mkdir(parents=True, exist_ok=True)
    with wave.open(str(path), 'wb') as f:
        f.setnchannels(1); f.setsampwidth(2); f.setframerate(rate); f.writeframes(pcm.tobytes())
    normalize(path)
    with wave.open(str(path), 'rb') as f:
        seconds = f.getnframes() / f.getframerate()
    if not .2 <= seconds <= 8:
        raise ValueError(f'{path.name}: duration {seconds:.2f}s')
    return round(seconds, 3)

def transcribe(locale, paths):
    if not paths:
        return {}
    staged = []
    for path in paths:
        target = OUT / 'pcm' / locale / (path.stem + '.wav')
        asr.pcm(path, target); staged.append(target)
    result = {}
    for start in range(0, len(staged), 24):
        batch = staged[start:start + 24]
        command = [str(EXE), '-m', str(MODEL), '-l', locale, '-t', '4', '-mc', '0', '-ac', '0', '-bs', '3', '-bo', '1', '-nf', '-ng', '-oj', '-nt'] + [str(p) for p in batch]
        process = subprocess.run(command, capture_output=True, timeout=900)
        if process.returncode:
            raise RuntimeError('ASR failed: ' + process.stderr.decode(errors='replace')[-400:])
        for item in batch:
            data = read(str(item) + '.json')
            result[item.stem] = ' '.join(s['text'].strip() for s in data.get('transcription', [])).strip()
    return result

def main():
    parser = argparse.ArgumentParser(); parser.add_argument('--apply', action='store_true'); args = parser.parse_args()
    manifest_path = ROOT / 'assets/audio/voice/manifest.json'
    manifest = read(manifest_path)
    report = {c['id']: c for c in read(ROOT / '.local/qa/voice-asr/asr.json')['clips']}
    protected = set(read(ROOT / 'tools/voice_clip_overrides.json')['clips'])
    pins_path = ROOT / 'tools/voice_repair_pins.json'; pins = read(pins_path)
    plans = []
    for clip in manifest['clips']:
        ident = clip['locale'] + ':' + clip['key']
        if ident in protected or aligned.is_letter(clip['key']):
            continue
        old = report.get(ident)
        if old is None or old.get('sha256') != clip['sha256']:
            old_score = None
        else:
            old_score = score(clip['text'], clip['locale'], old['transcript'])
        single = len(asr.normalized(clip['text'], clip['locale']).split()) == 1
        body = clip['key'].startswith('WORLD_BODY_') and clip['key'].endswith('_WORD')
        new_word = clip['key'].startswith('WONDER_WORD_') or (clip['key'].startswith('WONDER_ZONE_') and single)
        weak = old_score is not None and (not old_score['match'] if clip['locale'] == 'en' else old_score['cer'] > .34)
        variants = []
        if single and (body or new_word or weak):
            variants.append('carrier')
        if clip['locale'] == 'en' and clip['key'].startswith('COUNT_PUT_'):
            variants += ['sentence', 'sentence_basket']
        if variants:
            plans.append((clip, old_score, variants, body or new_word))
    print(f'REPAIR 030: {len(plans)} clips with candidates', flush=True)
    produced = {'en': [], 'uk': []}; meta = {}
    for clip, old_score, variants, known in plans:
        locale = clip['locale']
        for variant in variants:
            stem = clip['key'].lower() + '--' + variant
            path = OUT / 'candidates' / locale / (stem + '.wav')
            if variant == 'carrier':
                prefix, target = carrier(locale, clip['text'])
            else:
                prefix, target = '', aligned.ipa(clip['text'])
                if variant == 'sentence_basket':
                    target = target.replace(*ALTERNATIVE_BASKET)
            try:
                seconds = synthesize(locale, prefix, target, path)
            except ValueError as error:
                print('skip', locale, clip['key'], variant, error); continue
            produced[locale].append(path)
            meta[(locale, stem)] = {'variant': variant, 'seconds': seconds, 'phonemes': prefix + target, 'path': path}
    heard = {}
    for locale in ('en', 'uk'):
        heard[locale] = transcribe(locale, produced[locale])
    decisions = []
    for clip, old_score, variants, known in plans:
        locale = clip['locale']; best = None
        for variant in variants:
            stem = clip['key'].lower() + '--' + variant
            if (locale, stem) not in meta or stem not in heard[locale]:
                continue
            candidate = {**meta[(locale, stem)], **score(clip['text'], locale, heard[locale][stem])}
            if best is None or rank(locale, candidate) < rank(locale, best):
                best = candidate
        if best is None:
            continue
        before = old_score or {'wer': 9, 'cer': 9, 'match': False, 'transcript': ''}
        first, second = rank(locale, best), rank(locale, before)
        better = first[0] < second[0] - (.05 if locale == 'uk' else 0) or (first[0] == second[0] and first[1] < second[1] - .05)
        not_worse = first[0] <= second[0] + (.05 if locale == 'uk' else 0)
        accept = better or (known and not_worse)
        decisions.append({'id': locale + ':' + clip['key'], 'text': clip['text'], 'accept': accept, 'variant': best['variant'],
                          'before': before, 'after': {k: best[k] for k in ('transcript', 'wer', 'cer', 'match')}, 'seconds': best['seconds'],
                          'candidate': str(best['path'].relative_to(ROOT)), 'phonemes': best['phonemes']})
    OUT.mkdir(parents=True, exist_ok=True)
    write_json(OUT / 'report.json', {'version': 1, 'note': 'ASR triage only; human listening still required.', 'decisions': decisions})
    accepted = [d for d in decisions if d['accept']]
    print(f'REPAIR 030: {len(accepted)} accepted of {len(decisions)} compared', flush=True)
    for d in decisions:
        print(('ACCEPT ' if d['accept'] else 'keep   ') + f"{d['id']:34} {d['before']['transcript']!r:30} -> {d['after']['transcript']!r}", flush=True)
    if not args.apply:
        return
    backup = ROOT / '.local/voice-backup/pre-030'
    for d in accepted:
        locale, key = d['id'].split(':', 1)
        clip = next(c for c in manifest['clips'] if c['locale'] == locale and c['key'] == key)
        source = ROOT / clip['file']
        saved = backup / clip['file']
        if not saved.exists():
            saved.parent.mkdir(parents=True, exist_ok=True); shutil.copy2(source, saved)
        shutil.copy2(ROOT / d['candidate'], source)
        clip['sha256'] = digest(source); clip['seconds'] = d['seconds']
        clip['voice_repair'] = {'method': 'repair030 ' + d['variant'], 'model': 'en_GB-cori-high.onnx' if locale == 'en' else 'uk_UA-tetiana-high.onnx',
                                'phonemes': d['phonemes'], 'listening_status': 'unreviewed',
                                'asr_before': d['before']['transcript'], 'asr_after': d['after']['transcript']}
        if d['id'] in pins['clips']:
            pins['clips'][d['id']].update({'sha256': clip['sha256'], 'variant': 'repair030', 'listening_status': 'unreviewed'})
    write_json(manifest_path, manifest)
    write_json(pins_path, pins)
    print(f'REPAIR 030 APPLIED: {len(accepted)} clips; originals in {backup.relative_to(ROOT)}', flush=True)

def second_pass(apply):
    """Try several carriers and speaking rates for words that are still weak, and let the
    pre-030 original compete too, so a repair can never stay worse than what it replaced."""
    manifest_path = ROOT / 'assets/audio/voice/manifest.json'
    manifest = read(manifest_path)
    now = {c['id']: c for c in read(ROOT / '.local/qa/voice-asr/asr.json')['clips']}
    first = {d['id']: d for d in read(OUT / 'report.json')['decisions']}
    pins_path = ROOT / 'tools/voice_repair_pins.json'; pins = read(pins_path)
    backup = ROOT / '.local/voice-backup/pre-030'
    plans = []
    for clip in manifest['clips']:
        ident = clip['locale'] + ':' + clip['key']
        if ident not in first or ident not in now or now[ident]['sha256'] != clip['sha256']:
            continue
        current = score(clip['text'], clip['locale'], now[ident]['transcript'])
        if current['match'] and current['cer'] == 0:
            continue
        if len(asr.normalized(clip['text'], clip['locale']).split()) != 1:
            continue
        plans.append((clip, current))
    print(f'REPAIR 030 PASS 2: {len(plans)} words', flush=True)
    produced = {'en': [], 'uk': []}; meta = {}
    for clip, current in plans:
        locale = clip['locale']
        for index, prefix_text in enumerate(CARRIERS[locale]):
            for length in (1.12, 1.3):
                stem = f"{clip['key'].lower()}--p2-{index}-{int(length * 100)}"
                path = OUT / 'pass2' / locale / (stem + '.wav')
                prefix, target = carrier_with(locale, clip['text'], prefix_text)
                try:
                    seconds = synthesize(locale, prefix, target, path, length)
                except ValueError as error:
                    print('skip', clip['key'], error); continue
                produced[locale].append(path)
                meta[(locale, stem)] = {'variant': f'carrier "{prefix_text}" x{length}', 'seconds': seconds, 'phonemes': prefix + target, 'path': path}
    heard = {locale: transcribe(locale, produced[locale]) for locale in ('en', 'uk')}
    decisions = []
    for clip, current in plans:
        locale = clip['locale']; ident = locale + ':' + clip['key']
        original_file = backup / clip['file']
        pool = [{'variant': 'current', **current}]
        if original_file.exists() and first[ident]['before']['transcript']:
            pool.append({'variant': 'original', **score(clip['text'], locale, first[ident]['before']['transcript']), 'path': original_file})
        for (loc, stem), info in meta.items():
            if loc == locale and stem.startswith(clip['key'].lower() + '--p2-') and stem in heard[locale]:
                pool.append({**info, **score(clip['text'], locale, heard[locale][stem])})
        # A different speaker (the old LJ Speech body words) is itself a defect: on a tie the main voice wins.
        other_voice = 'ljspeech' in str(clip.get('voice_repair', {}).get('model', ''))
        best = min(pool[1:] or pool, key=lambda c: rank(locale, c))
        if best['variant'] == 'current' or rank(locale, best) > rank(locale, pool[0]) or (rank(locale, best) == rank(locale, pool[0]) and not other_voice):
            continue
        decisions.append({'id': ident, 'variant': best['variant'], 'before': current['transcript'], 'after': best['transcript'], 'best': best})
        print(f"PASS2 {ident:34} {current['transcript']!r:24} -> {best['transcript']!r} ({best['variant']})", flush=True)
    print(f'REPAIR 030 PASS 2: {len(decisions)} improved', flush=True)
    if not apply:
        return
    for decision in decisions:
        locale, key = decision['id'].split(':', 1)
        clip = next(c for c in manifest['clips'] if c['locale'] == locale and c['key'] == key)
        best = decision['best']; target = ROOT / clip['file']
        shutil.copy2(best['path'], target)
        clip['sha256'] = digest(target)
        with wave.open(str(target), 'rb') as f:
            clip['seconds'] = round(f.getnframes() / f.getframerate(), 3)
        if best['variant'] == 'original':
            clip['voice_repair'] = {'method': 'pre-030 recording restored', 'listening_status': 'unreviewed'}
        else:
            clip['voice_repair'] = {'method': 'repair030 ' + best['variant'], 'model': 'en_GB-cori-high.onnx' if locale == 'en' else 'uk_UA-tetiana-high.onnx',
                                    'phonemes': best['phonemes'], 'listening_status': 'unreviewed', 'asr_before': decision['before'], 'asr_after': best['transcript']}
        if decision['id'] in pins['clips']:
            pins['clips'][decision['id']].update({'sha256': clip['sha256'], 'variant': 'repair030' if best['variant'] != 'original' else 'repair028'})
    write_json(manifest_path, manifest)
    write_json(pins_path, pins)
    print(f'REPAIR 030 PASS 2 APPLIED: {len(decisions)} clips', flush=True)

if __name__ == '__main__':
    if '--pass2' in sys.argv:
        second_pass('--apply' in sys.argv)
    else:
        main()
