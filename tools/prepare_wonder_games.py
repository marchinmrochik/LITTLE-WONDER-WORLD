"""Bilingual text and voice jobs for the combined games and the meadow/xylophone fixes.
Idempotent: rerunning rewrites the same keys. Voice audio is generated separately."""
from pathlib import Path
import json
ROOT = Path(__file__).resolve().parents[1]

def read(path):
    return json.loads((ROOT / path).read_text(encoding='utf-8'))

def write(path, data):
    target = ROOT / path
    newline = '\r\n' if b'\r\n' in target.read_bytes() else '\n'
    text = json.dumps(data, ensure_ascii=False, indent=2) + '\n'
    target.write_bytes(text.replace('\n', newline).encode('utf-8'))

# Text only (not spoken by the game).
TEXTS = {
    'PLACE_TITLE': ('Put it in place', 'Розклади по місцях'),
    'PLACE_GROUP_BUILD': ('Build', 'Збери'), 'PLACE_GROUP_SORT': ('Sort', 'Розклади'),
    'PLACE_GROUP_SIZE': ('Small and big', 'Мале й велике'), 'PLACE_GROUP_PATTERN': ("What's next?", 'Що далі?'),
    'PLACE_GROUP_COLOR': ('Colors', 'Кольори'),
    'PLACE_DUCK': ('Build a duck', 'Збери качечку'), 'PLACE_HOUSE': ('Build a house', 'Збери будиночок'),
    'PLACE_SNOWMAN': ('Build a snowman', 'Зліпи сніговика'), 'PLACE_BOAT': ('Build a boat', 'Збери кораблик'),
    'PLACE_FACE': ('Make a face', 'Склади обличчя'), 'PLACE_FARM_FOREST': ('Farm or forest', 'Ферма чи ліс'),
    'PLACE_FRUIT_VEG': ('Fruit or vegetables', 'Фрукти чи овочі'), 'PLACE_FLY_SWIM': ('Flies or swims', 'Літає чи плаває'),
    'PLACE_SEASONS': ('Summer or winter', 'Літо чи зима'), 'PLACE_COLOR_SORT': ('Sort by color', 'Розклади за кольором'),
    'PLACE_ICE_FLOES': ('Ice floes', 'Крижинки'), 'PLACE_PATTERN_FRUIT': ('Fruit row', 'Фруктовий ряд'),
    'PLACE_PATTERN_PETS': ('Pet row', 'Ряд улюбленців'), 'PLACE_PATTERN_SKY': ('Sky row', 'Небесний ряд'),
    'PLACE_PATTERN_BALLS': ('Ball row', 'Ряд м’ячиків'), 'PLACE_PATTERN_SHAPES': ('Shape row', 'Ряд фігур'),
    'PLACE_PATTERN_WATER': ('Water friends', 'Водяні друзі'), 'PLACE_PATTERN_GARDEN': ('Garden row', 'Садовий ряд'),
    'PLACE_PATTERN_VEG': ('Vegetable row', 'Овочевий ряд'), 'PLACE_PATTERN_FARM': ('Farm row', 'Ряд із ферми'),
    'PLACE_PATTERN_WINTER': ('Winter row', 'Зимовий ряд'), 'PLACE_COLOR_BALLS': ('Ball colors', 'Кольорові м’ячики'),
    'PLACE_ICE_CREAM': ('Ice cream shop', 'Кафе морозива'),
    'HIDE_TITLE': ('Where is it hiding?', 'Де сховалося?'), 'HIDE_FIND_ANIMAL': ('Find the animal you hear.', 'Знайди тваринку, яку чуєш.'),
    'HIDE_COVER': ('Hiding place', 'Схованка'), 'HIDE_GROUP_SHELL': ('Swapping', 'Перемішані'),
    'HIDE_GROUP_MEMORY': ('Remember', 'Запам’ятай'), 'HIDE_CUPS': ('Cups', 'Чашки'), 'HIDE_LEAVES': ('Leaves', 'Листочки'),
    'HIDE_BUSHES': ('Bushes', 'Кущики'), 'HIDE_HATS': ('Hats', 'Капелюшки'), 'HIDE_GIFTS': ('Gifts', 'Подарунки'),
    'HIDE_CLOUDS': ('Clouds', 'Хмаринки'), 'HIDE_MEMORY_FARM': ('Farm friends', 'Друзі з ферми'),
    'HIDE_MEMORY_ZOO': ('Animal friends', 'Друзі-звірята'), 'HIDE_MEMORY_PETS': ('Pets', 'Улюбленці'),
    'GRID_TITLE': ('Pixel pictures', 'Клітинки'), 'GRID_MODE_NUMBER': ('By numbers', 'За числами'),
    'GRID_MODE_COPY': ('Copy', 'За зразком'),
    'GAME_COLLECTION': ('All games', 'Усі ігри'),
    'TRACE_SHAPES_TITLE': ('Trace the shapes', 'Обведи форму'),
}
# Spoken by the game: text plus bundled EN/UK recordings.
VOICED = {
    'PLACE_HINT_BUILD': ('Put each part in its place.', 'Постав кожну частинку на своє місце.'),
    'PLACE_HINT_SORT': ('Put each picture where it belongs.', 'Поклади кожну картинку туди, де їй місце.'),
    'PLACE_HINT_SIZE': ('Line them up from smallest to biggest.', 'Розстав від найменшого до найбільшого.'),
    'PLACE_HINT_PATTERN': ('What comes next? Finish the row.', 'Що далі? Продовж ряд.'),
    'PLACE_HINT_COLOR': ('Put each one on its color.', 'Постав кожне на свій колір.'),
    'PLACE_TRY': ("Let's try another place.", 'Спробуймо інше місце.'),
    'PLACE_DONE': ('Well done! Everything is in place!', 'Молодець! Усе на місці!'),
    'HIDE_WATCH': ('Watch closely!', 'Дивись уважно!'),
    'HIDE_REMEMBER': ('Remember who hides where.', 'Запам’ятай, хто де сховався.'),
    'HIDE_FIND': ('Where is it hiding?', 'Де воно сховалося?'),
    'HIDE_FOUND': ('You found it!', 'Знайшли!'),
    'HIDE_TRY': ('Not here. Try again!', 'Не тут. Спробуй ще!'),
    'HIDE_DONE': ('You found them all!', 'Усе знайдено!'),
    'GRID_HINT_NUMBER': ('Pick a color and tap the squares with its number.', 'Обери колір і торкайся клітинок з його числом.'),
    'GRID_HINT_COPY': ('Make the same picture as the sample.', 'Зроби таку саму картинку, як на зразку.'),
    'GRID_TRY': ('Look at the number and pick its color.', 'Подивись на число й обери його колір.'),
    'GRID_DONE': ('What a picture!', 'Яка гарна картинка!'),
    'WONDER_ZONE_FARM': ('Farm.', 'Ферма.'), 'WONDER_ZONE_FOREST': ('Forest.', 'Ліс.'),
    'WONDER_ZONE_FRUIT': ('Fruit.', 'Фрукти.'), 'WONDER_ZONE_VEGETABLES': ('Vegetables.', 'Овочі.'),
    'WONDER_ZONE_SKY': ('In the sky.', 'У небі.'), 'WONDER_ZONE_WATER': ('In the water.', 'У воді.'),
    'WONDER_ZONE_SUMMER': ('Summer.', 'Літо.'), 'WONDER_ZONE_WINTER': ('Winter.', 'Зима.'),
    'WONDER_WORD_HEDGEHOG': ('Hedgehog.', 'Їжак.'), 'WONDER_WORD_SQUIRREL': ('Squirrel.', 'Білочка.'),
    'WONDER_WORD_RACCOON': ('Raccoon.', 'Єнот.'), 'WONDER_WORD_BIRD': ('Bird.', 'Пташка.'),
    'WONDER_WORD_BEE': ('Bee.', 'Бджілка.'), 'WONDER_WORD_KITE': ('Kite.', 'Повітряний змій.'),
    'WONDER_WORD_WHALE': ('Whale.', 'Кит.'), 'WONDER_WORD_TURTLE': ('Turtle.', 'Черепаха.'),
    'WONDER_WORD_FROG': ('Frog.', 'Жабка.'), 'WONDER_WORD_PENGUIN': ('Penguin.', 'Пінгвін.'),
    'WONDER_WORD_SUN': ('Sun.', 'Сонечко.'), 'WONDER_WORD_MOON': ('Moon.', 'Місяць.'),
    'WONDER_WORD_SNOWMAN': ('Snowman.', 'Сніговик.'), 'WONDER_WORD_SLED': ('Sled.', 'Санчата.'),
    'WONDER_WORD_SNOWFLAKE': ('Snowflake.', 'Сніжинка.'), 'WONDER_WORD_BOOTS': ('Boots.', 'Чобітки.'),
    'WONDER_WORD_ICE_CREAM': ('Ice cream.', 'Морозиво.'), 'WONDER_WORD_MUSHROOM': ('Mushroom.', 'Грибочок.'),
    'WONDER_WORD_PUMPKIN': ('Pumpkin.', 'Гарбуз.'), 'WONDER_WORD_GIFT': ('Gift.', 'Подарунок.'),
    'TRACE_SHAPE_LINE': ('A straight line.', 'Пряма лінія.'), 'TRACE_SHAPE_RAINBOW': ('A rainbow.', 'Веселка.'),
    'TRACE_SHAPE_SMILE': ('A smile.', 'Усмішка.'), 'TRACE_SHAPE_ZIGZAG': ('A zigzag line.', 'Зигзаг.'),
    'TRACE_SHAPE_WAVE': ('A wave.', 'Хвилька.'), 'TRACE_SHAPE_CROSS': ('A cross.', 'Хрестик.'),
    'TRACE_SHAPE_LOOPS': ('Little loops.', 'Петельки.'), 'TRACE_SHAPE_SPIRAL': ('A spiral.', 'Спіраль.'),
    'TRACE_SHAPE_CLOUD': ('A cloud.', 'Хмаринка.'),
}
REMOVED_PREFIXES = ('FRUIT_FIND_', 'CUP_FIND_', 'PIXEL_PAINT_', 'PATTERN_TILES_', 'ANIMAL_HOMES_', 'TOY_ROLL_',
                    'DUCK_BUILD_', 'TRUCK_LOAD_', 'SAIL_SHAPES_', 'ICE_CREAM_', 'PENGUIN_STEPS_', 'REF_')

def main():
    en, uk = read('data/localization/en.json'), read('data/localization/uk.json')
    foundation, jobs = read('data/game_content/foundation.json'), read('data/game_content/voice_jobs.json')
    for table in (en, uk):
        for key in [k for k in table if k.startswith(REMOVED_PREFIXES)]:
            del table[key]
    for key, (english, ukrainian) in {**TEXTS, **VOICED}.items():
        en[key], uk[key] = english, ukrainian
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
    write('data/localization/en.json', en)
    write('data/localization/uk.json', uk)
    write('data/game_content/foundation.json', foundation)
    write('data/game_content/voice_jobs.json', jobs)
    print(f'WONDER CONTENT: {len(TEXTS)} text keys, {len(VOICED)} voiced keys per locale')

if __name__ == '__main__':
    main()
