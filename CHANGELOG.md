# Version history

## Unreleased

- Today's path has six stops (learn, think, practise again, create, learn, think); four with a 15-minute limit. A path already started today grows to six.
- Round progress is a little garden: each right answer makes a seed bloom, and the last one opens a gift.
- The world map, living drawings and colouring galleries share the one-line game header.

- Games get one header line instead of two: Back, the friend and the grown-ups button sit in the game's own title row, so the play area is taller.
- Less reading for the child: a shorter greeting and a larger friend on home, no sticker counters on the games map (grown-ups still see them), and the helping hand appears after four seconds on a new screen.
- Today's path shows one swap button, on the next stone only; the next stone glows and gently pulses, and the friend waits on the path below it.
- Buttons stand out from the background with a soft shadow and spring back when pressed; the grown-ups button is quieter; the sun behind the header is softer.
- Animal cards keep their picture-card shape on harder levels instead of stretching into tall strips.

- Today's path: home opens with a short daily path of four stops (learn, think, practise again, create; three with a 15-minute limit). The "again" stop is the game that went hardest lately. A stop can be swapped, finished games tick off automatically, and the walked path opens a surprise picture that stays in the garden on the friends' meadow. All games remain one tap away in the catalog.
- Levels grow with the child: each skill (words, letters, numbers, logic, memory, creative) has its own level from Easy to Expert. Two strong sessions on different days move it up with a little celebration; two hard ones move it down. Grown-ups can keep the level fixed instead.
- A new Expert level in every game that has levels: more pictures and choices, numbers to 20, longer patterns and stories with a card that does not belong, six pairs, faster cups and more.
- Levels for Colour trails (numbered dots on higher levels), Clothes pairs (up to five pairs by colour and pattern) and Foxie's van (more pieces to tell apart).
- Little break: Move with the fox and Breathe with the balloon live together on one calm screen.
- A Numbers clearing on the games map, and the map remembers the last clearing.
- Friends' meadow is now a pet corner: the chosen friend stands large in the middle, answers a tap, giggles when its tummy is tickled and sends hearts when stroked. Five picture tools need no reading: feed it real treats (each friend has a favourite), bathe it with a sponge and a shower, throw a ball it runs and jumps to catch, dress it in a hat, crown, wreath, glasses, bow or scarf, and put it to sleep under the stars. Rings around the tools and a thought bubble show what it would like; the friend remembers its clothes and how it feels, and is glad when the child comes back. It replaces the 44 small one-gesture modes.
- Clothes pairs and Colour trails say their switch names and hints aloud.
- Grown-ups see which skills go well and which are worth practising, plus an idea for the week to play without a screen.
- Up to three children on one tablet: each has their own friend, levels, path, stickers and drawings, and home asks who is playing. The first child keeps the existing saves.
- Foxie's books: six six-page picture books read aloud (rain, a seed, a birthday, a snowy day, the hedgehog's autumn, the little nest), with a tappable surprise on every page.
- Animal puzzles: six farm animals added, fourteen pictures in all.
- Magic xylophone: "Repeat after me" plays a short tune for the child to play back; each right tune is one note longer.
- New lines are voiced with the project's Piper voices and still need listening review.
- Living drawings: each part is now traced along the outline of its own picture (a crescent moon, a sun with rays, boots with toes, a gift with its bow) instead of a rough circle, oval or box. Outlines come from the artwork via tools/prepare_living_outlines.py.
- Letter, digit and shape tracing works as before on every level: the lane fills as the finger follows it, leaving the lane only pauses, and there is no second pass from memory.
- Every game now has its own sound: 24 interface sounds (pick up, drop, snap, a soft "try again", page turn, star chimes, confetti, drum, rain, wind and more) and six calm music themes (home, learning, thinking, creative, movement and a lullaby) that fade into each other between areas.
- Praise is varied: ten short praise lines and four gentle "let's try again" lines rotate without repeats, and animals answer in their own voice after their name ("The cow says moo!").
- Sticker album: finishing a game for the first time earns its sticker. The games map groups activities into clearings (English, Learning, Thinking, Creative) and shows how many stickers each one has.
- Rest time for families: grown-ups can set a 15, 20 or 30 minute play limit. When it is reached, the companion falls asleep to a lullaby and the game pauses; only a grown-up hold continues. The grown-ups area shows today's minutes, the last seven days and sticker growth.
- Larger touch targets for small fingers: buttons are at least 76 px high and tool buttons 80 px.
- New learning games: Sound meadow (find the picture that starts with a sound, 34 English and 36 Ukrainian rounds) and Clap the syllables (tap the drum once per syllable, 53 English and 56 Ukrainian words); a wrong count gets a drum demonstration.
- New thinking games: What comes next? (AB, AAB, ABC and ABB patterns, two gaps on Advanced) and What happens first? (seven four-frame picture stories told aloud once ordered).
- Movement and calm: Move with the fox (six spoken movements to music) and Breathe with the balloon (five slow guided breaths).
- Feelings: How do friends feel? names six feelings on illustrated faces, with short stories on higher levels and a gentle helping line for difficult feelings.
- Make a friend: choose an animal, a colour and something to wear; the friend is saved and greets the child.
- The meadow background follows the season with falling leaves, snow, petals or sun sparkles.
- All new speech is produced with the project's neural voices (Piper: Cori for English, Tetiana for Ukrainian) with Ukrainian stress set in the pronunciation lexicon; new lines still need listening review.
- Artwork stays crisp on tablets: SVG pictures are imported as DPITexture and redrawn at the screen's 2x density instead of being stretched from one small image; the puzzle board uses a larger copy.
- Every activity header now follows one layout: title on the left in one size and colour, the instruction in the middle, buttons on the right. Four games gained a visible title, and galleries and the world map use the same compact header as games.
- Added Trace the shapes: 17 pre-writing shapes from straight lines to spirals, graded by level and spoken in English and Ukrainian.
- Combined eleven similar mini-games into three deeper games with a catalog of 66 variants: Put it in place, Where is it hiding? and Pixel pictures. Every prompt is spoken in English and Ukrainian.
- Removed the duplicate "Games and modes" list; finished games now offer a way back to all games.
- Magic Xylophone: the key to press glows, rises and carries a bouncing star; other keys fade while a melody is guided.
- Placeholders show a clear silhouette instead of a faint copy of the picture.
- Re-voiced short words in the main voice from a carrier phrase, including all English body parts, and fixed the English "basket" prompts. Every replaced recording still needs listening review.
- Completed the English and Ukrainian alphabet listening review and updated bundled letter recordings.
- Reorganized the project presentation and consolidated development and architecture documentation.
- Store design catalog review notes outside source control.

## 0.32.0

- Expanded Magic Xylophone to five melodies and added a compact selector.
- Fixed clipping on the speaker icon.

## 0.31.x

- Expanded the coloring canvas and moved controls to the sides.
- Added revised line art while preserving existing coloring saves.
- Removed the fox from new coloring selections while preserving saved artwork.

## 0.29–0.30

- Improved guided tracing, balloon challenge layout and difficulty selection.
- Refined touch targets for body exploration and aligned companion captions with spoken vocabulary.
- Added per-letter audio analysis and listening review in the design catalog.

## Earlier development

- Built the bilingual activity library, companion picker and parent settings.
- Added seasonal living drawings, alphabet and number tracing, optional Ukrainian translations, and a local gallery with PNG export.
