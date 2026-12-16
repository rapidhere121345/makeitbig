# Ranger typography review · 2026-12-15

The approved combination uses the headings and reading text from D and damage numbers from A. The change covers presentation and exports. Gameplay rules, saves and replay references stayed unchanged during this pass.

| Use | Latin | Simplified Chinese |
| --- | --- | --- |
| Titles, locations, equipment names | Cinzel 700 | Noto Serif CJK SC Medium |
| Descriptions and secondary text | Barlow Semi Condensed Medium | Noto Sans CJK SC Medium |
| Controls, stats and damage | Barlow Semi Condensed SemiBold | Noto Sans CJK SC Medium |

Town signs use 18 px to preserve the shared minimum size. The preview used 17 px. See [font sources and licenses](../../art/fonts/PROVENANCE.en.md).

## Visual and layout review

The side-view chapter ran under authenticated Xvfb with TCP disabled, Mesa llvmpipe and dummy audio. The run produced 20 captures at 1280 × 720. Both reviewers checked live game captures including English and Chinese town and combat, Training, Loadout, title and the awakened boss. The longest shop sign fit, and the boss phase, five-digit damage, health percentage and sweep countdown remained distinct.

The local viewer in `build/current/typography/index.html` includes six before-and-after pairs and three additional screens. The arrow keys change scenes. B toggles the two versions for paired scenes. The viewer embeds unmodified captures. A Node DOM harness checked the controls.

The font check covered 1,094 project characters across the three roles without system fonts. Regression tests check that repeated font access leaves label layout stable. The results route now accounts for the line height and subtitle baseline when sizing rows. The narrow route test, results screen and equipment round-trip passed.

## Delivery checks

An interrupted build was restarted from the beginning. The complete `./scripts/with_env.sh ./scripts/build.sh` run on Godot 4.7.2 passed 239 checks with zero failures and no GDScript runtime errors. The encounter matrix completed 600 rooms. Both replay references matched at 30, 60 and 144 Hz and with presentation disabled at 60 Hz.

Linux x86-64, Windows x86-64 and Universal macOS exports each contained entries for all five fonts and five license files. The macOS package verifier confirmed arm64, x86_64 and ad-hoc signing. Windows and macOS execution was outside this Linux run.

The exported Linux title smoke passed from an empty directory. Separate empty-directory 60 Hz headless and graphical replays reached the ending with two settlements, 359 boss ticks and 193 Auto ticks. Both matched the side-view SHA-256 `cbbf2ac1a757e39bb203c92dfe75e98b895871aeec787d3ce3eb0c9e310e1d8a`.

Some tests reported resources still in use at shutdown. The graphical replay reported unsupported V-Sync and three live objects at exit. A verbose repeat matched the same state and identified seven remaining WAV playback and audio stream objects. The exported headless replay had no such warnings. Software rendering was used for visual verification only. Logs and captures are local under `build/current/typography/`.
