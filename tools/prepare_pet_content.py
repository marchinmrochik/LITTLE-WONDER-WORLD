"""Texts and voice jobs for the pet corner (friends' meadow), and retirement of the old
mini-modes' voices. Ukrainian lines avoid gendered past tense: friends can be he or she."""
import json
import re
import shutil
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
from prepare_depth_content import ROOT, plain, read, write  # noqa: E402

TEXTS = {
    'MEADOW_TITLE': ("Friends' meadow", 'Галявина друзів'),
}
VOICED = {
    'MEADOW_HINT': ('Stroke your friend, or pick something to do together.', 'Погладь друга або вибери, що робитимемо разом.'),
    'PET_MISSED': ("Hi! You're here at last!", 'Привіт! Нарешті ти тут!'),
    'PET_TICKLE': ('Hee hee, that tickles!', 'Хі-хі, лоскотно!'),
    'PET_LOVE': ('That feels so nice!', 'Як приємно!'),
    'PET_FEED_HINT': ('Drag a treat to your friend.', 'Перетягни смаколик до друга.'),
    'PET_YUM': ('Yum yum, tasty!', 'Ням-ням, смачно!'),
    'PET_FAVORITE': ('My favourite!', 'Моє найулюбленіше!'),
    'PET_FULL': ('My tummy is full. Thank you!', 'Животик повний. Дякую!'),
    'PET_WASH_SOAP': ('Rub your friend with the sponge to make bubbles.', 'Потри друга губкою, щоб була піна.'),
    'PET_WASH_RINSE': ('Now rinse the bubbles off with the shower.', 'Тепер змий піну душем.'),
    'PET_WASH_DONE': ('All clean and fluffy!', 'Чисто й пухнасто!'),
    'PET_BALL_HINT': ('Throw the ball with your finger.', 'Кинь м’ячик пальцем.'),
    'PET_CATCH': ('Got it! Throw it again!', 'Є! Кидай ще!'),
    'PET_DRESS_HINT': ('Pick something for your friend to wear.', 'Вибери, що вдягнути другові.'),
    'PET_DRESS_NICE': ('So pretty!', 'Яка краса!'),
    'PET_SLEEP': ('Shh... your friend is falling asleep. Tap the sun to wake up.', 'Тсс... друг засинає. Торкнися сонечка, щоб розбудити.'),
    'PET_WAKE': ('Good morning!', 'Доброго ранку!'),
}
OLD_PREFIXES = ('PET_MODE_',)
OLD_KEYS = {
    'PET_BALL', 'PET_FETCH_HINT', 'PET_FETCH_RUNNING', 'PET_FETCH_AGAIN', 'PET_RIBBON_HINT', 'PET_POND_HINT',
    'PET_HOP_HINT', 'PET_ACTIVITY_AGAIN', 'PET_HIDE_HINT', 'PET_WATER', 'PET_WATER_HINT', 'PET_RHYTHM_LISTEN',
    'PET_RHYTHM_HINT', 'PET_RHYTHM_REPEAT', 'PET_RHYTHM_RETRY', 'SPARKLE',
}
KEEP = {'PET_MODE_REPLAY'}


def retired(key):
    return key not in KEEP and (key in OLD_KEYS or key.startswith(OLD_PREFIXES))


def check_stress():
    source = (ROOT / 'tools' / 'ukrainian_pronunciation.py').read_text(encoding='utf-8')
    block = source.split("ACCENTED='''", 1)[1].split("'''", 1)[0]
    lexicon = {plain(w).lower().replace('’', "'").replace('ʼ', "'") for w in block.split()}
    missing = set()
    for _, uk in VOICED.values():
        for word in re.findall("[а-яіїєґА-ЯІЇЄҐ’ʼ']+", uk):
            low = word.lower().replace('’', "'").replace('ʼ', "'")
            if sum(c in 'аеєиіїоуюя' for c in low) > 1 and low not in lexicon:
                missing.add(low)
    return sorted(missing)


def main():
    en, uk = read('data/localization/en.json'), read('data/localization/uk.json')
    foundation, jobs = read('data/game_content/foundation.json'), read('data/game_content/voice_jobs.json')
    moved = 0
    for key in [k for k in list(en) if retired(k)]:
        en.pop(key, None)
        uk.pop(key, None)
    for key in [k for k in list(foundation['voice']) if retired(k)]:
        for locale, path in foundation['voice'].pop(key).items():
            source = ROOT / path.replace('res://', '')
            for file in (source, Path(str(source) + '.import')):
                if file.exists():
                    target = ROOT / '.local' / 'retired' / 'pet-v1' / 'voice' / locale / file.name
                    target.parent.mkdir(parents=True, exist_ok=True)
                    shutil.move(str(file), str(target))
                    moved += 1
    for locale in ('en', 'uk'):
        jobs[locale] = [e for e in jobs[locale] if not retired(e['key'])]
    for key, (english, ukrainian) in {**TEXTS, **VOICED}.items():
        en[key], uk[key] = english, plain(ukrainian)
    for key, (english, ukrainian) in VOICED.items():
        voice = {}
        for locale, text in (('en', english), ('uk', ukrainian)):
            file = f'assets/audio/voice/{locale}/{key.lower()}.wav'
            voice[locale] = 'res://' + file
            entry = next((e for e in jobs[locale] if e['key'] == key), None)
            if entry is None:
                jobs[locale].append({'key': key, 'text': text, 'file': file})
            else:
                entry.update({'text': text, 'file': file})
        foundation['voice'][key] = voice
    write('data/localization/en.json', en)
    write('data/localization/uk.json', uk)
    write('data/game_content/foundation.json', foundation)
    write('data/game_content/voice_jobs.json', jobs)
    print(f'PET CONTENT: {len(VOICED)} voiced keys per locale; {moved} old recordings moved to .local/retired/pet-v1')
    missing = check_stress()
    if missing:
        print('NEEDS STRESS:', ' '.join(missing))
        return 1
    return 0


if __name__ == '__main__':
    sys.exit(main())
