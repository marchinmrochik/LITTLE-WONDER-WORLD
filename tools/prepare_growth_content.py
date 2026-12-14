"""Bilingual text and voice jobs for the growth roadmap: effort praise, gentle retries,
animal voices and the new games. Idempotent; voice audio is generated separately with
tools/generate_voice_pack.py --prefix ... (synthesized voices, no recordings).

Ukrainian lines avoid gendered past tense ("ти зробив/зробила") so every child hears
a phrase that fits them."""
from pathlib import Path
import json
import sys

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / 'tools'))


def read(path):
    return json.loads((ROOT / path).read_text(encoding='utf-8'))


def write(path, data):
    target = ROOT / path
    newline = '\r\n' if b'\r\n' in target.read_bytes() else '\n'
    text = json.dumps(data, ensure_ascii=False, indent=2) + '\n'
    target.write_bytes(text.replace('\n', newline).encode('utf-8'))


# Praise for effort and strategy, not for being clever (process praise).
PRAISE = [
    ('You worked hard on that!', 'Яке старання! Чудово!'),
    ('You kept trying, and you did it!', 'Ти не здаєшся, і все вийшло!'),
    ('Careful work! Well done.', 'Акуратна робота! Молодець!'),
    ('You looked closely. Great!', 'Ти уважно дивишся. Чудово!'),
    ('Slow and careful. Lovely!', 'Повільно і точно. Гарно!'),
    ('Nice and neat!', 'Рівно і гарно!'),
    ('You tried again, and it worked!', 'Ще одна спроба, і вийшло!'),
    ('Good thinking!', 'Гарна думка!'),
    ('Step by step. Well done!', 'Крок за кроком. Молодець!'),
    ('That was a good try, and you got it!', 'Гарна спроба, і правильно!'),
]

# A wrong answer is never a failure: look again, with a friendly voice.
RETRY = [
    ("Let's look again.", 'Подивімося ще раз.'),
    ('Almost! Try another one.', 'Майже! Спробуй інше.'),
    ('Not this one. Look again.', 'Не це. Подивися ще.'),
    ("Good try! Let's try again.", 'Гарна спроба! Ще раз?'),
]

ANIMAL_SAY = {
    'cat': ('The cat says meow!', 'Кіт каже: мяу!'),
    'dog': ('The dog says woof woof!', 'Песик каже: гав-гав!'),
    'cow': ('The cow says moo!', 'Корова каже: му-у!'),
    'pig': ('The pig says oink oink!', 'Свинка каже: хрю-хрю!'),
    'sheep': ('The sheep says baa!', 'Овечка каже: бе-е!'),
    'horse': ('The horse says neigh!', 'Конячка каже: і-го-го!'),
    'duck': ('The duck says quack quack!', 'Качечка каже: кря-кря!'),
    'chicken': ('The hen says cluck cluck!', 'Курочка каже: ко-ко-ко!'),
    'rabbit': ('The bunny goes sniff sniff!', 'Зайчик нюхає: нюх-нюх!'),
    'bear': ('The bear growls!', 'Ведмідь гарчить!'),
    'lion': ('The lion says roar!', 'Лев гарчить: р-р-р!'),
    'elephant': ('The elephant trumpets!', 'Слон сурмить: ту-ру-ру!'),
}

TEXTS = {
    'STICKERS_HINT': ('Finish a game to get its sticker', 'Пройди гру, і отримаєш наліпку'),
    'FIRST_SOUND_HINT': ('Find a picture that starts with the same sound', 'Знайди малюнок, що починається з того ж звуку'),
    'CLAPS_HINT': ('Tap the drum for every part of the word', 'Стукни в барабан на кожен склад'),
    'CLAPS_READY': ('Ready!', 'Готово!'),
    'PATTERN_HINT': ('Finish the pattern', 'Продовж візерунок'),
    'SEQ_HINT': ('Put the pictures in order', 'Склади малюнки по порядку'),
    'MOVE_HINT': ('Stand up and move along', 'Встань і рухайся разом'),
    'MOVE_START': ("Let's move!", 'Почнімо!'),
    'BREATHE_HINT': ('Breathe slowly with the balloon', 'Дихай повільно разом із кулькою'),
    'BREATHE_START': ('Start', 'Почати'),
    'PLAY_TODAY': ('Played today: {minutes} min', 'Гра сьогодні: {minutes} хв'),
    'PLAY_LIMIT': ('Play limit', 'Обмеження гри'),
    'PLAY_LIMIT_OFF': ('Off', 'Вимкнено'),
    'PLAY_LIMIT_MINUTES': ('{minutes} min', '{minutes} хв'),
    'PLAY_LIMIT_HINT': ('When time is up, the friend falls asleep with a lullaby. Hold the button to let your child play on. WHO advises at most one hour of screen time a day for children under five.', 'Коли час мине, друг засинає під колискову. Щоб дозволити гратися далі, утримуйте кнопку. ВООЗ радить дітям до п’яти років не більше години екранного часу на день.'),
    'REST_PARENT': ('Grown-up: hold to keep playing', 'Дорослим: утримуйте, щоб гратися далі'),
    'FEEL_HINT': ('Find the face that shows the feeling', 'Знайди обличчя з таким почуттям'),
    'BOOKS_HINT': ('Pick a book and tap the wiggling picture', 'Обери книжку й торкнися малюнка, що ворушиться'),
    'BOOKS_SHELF': ('All books', 'Усі книжки'),
    'BOOK_RAIN_TITLE': ('Foxie and the rain', 'Лисичка і дощ'),
    'BOOK_SEED_TITLE': ('The little seed', 'Маленька насінинка'),
    'BOOK_PARTY_TITLE': ("Foxie's birthday", 'День народження лисички'),
    'FRIEND_DONE': ('Done!', 'Готово!'),
    'MAP_ALL': ('All', 'Усе'),
    'MAP_WORDS': ('Words', 'Слова'),
    'MAP_LETTERS': ('Letters', 'Букви'),
    'MAP_THINKING': ('Thinking', 'Думаємо'),
    'MAP_CREATING': ('Creating', 'Творимо'),
}
VOICED = {
    'STICKERS_TITLE': ('My stickers', 'Мої наліпки'),
    'STICKER_NEW': ('You got a new sticker!', 'У тебе нова наліпка!'),
    'STICKERS_LOCKED': ('Play this game to get this sticker.', 'Зіграй у цю гру, і наліпка буде твоя.'),
    # Short chip labels are shown; MAP_SAY_* are the longer spoken names (one-word clips were unclear).
    'MAP_SAY_ALL': ('All the games', 'Усі наші ігри'),
    'MAP_SAY_WORDS': ('Games with English words', 'Ігри з англійськими словами'),
    'MAP_SAY_LETTERS': ('Letters, sounds and numbers', 'Букви, звуки й числа'),
    'MAP_SAY_THINKING': ('Games for thinking', 'Ігри, де треба подумати'),
    'MAP_SAY_CREATING': ("Let's create together", 'Творимо разом'),
    'FIRST_SOUND_TITLE': ('Sound meadow', 'Звукова галявина'),
    'FIRST_SOUND_ASK': ('Find a picture that starts with the same sound as', 'Знайди малюнок, що починається з того ж звуку, що й'),
    'FIRST_SOUND_DONE': ('You can hear the first sounds!', 'Ти чуєш перші звуки!'),
    'CLAPS_TITLE': ('Clap the syllables', 'Плескаємо склади'),
    'CLAPS_ASK': ('Tap the drum for every part of this word.', 'Стукни в барабан на кожен склад цього слова.'),
    'CLAPS_LISTEN': ('Listen and count with the drum.', 'Послухай і порахуй разом із барабаном.'),
    'CLAPS_DONE': ('Great clapping!', 'Чудово стукаєш!'),
    'PATTERN_TITLE': ('What comes next?', 'Що далі?'),
    'PATTERN_ASK': ('What comes next? Finish the pattern.', 'Що буде далі? Продовж візерунок.'),
    'PATTERN_DONE': ('You finished every pattern!', 'Усі візерунки складено!'),
    'SEQ_TITLE': ('What happens first?', 'Що спочатку?'),
    'SEQ_ASK': ('What happens first? Tap the pictures in order.', 'Що буває спочатку? Натискай малюнки по порядку.'),
    'SEQ_DONE': ('Every story is in order!', 'Усі історії складено!'),
    'SEQ_STORY_PLANT': ('First a seed, then a sprout, and then a flower!', 'Спочатку насінинка, потім паросток, а потім квітка!'),
    'SEQ_STORY_SNOWMAN': ('One snowball, two snowballs, and a snowman!', 'Одна грудка, дві грудки, і ось сніговик!'),
    'SEQ_STORY_DAY': ('Morning, day, evening, and night!', 'Ранок, день, вечір і ніч!'),
    'SEQ_STORY_ICECREAM': ('Three scoops, two, one, and all gone. Yum!', 'Три кульки, дві, одна, і все. Смакота!'),
    'SEQ_STORY_EGG': ('An egg cracks, and out comes a little chick!', 'Яйце тріснуло, і вилупилося курчатко!'),
    'SEQ_STORY_BALLOON': ('Blow and blow, and the balloon gets bigger!', 'Дмухаємо, і кулька стає дедалі більшою!'),
    'SEQ_STORY_CAKE': ('Blow out the candle, cut a slice, and eat it all!', 'Задмухнули свічку, відрізали шматочок, і все з’їли!'),
    'MOVE_TITLE': ('Move with the fox', 'Рухайся з лисичкою'),
    'MOVE_INTRO': ("Let's move! Stand up and do what I show.", 'Рухаймося! Встань і роби, як я покажу.'),
    'MOVE_JUMP': ('Jump like a bunny! Hop, hop, hop!', 'Стрибай, як зайчик! Стриб, стриб!'),
    'MOVE_STRETCH': ('Stretch up high like a tall tree!', 'Потягнися вгору, як високе дерево!'),
    'MOVE_STOMP': ('Stomp like a big elephant!', 'Тупай, як великий слон!'),
    'MOVE_FLAP': ('Flap your wings like a duck!', 'Махай крильцями, як качечка!'),
    'MOVE_SPIN': ('Turn around slowly like a leaf!', 'Покружляй повільно, як листочок!'),
    'MOVE_REST': ('Now curl up and rest like a cat.', 'А тепер згорнися й відпочинь, як котик.'),
    'MOVE_DONE': ('Great moving! Well done.', 'Чудово порухалися! Молодець!'),
    'BREATHE_TITLE': ('Breathe with the balloon', 'Дихаємо з кулькою'),
    'BREATHE_INTRO': ("Let's breathe slowly together. Press start.", 'Подихаймо повільно разом. Натисни кнопку старту.'),
    'BREATHE_IN': ('Breathe in slowly.', 'Повільно вдихай носиком.'),
    'BREATHE_OUT': ('And now breathe out.', 'А тепер повільно видихай.'),
    'BREATHE_DONE': ('You feel calm and cozy. Well done!', 'Спокійно й затишно. Молодець!'),
    'REST_TIME': ("Time for a little rest. Let's play again later!", 'Час трохи відпочити. Пограємо потім!'),
    'FEEL_TITLE': ('How do friends feel?', 'Як почуваються друзі?'),
    'FEEL_FIND_HAPPY': ('Who feels happy?', 'Знайди, хто радіє.'),
    'FEEL_FIND_SAD': ('Who feels sad?', 'Знайди, кому сумно.'),
    'FEEL_FIND_ANGRY': ('Who feels angry?', 'Знайди, хто сердиться.'),
    'FEEL_FIND_SCARED': ('Who feels scared?', 'Знайди, кому страшно.'),
    'FEEL_FIND_SURPRISED': ('Who is surprised?', 'Знайди, хто дивується.'),
    'FEEL_FIND_SLEEPY': ('Who feels sleepy?', 'Знайди, хто хоче спати.'),
    'FEEL_NAME_HAPPY': ('This friend is happy!', 'Цей друг радіє!'),
    'FEEL_NAME_SAD': ('This friend is sad.', 'Цьому другові сумно.'),
    'FEEL_NAME_ANGRY': ('This friend is angry!', 'Цей друг сердиться!'),
    'FEEL_NAME_SCARED': ('This friend is scared.', 'Цьому другові страшно.'),
    'FEEL_NAME_SURPRISED': ('This friend is surprised!', 'Цей друг дивується!'),
    'FEEL_NAME_SLEEPY': ('This friend is sleepy.', 'Цей друг хоче спати.'),
    'FEEL_HELP_SAD': ('When someone is sad, a hug helps.', 'Коли комусь сумно, допомагають обійми.'),
    'FEEL_HELP_SCARED': ('When we are scared, we hold hands. You are safe.', 'Коли страшно, тримаємося за руки. Ти в безпеці.'),
    'FEEL_HELP_ANGRY': ('When we are angry, we breathe slowly, in and out.', 'Коли сердимося, дихаємо повільно: вдих і видих.'),
    'FEEL_STORY_ICECREAM': ('The bunny dropped its ice cream. How does the bunny feel?', 'У зайчика впало морозиво. Як почувається зайчик?'),
    'FEEL_STORY_GIFT': ('The kitten got a present! How does the kitten feel?', 'Котик отримав подарунок! Як почувається котик?'),
    'FEEL_STORY_THUNDER': ('Boom! Loud thunder! How does the puppy feel?', 'Бах! Гучний грім! Як почувається песик?'),
    'FEEL_STORY_TOY': ("Someone took the bear's toy. How does the bear feel?", 'Хтось забрав у ведмедика іграшку. Як почувається ведмедик?'),
    'FEEL_STORY_POP': ('Pop! The balloon burst. How does the duck feel?', 'Бах! Кулька лопнула. Як почувається качечка?'),
    'FEEL_STORY_NIGHT': ('It is late in the evening. How does the piggy feel?', 'Уже пізній вечір. Як почувається свинка?'),
    'FEEL_DONE': ('You understand feelings so well!', 'Ти так добре розумієш почуття!'),
    'BOOKS_TITLE': ("Foxie's books", 'Книжки лисички'),
    'BOOKS_PICK': ("Pick a book, and let's read together!", 'Обери книжку, і почитаймо разом!'),
    'BOOKS_END': ('The end. Shall we read another one?', 'Кінець. Почитаємо ще одну?'),
    'BOOK_RAIN_1': ('One sunny morning, Foxie went for a walk.', 'Одного сонячного ранку лисичка пішла гуляти.'),
    'BOOK_RAIN_2': ('Then a big grey cloud came, and it started to rain.', 'Аж ось припливла велика хмара, і пішов дощ.'),
    'BOOK_RAIN_3': ('Drip, drop! Foxie opened an umbrella.', 'Кап-кап! Лисичка розкрила парасольку.'),
    'BOOK_RAIN_4': ('Splash! Big boots are best for puddles!', 'Хлюп! У великих чоботах можна стрибати по калюжах!'),
    'BOOK_RAIN_5': ('The rain stopped, and a rainbow came out!', 'Дощ закінчився, і з’явилася веселка!'),
    'BOOK_RAIN_6': ('What a lovely walk! And that is the end.', 'Яка гарна прогулянка! Кінець.'),
    'BOOK_SEED_1': ('A little seed was sleeping in the ground.', 'У землі спала маленька насінинка.'),
    'BOOK_SEED_2': ('The rain gave it a drink.', 'Дощик дав їй попити.'),
    'BOOK_SEED_3': ('The sun kept it warm.', 'Сонечко її зігріло.'),
    'BOOK_SEED_4': ('Look! A tiny sprout popped up!', 'Дивись! З’явився крихітний паросток!'),
    'BOOK_SEED_5': ('It grew into a flower, and a bee came to say hello.', 'Виросла квітка, і прилетіла бджілка привітатися.'),
    'BOOK_SEED_6': ('Thank you, rain and sun! And that is the end.', 'Дякуємо, дощику й сонечку! Кінець.'),
    'BOOK_PARTY_1': ("Today is Foxie's birthday! What is in the box?", 'Сьогодні в лисички день народження! Що ж у коробці?'),
    'BOOK_PARTY_2': ('Friends came to visit: a kitten, a puppy and a duck.', 'Прийшли друзі: котик, песик і качечка.'),
    'BOOK_PARTY_3': ('They blew up big balloons.', 'Вони надули великі кульки.'),
    'BOOK_PARTY_4': ('Here is a cake with a candle.', 'Ось торт зі свічкою.'),
    'BOOK_PARTY_5': ('Make a wish and blow!', 'Загадай бажання і дмухай!'),
    'BOOK_PARTY_6': ('Happy birthday, Foxie! And that is the end.', 'З днем народження, лисичко! Кінець.'),
    'FRIEND_TITLE': ('Make a friend', 'Придумай друга'),
    'FRIEND_HINT': ('Choose an animal, a colour and something to wear.', 'Обери звірятко, колір і прикрасу.'),
    'FRIEND_INTRO': ("Let's make a new friend!", 'Придумаймо нового друга!'),
    'FRIEND_HELLO': ("Hello! Let's be friends!", 'Привіт! Давай дружити!'),
}
for i, pair in enumerate(PRAISE, 1):
    VOICED['PRAISE_%d' % i] = pair
for i, pair in enumerate(RETRY, 1):
    VOICED['RETRY_SOFT_%d' % i] = pair
for animal, pair in ANIMAL_SAY.items():
    VOICED['ANIMAL_SAY_' + animal.upper()] = pair


RETIRED_VOICE = ['MAP_ALL', 'MAP_WORDS', 'MAP_LETTERS', 'MAP_THINKING', 'MAP_CREATING']


def plain(text):
    return text.replace('́', '')


def check_stress():
    """Every Ukrainian word with more than one vowel needs a reviewed stress mark."""
    import re
    source = (ROOT / 'tools' / 'ukrainian_pronunciation.py').read_text(encoding='utf-8')
    block = source.split("ACCENTED=, 1)[1].split(", 1)[0]
    vowels = 'аеєиіїоуюя'
    lexicon = {plain(w).lower().replace('’', "'") for w in block.split()}
    missing = set()
    for _, uk in VOICED.values():
        for word in re.findall("[а-яіїєґА-ЯІЇЄҐ’'́]+", uk):
            low = plain(word).lower().replace('’', "'")
            if sum(c in vowels for c in low) > 1 and low not in lexicon and '́' not in word:
                missing.add(low)
    return sorted(missing)


def main():
    en, uk = read('data/localization/en.json'), read('data/localization/uk.json')
    foundation, jobs = read('data/game_content/foundation.json'), read('data/game_content/voice_jobs.json')
    for key, (english, ukrainian) in {**TEXTS, **VOICED}.items():
        en[key], uk[key] = english, plain(ukrainian)
    for key, (english, ukrainian) in VOICED.items():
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
    # Keys that are no longer spoken keep their text but lose their voice job.
    for key in RETIRED_VOICE:
        foundation['voice'].pop(key, None)
        for locale in ('en', 'uk'):
            jobs[locale] = [e for e in jobs[locale] if e['key'] != key]
    write('data/localization/en.json', en)
    write('data/localization/uk.json', uk)
    write('data/game_content/foundation.json', foundation)
    write('data/game_content/voice_jobs.json', jobs)
    print(f'GROWTH CONTENT: {len(TEXTS)} text keys, {len(VOICED)} voiced keys per locale')
    missing = check_stress()
    if missing:
        print('NEEDS STRESS:', ' '.join(missing))
        return 1
    return 0


if __name__ == '__main__':
    sys.exit(main())
