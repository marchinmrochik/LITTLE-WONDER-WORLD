# Architecture

Little Wonder World is a Godot 4.7 project built in GDScript. [project.godot](../project.godot) declares the start scene, viewport, renderer and autoloads.

| Area | Responsibilities |
| --- | --- |
| [App shell](../scripts/core/app_root.gd) and [routing](../scripts/core/game_manager.gd) | Shared background, navigation, settings gate, modal overlays and activity lifecycle. |
| [Game scenes](../scenes/games/) and [game scripts](../scripts/games/) | Activity rules, interaction state and game-specific presentation. |
| [Shared components](../scripts/components/) | Theme, buttons, touch scrolling, dragging, tracing, coloring and artwork views. |
| [Content](../data/game_content/) and [localization](../data/localization/) | JSON content catalogs, translations and stable keys for illustrations and speech. |
| [Audio](../scripts/core/audio_manager.gd) | Bundled voice playback, effects, music and separate volume controls. |
| [Persistence](../scripts/core/) | Settings, progress, assessment history and artwork stored locally under Godot's `user://`. |

Activity scenes use the common shell. Content keys connect localized labels to assets and speech through the content and localization services. The [voice manifest](../assets/audio/voice/manifest.json) records bundled clips and their hashes.

The child-facing [games catalog](../scripts/home/activities.gd) lists every activity once. Three combined games keep their variants in one [catalog](../scripts/games/wonder_catalog.gd) with pure round rules that the tests drive directly: [Put it in place](../scripts/games/place_round.gd) (build, sort, order by size, continue a pattern, match colors), [Where is it hiding?](../scripts/games/hide_round.gd) (swapping covers or remembering who hides where) and [Pixel pictures](../scripts/games/grid_round.gd) (paint by numbers or copy a sample). Each game opens the shared picture picker with its own filters. Their [illustrations](../assets/ui/reference_games/) and [part sets](../assets/ui/wonder/) were created for Little Wonder World. The two themed puzzles also reuse the project's rabbit and fish illustrations and their spoken words.

Tracing (letters, digits, shapes and living drawings) shares one stroke model, [GuidedTrace](../scripts/games/guided_trace.gd); levels only change the lane width ([TraceProfile](../scripts/components/trace_profile.gd)).

The outlines of the seasonal living-drawing parts are taken from each part's own SVG by [tools/prepare_living_outlines.py](../tools/prepare_living_outlines.py) (needs rsvg-convert and OpenCV; `--preview DIR` draws them over the artwork) and checked by `tests/trace_tests.tscn`.

SVG artwork is imported as DPITexture ([tools/texture_sharpness.py](../tools/texture_sharpness.py) sets and checks the policy), so pictures keep their logical size for layout and are rasterized again at the window's oversampling factor (2x on the 2560x1600 tablet). `UiKit.sharp()` makes a larger copy for pictures drawn above their SVG size. Activity headers use `UiKit.title()` and `UiKit.hint()`.

Each route has a music theme (`GameManager.register_game(..., theme)` and `SECTION_THEMES`); `AudioManager.play_theme()` fades between the synthesized tracks made by [tools/generate_sound_pack.py](../tools/generate_sound_pack.py), which also writes the interface sounds. `AudioManager.say_sequence()` plays several lines in a row (a name, then the animal's voice, then praise) and skips a line without a recording. [Praise](../scripts/components/praise.gd) rotates praise and gentle retry lines.

[ProgressManager](../scripts/core/progress_manager.gd) keeps a `finished` count per game, separate from practice aggregates: creative games call `record_creation()`, games with rounds call `record_session_completed()`, and the first finish emits `sticker_earned`. [StickerBook](../scripts/components/sticker_book.gd) maps games to stickers and map clearings, shown by the [sticker album](../scripts/home/sticker_album.gd). Play time is kept per day for the last 14 days; when the optional `session_minutes` limit is reached the app shell shows the rest screen and pauses the current game through `set_overlay_paused()`.

[SkillLevels](../scripts/core/skill_levels.gd) maps every game to one of six skills and keeps a level (1-4: easy, normal, advanced, expert) per skill in the progress document. `ProgressManager.record_answer()` also tallies the current session; when a session is completed, `SkillLevels.record_session()` counts it as strong (80% and more) or weak (under 50%), and two of the same kind on different days move the level and emit `level_changed`. Games read `SkillLevels.difficulty()` (or `capped()` when they have no expert tier). The parents' difficulty is the starting level; `level_mode` "fixed" turns adaptation off.

[DailyPlan](../scripts/core/daily_plan.gd) makes one path per day from a day-seeded generator and keeps it in `progress.daily`; `ProgressManager.game_finished` ticks a stop off and the app shell returns to the [daily path](../scripts/home/daily_path.gd). Opened surprises are kept in `progress.rewards` and planted on the meadow.

[Profiles](../scripts/core/profiles.gd) lets up to three children share a tablet: it repoints the storage paths of the settings, progress, history, artwork and balloon records to `profiles/<n>/` and reloads them. The first child keeps the original files; `profiles.json` stores the count and the current child.

Texts and voice jobs for this work are generated by [tools/prepare_depth_content.py](../tools/prepare_depth_content.py), which also checks Ukrainian stress and adds the extra puzzle pictures.

The friends' meadow ([meadow.gd](../scripts/companion/meadow.gd)) is a pet corner drawn in one fixed 1180x540 world that is scaled to the screen; input arrives as `press`, `drag` and `release` in world coordinates, which the tests also call. [PetState](../scripts/companion/pet_state.gd) keeps each friend's needs (food, clean, fun, rest from 0 to 4, falling slowly while away but never below 1) and its outfit in `progress.pet`. Where clothes sit on each animal is set by `ANCHORS` (fractions of the picture box). Tool and clothes artwork comes from [tools/prepare_pet_art.py](../tools/prepare_pet_art.py); texts and voice jobs from [tools/prepare_pet_content.py](../tools/prepare_pet_content.py).

Content for the newer games is generated by [tools/prepare_growth_content.py](../tools/prepare_growth_content.py) (texts and spoken keys), [tools/prepare_learning_games.py](../tools/prepare_learning_games.py) (Sound meadow and Clap the syllables rounds) and [tools/prepare_sequence_art.py](../tools/prepare_sequence_art.py) (story frames, icons and feeling faces). [SeasonLayer](../scripts/components/season_layer.gd) draws seasonal particles over the shared background.

Drawing and coloring use a shared artwork gallery with PNG export. Coloring keeps region state and an artwork revision so previously saved pictures can be restored from their original template.

The [design catalog](../design_catalog/README.md) is a separate local development tool. Its previews, drafts, review records and backups are stored outside the application bundle.

See [Development](DEVELOPMENT.md) for run, test and export commands.
