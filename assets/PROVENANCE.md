# Asset provenance

- Meadow backgrounds, Foxie poses, object and companion illustrations, interface icons, coloring templates, and seasonal story geometry are original project assets. In-app illustrations are maintained under [assets](./) and authored by the corresponding [content tools](../tools/).
- The boy and girl illustrations under `objects/people/` were generated for the project with OpenAI ImageGen. Body hit regions and crops are authored separately in the game content.
- Story frames (`ui/sequences/`), feeling faces (`ui/feelings/`) and the icons of the newer games are drawn for this project by [tools/prepare_sequence_art.py](../tools/prepare_sequence_art.py).
- Music themes and interface sounds under `audio/music/` and `audio/sfx/` are synthesized by [tools/generate_sound_pack.py](../tools/generate_sound_pack.py).
- Music, interface sounds, the yard bark and xylophone bars are synthesized for this project. Melody patterns are authored in [MelodyPractice](../scripts/games/melody_practice.gd).
- Nunito is distributed under the SIL Open Font License. See [the font license](fonts/OFL.txt).
- Bundled spoken lines use locally generated WAV files. See [voice attribution](licenses/VOICE_NOTICE.md) and the [voice manifest](audio/voice/manifest.json).
- The [README screenshots](../docs/screenshots/) were captured from the Godot application with test data.

Third-party notices apply to their respective assets. They do not grant a license to the application code or project-original assets.
