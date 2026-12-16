# Make It Big

Make It Big is a playable dark-fantasy loot RPG in development, built with Godot 4.7.2. Play the Ranger, prepare a build in Hearthside, explore the frozen roads and challenge the Threshold Colossus.

The current build includes the Ranger's first chapter and the first two hunts of Act II. Explore town, talk to five residents, compare equipment, spend talent points, train, forge Laws and earn Auto combat. The rest of Act II, the Alchemist, the Mage and the endgame are planned. See the [Stage 2 plan](docs/STAGE_2.md).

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
| Equipped skills | Q for Hunter's Mark and E for a long Dash. Only Dodge protects you during movement. |
| Ranger techniques | R for Volley at level 3. X for Frost Ring at level 5. |
| Collect | Approach a crystal and press F. Enter continues without any remaining drops. |
| Hearthside | Click to walk, Tab to select a stop, Enter to approach and E to interact. C opens character and J opens the journal. |
| Menus | Esc to go back or pause, F1 for settings and Tab for the combat report |

The game opens in a side view. Walk, dodge and land a shot in the opening drill, then enter Hearthside. Talk to the five residents or visit the Contract Board, Loadout, Tempering Anvil, Training and Auto stations. Use the gate icon to walk to the East Gate and press E to leave town. The Contract Board offers the same hunt selection. Choose Manual or Auto when departing. The mode stays fixed for that contract.

Hover over a town icon or select it with Tab to see its name. A gold dot marks unread journal entries or available talent points. The bell opens Town News, including your level, objectives and recent results.

In Manual combat, the circular icons show equipped actions and their keys. The rings dim during cooldowns. Auto hides the action row. Open the bar chart or press Tab to see enemy health, range and combat details.

Each side-view contract is one continuous journey, designed for about 2–3 minutes. The line beneath the location name tracks your progress. Move east or keep holding Space between fights. Health and cooldowns carry over as the scenery changes.

At a shrine, press F to recover up to 40% of maximum health, or pass it for 40% extra damage over the next three encounters. Treasure chests grant both effects. Auto makes the choice for you.

The five battlefields share one horizontal lane. Watch the striped floor warnings and move clear or time a dodge as the bar fills. A barrier protects some elites periodically. The Threshold Colossus changes its attack pattern when it reaches 60% health.

Volley hits a group around your target every six seconds. Frost Ring hits nearby enemies and freezes ordinary foes for 1.5 seconds on a nine-second cooldown. Both unlock automatically from earned XP, including on existing saves. Auto chooses when to use them. The character page shows your next unlock and talent points up to level 50.

Rare pack leaders can drop bonus equipment on regular equipment routes. Two or three lights above a drop show its affix count. Later rewards favor higher tiers and combinations such as damage with critical chance. Stonechannel retains its three targeted reward rolls.

For equipment drops, release Space and follow the loot arrow. Press F within reach to pick up the item. Going far enough east or pressing Enter leaves it behind. Auto collects available drops. Collected equipment goes to the backpack at settlement. Forge previews are free and confirming the forge spends Law Tokens.

## Act II · Stonechannel

Finish Auto certification, return to Hearthside and open the Contract Board. A certified save can continue here immediately. In side view, choose either hunt in Manual or Auto.

| Hunt | What to watch | Victory gear focus |
| --- | --- | --- |
| Ironfall | Falling presses knock you back. Higher ranks add outward strikes and a second hit in the middle. | Maximum Health |
| Prism Ford | Beams hit three lanes. Higher ranks sweep the gaps before lighting the original lanes again. | Piercing Arrow Continuation Chance |

Each victory grants 220 XP and three gear rolls. Rank I guarantees one focused roll, Rank II guarantees two and Rank III guarantees all three. Each hunt advances independently on victory. Rank III remains replayable. The town counter counts the six ranks cleared across both hunts.

## Other modes and settings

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
