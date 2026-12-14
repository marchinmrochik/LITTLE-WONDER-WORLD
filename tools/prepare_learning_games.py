"""Rounds for the two sound games, built from pictures that already have a spoken word in
both languages (animals, food, shapes, plants and the alphabet examples).

First sound: a target word, one picture that starts with the same sound and pictures that
start differently. English uses spelled onsets with the ambiguous ones left out (vowels,
"c" before e/i, digraphs); Ukrainian letters are read as sounds, iotated vowels left out.

Syllable claps: each word with its syllable count (Ukrainian: one syllable per vowel;
English: a reviewed table)."""
from pathlib import Path
import json

ROOT = Path(__file__).resolve().parents[1]

EN_SYLLABLES = {
    'cat': 1, 'dog': 1, 'cow': 1, 'pig': 1, 'sheep': 1, 'horse': 1, 'duck': 1, 'chicken': 2, 'rabbit': 2,
    'bear': 1, 'lion': 2, 'elephant': 3, 'apple': 2, 'banana': 3, 'carrot': 2, 'bread': 1, 'cheese': 1,
    'milk': 1, 'strawberry': 3, 'watermelon': 4, 'orange': 2, 'pear': 1, 'cucumber': 3, 'tomato': 3,
    'circle': 2, 'square': 1, 'triangle': 3, 'rectangle': 3, 'star': 1, 'heart': 1, 'tree': 1,
    'flower': 2, 'grass': 1, 'leaf': 1, 'seed': 1, 'root': 1, 'bush': 1, 'pine': 1, 'goat': 1,
    'house': 1, 'ice cream': 2, 'jelly': 2, 'kite': 1, 'moon': 1, 'nest': 1, 'queen': 1, 'sun': 1,
    'umbrella': 3, 'violin': 3, 'whale': 1, 'xylophone': 3, 'yo-yo': 2, 'zebra': 2,
}
UK_VOWELS = 'аеєиіїоуюя'


def load(name, key):
    return json.loads((ROOT / 'data' / 'game_content' / name).read_text(encoding='utf-8'))[key]


def pictures():
    voice = json.loads((ROOT / 'data/game_content/foundation.json').read_text(encoding='utf-8'))['voice']
    words = {'en': {}, 'uk': {}}
    for name, key in [('animals.json', 'animals'), ('foods.json', 'foods'), ('shapes.json', 'shapes'), ('world_plants.json', 'items')]:
        for e in load(name, key):
            if not e.get('illustration') or e.get('word_key') not in voice:
                continue
            for locale, text in (('en', e['english']), ('uk', e['ukrainian'])):
                if locale in voice[e['word_key']]:
                    words[locale].setdefault(text.lower(), {'word': text, 'key': e['word_key'], 'art': e['illustration']})
    alphabets = load('letters.json', 'alphabets')
    for locale in ('en', 'uk'):
        for e in alphabets[locale]:
            if e.get('example') and e.get('example_key') in voice and e.get('illustration'):
                words[locale].setdefault(e['example'].lower(), {'word': e['example'], 'key': e['example_key'], 'art': e['illustration']})
    # One picture per drawing, so a round never shows the same art twice.
    for locale in words:
        seen = {}
        for low, entry in sorted(words[locale].items()):
            seen.setdefault(entry['art'], (low, entry))
        words[locale] = {low: entry for low, entry in seen.values()}
    return words


def onset(word, locale):
    w = word.lower()
    if locale == 'uk':
        first = w[0]
        return None if first in 'яюєї' or not first.isalpha() else first
    if w[0] in 'aeiouy' or w[:2] in ('ch', 'sh', 'th', 'wh', 'ph', 'kn') or w[0] in 'xq':
        return None
    if w[0] == 'c':
        return None if w[1] in 'eiy' else 'k'
    if w[0] == 'g' and w[1] in 'eiy':
        return None
    return w[0]


def syllables(word, locale):
    if locale == 'uk':
        return sum(c in UK_VOWELS for c in word.lower())
    return EN_SYLLABLES.get(word.lower())


def main():
    words = pictures()
    first_sound = {'version': 1, 'locales': {}}
    claps = {'version': 1, 'locales': {}}
    for locale, table in words.items():
        groups = {}
        for low, entry in table.items():
            sound = onset(low, locale)
            if sound:
                groups.setdefault(sound, []).append(dict(entry, sound=sound))
        rounds = []
        for sound, members in sorted(groups.items()):
            if len(members) < 2:
                continue
            members.sort(key=lambda e: e['word'])
            for i, target in enumerate(members):
                match = members[(i + 1) % len(members)]
                rounds.append({'target': target, 'match': match, 'sound': sound})
        others = [dict(e, sound=onset(l, locale)) for l, e in table.items() if onset(l, locale)]
        first_sound['locales'][locale] = {'rounds': rounds, 'pool': sorted(others, key=lambda e: e['word'])}
        items = []
        for low, entry in sorted(table.items()):
            count = syllables(low, locale)
            if count and 1 <= count <= 4:
                items.append(dict(entry, syllables=count))
        claps['locales'][locale] = items
    for name, data in (('first_sound.json', first_sound), ('syllable_claps.json', claps)):
        (ROOT / 'data' / 'game_content' / name).write_text(json.dumps(data, ensure_ascii=False, indent=2) + '\n', encoding='utf-8', newline='\r\n')
    for locale in words:
        print(locale, 'first-sound rounds', len(first_sound['locales'][locale]['rounds']), 'clap words', len(claps['locales'][locale]))


if __name__ == '__main__':
    main()
