"""Bilingual text and voice jobs for the depth roadmap: skill levels, the expert level, the
daily path and the growing meadow. Idempotent; the audio is synthesized separately with
tools/generate_voice_pack.py --prefix ... (Piper models, no recordings).

Ukrainian lines avoid gendered past tense so every child hears a phrase that fits them."""
from pathlib import Path
import json
import re
import sys

ROOT = Path(__file__).resolve().parents[1]

TEXTS = {
    'EXPERT': ('Expert · 5–6 years', 'Знавець · 5–6 років'),
    'DIFFICULTY_HINT': ('The starting level for every game. With growing levels, each skill then finds its own level.',
                        'Початковий рівень для всіх ігор. Якщо рівні ростуть, кожна навичка далі знаходить свій рівень.'),
    'LEVEL_MODE': ('Levels', 'Рівні'),
    'LEVEL_AUTO': ('Grow with my child', 'Ростуть разом із дитиною'),
    'LEVEL_FIXED': ('Keep my choice', 'Лишити мій вибір'),
    'LEVEL_MODE_HINT': ('A skill goes up after two strong days in a row and quietly goes down after two hard ones.',
                        'Навичка підвищується після двох вдалих днів поспіль і тихо знижується після двох важких.'),
    'SKILLS_TITLE': ('Skill levels', 'Рівні навичок'),
    'SKILL_WORDS': ('Words', 'Слова'),
    'SKILL_LETTERS': ('Letters and sounds', 'Букви й звуки'),
    'SKILL_NUMBERS': ('Numbers and shapes', 'Числа й форми'),
    'SKILL_LOGIC': ('Thinking', 'Мислення'),
    'SKILL_MEMORY': ('Memory', "Пам'ять"),
    'SKILL_CREATIVE': ('Creating and moving', 'Творчість і рух'),
    'DAILY_BUTTON': ("Today's path", 'Стежинка дня'),
    'ALL_GAMES': ('All games', 'Усі ігри'),
    'DAILY_HINT': ('Tap a stone to play. A surprise waits at the end.', 'Натисни на камінчик, щоб грати. Наприкінці чекає сюрприз.'),
    'DAILY_ALL_GAMES': ('All games', 'Усі ігри'),
    'DAILY_TO_MEADOW': ('See it on the meadow', 'Подивитися на галявині'),
    'DAILY_SWAP_LABEL': ('Another game', 'Інша гра'),
    'DAILY_PROGRESS': ('{done} of {total}', '{done} з {total}'),
    'BREAK_HINT': ('Move with the fox or breathe with the balloon.', 'Рухайся з лисичкою або дихай із кулькою.'),
    'MAP_NUMBERS': ('Numbers', 'Числа'),
    'BOOK_SNOW_TITLE': ("Foxie's snowy day", 'Сніжний день лисички'),
    'BOOK_AUTUMN_TITLE': ("The hedgehog's autumn", 'Осінь їжачка'),
    'BOOK_NEST_TITLE': ('The little nest', 'Маленьке гніздечко'),
    'SKILLS_EASY': ('Going well: {skills}', 'Добре виходить: {skills}'),
    'SKILLS_PRACTICE': ('Worth practising: {skills}', 'Варто потренувати: {skills}'),
    'SKILLS_NOT_YET': ('Play a few games to see how each skill is going.', 'Пограйте кілька ігор, щоб побачити, як ідуть справи з кожною навичкою.'),
    'TIP_TITLE': ('Idea for this week, without a screen', 'Ідея на цей тиждень, без екрана'),
    'TIP_1': ('On a walk, count the red cars or the dogs you see together.', 'На прогулянці порахуйте разом червоні машини або собак.'),
    'TIP_2': ('Play "I spy" with first sounds: "I see something that starts with M".', 'Пограйте у «Я бачу»: «Бачу щось на звук М».'),
    'TIP_3': ('Clap the syllables of family names together: Ma-ri-a.', 'Плескайте склади імен рідних: Ма-рі-я.'),
    'TIP_4': ('Lay out spoons, forks and cups in a pattern and ask what comes next.', 'Викладіть ложки, виделки й чашки візерунком і запитайте, що далі.'),
    'TIP_5': ('Ask how a character in a bedtime story feels, and why.', 'Запитайте, що відчуває герой казки на ніч і чому.'),
    'TIP_6': ('Hide a toy under one of three cups, swap them and let your child find it.', 'Сховайте іграшку під одну з трьох чашок, переставте їх і дайте дитині знайти.'),
    'TIP_7': ('Tell the steps of a day in order: wake up, breakfast, walk, sleep.', 'Розкажіть кроки дня по порядку: прокинутися, сніданок, прогулянка, сон.'),
    'TIP_8': ('Draw together and name the colours and shapes you use.', 'Малюйте разом і називайте кольори та фігури.'),
    'CHILDREN': ('Children on this tablet', 'Діти на цьому планшеті'),
    'CHILDREN_HINT': ('Each child gets their own friend, levels, path and drawings.', 'У кожної дитини свій друг, рівні, стежинка й малюнки.'),
    'WHO_PLAYS': ('Who is playing?', 'Хто грає?'),
    'MUSIC_ECHO': ('Repeat after me', 'Повторюй'),
    'MUSIC_HINT_ECHO': ('Listen to the tune, then play it back', 'Послухай мелодію і зіграй її так само'),
    'ECHO_PROGRESS': ('Tune {current} of {total}', 'Мелодія {current} із {total}'),
}

VOICED = {
    'LEVEL_UP_WORDS': ('You know your words so well!', 'Ти вже чудово знаєш слова!'),
    'LEVEL_UP_LETTERS': ('You know letters and sounds so well!', 'Ти вже чудово знаєш букви й звуки!'),
    'LEVEL_UP_NUMBERS': ('You count so well!', 'Ти вже чудово рахуєш!'),
    'LEVEL_UP_LOGIC': ('You think so cleverly!', 'Ти так кмітливо міркуєш!'),
    'LEVEL_UP_MEMORY': ('You have a great memory!', "У тебе чудова пам'ять!"),
    'LEVEL_UP_CREATIVE': ('You create so beautifully!', 'Ти так гарно твориш!'),
    'LEVEL_UP_MORE': ('Now the games will be a little more interesting.', 'Тепер ігри будуть трохи цікавіші.'),
    'DAILY_TITLE': ("Today's path", 'Стежинка дня'),
    'DAILY_HELLO': ('Hello! Here is our little path for today. Shall we go?', 'Привіт! Ось наша стежинка на сьогодні. Ходімо?'),
    'DAILY_NEXT': ("Well done! Let's go to the next stone.", 'Чудово! Ходімо до наступного камінчика.'),
    'DAILY_SWAP': ("All right, let's play something else.", 'Добре, пограймо в щось інше.'),
    'DAILY_OPEN_SURPRISE': ('We walked the whole path! Open the surprise!', 'Ми пройшли всю стежинку! Відкривай сюрприз!'),
    'DAILY_SURPRISE': ('Look what appeared on our meadow!', 'Подивись, що з’явилося на нашій галявині!'),
    'BOOK_SNOW_1': ('One winter morning, soft snow fell on the meadow.', 'Одного зимового ранку на галявину тихо падав сніг.'),
    'BOOK_SNOW_2': ('Foxie rolled a big snowball, and then another one.', 'Лисичка скачала велику снігову грудку, а потім ще одну.'),
    'BOOK_SNOW_3': ('A carrot nose and a warm hat. Hello, snowman!', 'Морквяний ніс і тепла шапка. Привіт, сніговику!'),
    'BOOK_SNOW_4': ('Whee! Foxie slid down the hill on a sled.', 'Ух! Лисичка з’їхала з гірки на санчатах.'),
    'BOOK_SNOW_5': ('A little penguin came to play too.', 'Пограти прийшов і маленький пінгвін.'),
    'BOOK_SNOW_6': ('In the evening the stars came out. Good night! And that is the end.', 'Увечері засвітилися зірочки. На добраніч! Кінець.'),
    'BOOK_AUTUMN_1': ('Autumn came, and the leaves turned red and yellow.', 'Прийшла осінь, і листя стало червоним і жовтим.'),
    'BOOK_AUTUMN_2': ('A little hedgehog was looking for something to eat.', 'Маленький їжачок шукав, що б поїсти.'),
    'BOOK_AUTUMN_3': ('Look! Mushrooms under the tree.', 'Дивись! Під деревом гриби.'),
    'BOOK_AUTUMN_4': ('A squirrel shared some nuts with him.', 'Білочка поділилася з ним горішками.'),
    'BOOK_AUTUMN_5': ('The basket is full: a pumpkin, apples and nuts!', 'Кошик повний: гарбуз, яблука й горішки!'),
    'BOOK_AUTUMN_6': ('The hedgehog made a cozy bed of leaves. And that is the end.', 'Їжачок зробив собі м’яку постіль із листя. Кінець.'),
    'BOOK_NEST_1': ('In spring, a little bird came back home.', 'Навесні маленька пташка повернулася додому.'),
    'BOOK_NEST_2': ('She built a nest from little twigs.', 'Вона збудувала гніздечко з гілочок.'),
    'BOOK_NEST_3': ('Soon there was an egg in the nest.', 'Незабаром у гніздечку з’явилося яєчко.'),
    'BOOK_NEST_4': ('Crack! A little chick came out!', 'Трісь! Вилупилося маленьке пташеня!'),
    'BOOK_NEST_5': ('The meadow filled with flowers and butterflies.', 'Галявина наповнилася квітами й метеликами.'),
    'BOOK_NEST_6': ('Hello, spring! And that is the end.', 'Привіт, весно! Кінець.'),
    'ECHO_LISTEN': ('Listen to my tune.', 'Послухай мою мелодію.'),
    'ECHO_YOUR_TURN': ('Now you play it!', 'Тепер зіграй ти!'),
    'ECHO_AGAIN': ("Let's listen once more.", 'Послухаймо ще раз.'),
    'ECHO_LONGER': ('Yes! Now a longer one.', 'Так! А тепер довша.'),
    'ECHO_DONE': ('You are a real musician!', 'Ти справжній музикант!'),
    'WHO_PLAYS_SAY': ('Who is playing today? Tap your friend.', 'Хто сьогодні грає? Торкнися свого друга.'),
    'BREAK_TITLE': ('A little break', 'Перерва'),
    'BREAK_HELLO': ('Time for a little break! Shall we move or breathe?', 'Час на перерву! Порухаємося чи подихаємо?'),
    'MAP_SAY_NUMBERS': ('Numbers and shapes', 'Числа й форми'),
    'DAILY_ALL_DONE': ('Our path is done for today. See you tomorrow!', 'На сьогодні стежинку пройдено. До завтра!'),
}

# Existing on-screen labels and instructions that children could not read: their current text is
# kept and only a voice job is added (switch labels, friends' meadow games, game hints).
SPEAK_EXISTING = [
    'CLOTHES_SCARVES',
    'CLOTHES_BOOTS',
    'CLOTHES_HINT',
    'CLOTHES_RETRY',
    'CLOTHES_DONE',
    'TRAIL_BEE',
    'TRAIL_FROG',
    'TRAIL_BUTTERFLY',
    'TRAIL_HINT',
    'TRAIL_RESUME',
    'TRAIL_DONE'
]

RETIRED_VOICE = []


def plain(text):
    return text.replace('́', '')


def read(path):
    return json.loads((ROOT / path).read_text(encoding='utf-8'))


def write(path, data):
    target = ROOT / path
    newline = '\r\n' if b'\r\n' in target.read_bytes() else '\n'
    text = json.dumps(data, ensure_ascii=False, indent=2) + '\n'
    target.write_bytes(text.replace('\n', newline).encode('utf-8'))


def check_stress():
    """Every Ukrainian word with more than one vowel needs a reviewed stress mark."""
    source = (ROOT / 'tools' / 'ukrainian_pronunciation.py').read_text(encoding='utf-8')
    block = source.split("ACCENTED='''", 1)[1].split("'''", 1)[0]
    vowels = 'аеєиіїоуюя'
    lexicon = {plain(w).lower().replace('’', "'") for w in block.split()}
    missing = set()
    for _, uk in spoken().values():
        for word in re.findall("[а-яіїєґА-ЯІЇЄҐ’']+", uk):
            low = word.lower().replace('’', "'")
            if sum(c in vowels for c in low) > 1 and low not in lexicon:
                missing.add(low)
    return sorted(missing)


def spoken():
    en, uk = read('data/localization/en.json'), read('data/localization/uk.json')
    existing = {key: (en[key], uk[key]) for key in SPEAK_EXISTING}
    return {**VOICED, **existing}


PUZZLE_ADD = ['cow', 'pig', 'sheep', 'horse', 'duck', 'chicken']


def extend_puzzles():
    """Six farm animals join the puzzle pictures; their words and art already exist."""
    puzzles = read('data/game_content/puzzles.json')
    animals = {e['id']: e for e in read('data/game_content/animals.json')['animals']}
    have = {e['id'] for e in puzzles['puzzles']}
    puzzles['puzzles'] += [animals[i] for i in PUZZLE_ADD if i not in have]
    write('data/game_content/puzzles.json', puzzles)


def main():
    extend_puzzles()
    en, uk = read('data/localization/en.json'), read('data/localization/uk.json')
    foundation, jobs = read('data/game_content/foundation.json'), read('data/game_content/voice_jobs.json')
    for key, (english, ukrainian) in {**TEXTS, **VOICED}.items():
        en[key], uk[key] = english, plain(ukrainian)
    for key, (english, ukrainian) in spoken().items():
        voice = {}
        for locale, text in (('en', english), ('uk', ukrainian)):
            file = f'assets/audio/voice/{locale}/{key.lower()}.wav'
            voice[locale] = 'res://' + file
            entries = jobs[locale]
            entry = next((e for e in entries if e['key'] == key), None)
            if entry is None:
                entries.append({'key': key, 'text': text, 'file': file})
            else:
                entry.update({'text': text, 'file': file})
        foundation['voice'][key] = voice
    for key in RETIRED_VOICE:
        foundation['voice'].pop(key, None)
        for locale in ('en', 'uk'):
            jobs[locale] = [e for e in jobs[locale] if e['key'] != key]
    write('data/localization/en.json', en)
    write('data/localization/uk.json', uk)
    write('data/game_content/foundation.json', foundation)
    write('data/game_content/voice_jobs.json', jobs)
    print(f'DEPTH CONTENT: {len(TEXTS)} text keys, {len(spoken())} voiced keys per locale')
    missing = check_stress()
    if missing:
        print('NEEDS STRESS:', ' '.join(missing))
        return 1
    return 0


if __name__ == '__main__':
    sys.exit(main())
