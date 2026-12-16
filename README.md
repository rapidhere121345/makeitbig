# Make It Big

Make It Big is a pixel-art dark-fantasy loot demo built with Godot 4.7.2. Play a bow-wielding Wanderer, prepare equipment and builds in Hearthside, explore the old roads of the frozen wastes, and challenge the Threshold Colossus.

The playable scope is the Ranger's first chapter: tutorial, Hearthside exploration, five residents, chapter contracts, equipment comparison, talents, Training, Law Token forging, Manual/Auto combat, and the return to town after the Colossus. Later chapters, two additional classes, and higher-tier endgame systems remain plans.

## Run

With Godot installed:

```bash
git clone https://github.com/rapidhere121345/makeitbig.git
cd makeitbig
godot --path .
```

The authorized devbox checkout uses the existing isolated CPU toolchain; run
everything through `scripts/with_env.sh`:

```bash
cd /data/claude/workspace/makeitbig
./scripts/with_env.sh ./scripts/build.sh
```

The [environment workflow](docs/HOST_WORKFLOW.md) is the single reference for the
pinned Godot version, writable directories, export templates, single-test
commands, and moving to a new host. Project scripts do not migrate files,
install system packages, or change the devbox's network and visibility
restrictions.

## Controls

| Action | Input |
| --- | --- |
| Move | A / D or Left / Right |
| Shoot | Hold Space for assisted aim or click an enemy to target it |
| Dodge | Shift / Ctrl / right mouse button |
| Equipped skills | Q for Hunter's Mark and E for Dash |
| Collect | Approach a crystal and press F. Enter continues without any remaining drops. |
| Hearthside | Click to walk, Tab to select a stop, Enter to approach and E to interact. C opens character and J opens the journal. |
| Menus | Esc to go back or pause, F1 for settings and Tab for the combat report |

The game opens in a side view. Walk, dodge and land a shot in the opening drill, then enter Hearthside. Talk to the five residents or visit the Contract Board, Loadout, Tempering Anvil, Training and Auto stations. Choose Manual or Auto when departing. The mode stays fixed for that contract.

The five battlefields share one horizontal lane. Watch the striped floor warnings and move clear or time a dodge as the bar fills. A barrier protects some elites periodically. The Threshold Colossus changes its attack pattern when it reaches 60% health.

After each stage you advance automatically when no drops remain. **Next Stage** and **Finish Task** let you leave equipment behind. Auto collects available drops. Collected equipment goes to the backpack at settlement. Forge previews are free and confirming the forge spends Law Tokens.

The original overhead mode remains available with `godot --path . -- --classic`. Both modes use the existing profile and progression system.

F1 opens settings. Choose **English** or **Simplified Chinese**, change menu scale
(100%, 115%, 125%), or select windowed/fullscreen display settings. Language changes
apply immediately, including during a paused battle, and preferences survive restart.
Presets include 16:10 laptops, 1440p, ultrawide, 4K, and 5K when they fit the display.
Fullscreen uses the desktop resolution; the game view keeps its 16:9 proportions.

**Balanced** rendering is the default: at 4K the game uses a 1080p offscreen target
with uniform integer enlargement. **Native Resolution** keeps the finest game text;
**Performance** uses a smaller target. Reading panels always render at native
resolution, and paused game surfaces are cached while settings are open. Menu scale
increases reading size where the window has enough space for the two-column pages.

Playtest diagnostics: development builds show the F10 test console and write a
playtest log to `user://playtest`. Release downloads keep both off unless the game
is started with `--test-console` and/or `--playtest-log` (after `--` on the command
line, for example `./make-it-big.x86_64 -- --playtest-log`); `--no-playtest-log`
always disables logging.

## Test and Export

The project builds on Linux only. `./scripts/build.sh` is the delivery gate: it
runs `check.sh` (static checks), `test.sh` (complete test gate), `export.sh`
(Linux, Windows, and Universal macOS exports) and `smoke.sh` (empty-directory
Linux boot) in order and stops at the first failure. Stage details, timeouts and
logs are in the [environment workflow](docs/HOST_WORKFLOW.md); test discovery
and layout are in [tests/README.md](tests/README.md).

Exports land in `build/current/`: `linux/make-it-big.x86_64`,
`windows/make-it-big.exe` and `macos/make-it-big-macos-universal.zip` (Apple
Silicon ARM64 + Intel; see [macOS setup and validation](docs/MACOS.md)).
Cross-exporting does not establish native acceptance; CI provides native smoke
and replay checks.

## GitHub Releases

The [download page](https://rapidhere121345.github.io/makeitbig/) offers Windows, Linux and Universal macOS builds.
[GitHub Releases](https://github.com/rapidhere121345/makeitbig/releases) lists the platform archives, `SHA256SUMS` and source metadata for each version.
Pushing a new `vX.Y.Z` tag publishes after the CI gates pass; see the
[release workflow](docs/RELEASE_WORKFLOW.md).

## Documentation

- [AGENTS.md](AGENTS.md): scope, sources of truth, and collaboration rules.
- [docs/](docs/README.md): systems, narrative, environment workflow, and art production.
- [Graphical validation](docs/GRAPHICAL_VALIDATION.md): windowed and headless acceptance.
- [Release workflow](docs/RELEASE_WORKFLOW.md): GitHub Releases, version tags, archives, and checksums.
- [Environment workflow](docs/HOST_WORKFLOW.md): pinned toolchain, build gate stages, and moving to a new host.
- [Source language and localization](docs/LANGUAGE_POLICY.md): vocabulary, compatibility, and pinned authentic originals.
- [content/](content/) and `src/`: implemented content and runtime behavior.

Save schema is 10. Production saves use Godot's `user://saves`; playtest tools use separate directories. Design documents describe targets, not promises of implemented features. Code, content, and tests determine actual behavior.
