# Make It Big

Hearthside is losing heat. Take a Ranger onto the old road, bring back gear and find out how one arrow can produce a whole family of arrows before its time runs out.

**Make It Big** is a dark-fantasy loot RPG about discovering how numbers grow. Fight, collect, experiment and take your own solution back into battle. Build up to Graham’s number through ordinary skills and equipment, with a very human reason to come home.

[Download the game](https://github.com/rapidhere121345/makeitbig/releases/latest) · [Roadmap](docs/ROADMAP.md) · [How growth works](docs/SYSTEMS_DESIGN.md) · [Story with spoilers](docs/narrative/README.md)

**v1.0.0 · The Silent Spire** completes the Ranger’s story in side view. Learn the roads by hand, send a proxy to hunt, earn permanent Immortality and put a theory to the test against Spire Zero. The Ranger is the only playable class.

## The First Breakthrough

Start a **Training Trial** with your equipped gear. At Iven’s workbench, try two more percentage points of continuation. If each hit produces more than one new arrow on average, how much difference would one extra turn make? Toggle speed or lifetime to find out. The experiment spends nothing.

Compare a real drop in **Loadout**, take it on the road, then open **Battle Report → Details**. Compare your largest group of arrows with the number that actually hit. Read Iven’s note in **Town News** after the trip.

## Run

To play the released source with Godot 4.7.2, run

```bash
git clone --branch v1.0.0 https://github.com/rapidhere121345/makeitbig.git
cd makeitbig
godot --path .
```

In the authorized devbox checkout, run every command through `scripts/with_env.sh`.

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
| Collect | Tap F by equipment or hold F while passing it. Enter continues without any remaining drops. |
| Hearthside | Click to walk, Tab to select a stop, Enter to approach and E to interact. C opens character, J opens the journal and P opens Farther Along after the Colossus. |
| Menus | Esc to go back or pause, F1 for settings and Tab for the combat report |

The game opens in a side view. Walk, dodge and land a shot in the opening drill, then enter Hearthside. Talk to the five residents or visit the Contract Board, Loadout, Tempering Anvil, Training and Auto stations. Use the gate icon to walk to the East Gate and press E to leave town. The Contract Board offers the same hunt selection. Choose Manual or Auto when departing. The mode stays fixed for that contract.

Hover over a town icon or select it with Tab to see its name. A gold dot marks unread journal entries or available talent points. The bell opens Town News, including your level, objectives and recent results.

In Manual combat, the circular icons show equipped actions and their keys. The rings dim during cooldowns. Auto hides the action row. Open the bar chart or press Tab to see enemy health, range and combat details.

Each side-view contract is one continuous journey, designed for about 2–3 minutes. The line beneath the location name tracks your progress. Move east or keep holding Space between fights. Health and cooldowns carry over as the scenery changes.

At a shrine, press F to recover up to 40% of maximum health, or pass it for 40% extra damage over the next three encounters. Treasure chests grant both effects. Auto makes the choice for you.

The five battlefields share one horizontal lane. Watch the striped floor warnings and move clear or time a dodge as the bar fills. A barrier protects some elites periodically. The Threshold Colossus changes its attack pattern when it reaches 60% health.

Volley hits a group around your target every six seconds. Frost Ring hits nearby enemies and freezes ordinary foes for 1.5 seconds on a nine-second cooldown. Both unlock automatically from earned XP, including on existing saves. Auto chooses when to use them. The character page shows your next unlock and talent points up to level 50.

Rare pack leaders can drop bonus equipment on regular equipment routes. Two or three lights above a drop show its affix count. Later rewards favor higher tiers and combinations such as damage with critical chance. Stonechannel retains its three targeted reward rolls.

For equipment drops, follow the loot arrow and tap F within reach or hold F while running past. Holding F between drops leaves shrine choices to a fresh press. Going far enough east or pressing Enter leaves it behind. Auto collects available drops. Collected equipment goes to the backpack at settlement. Forge previews are free and confirming the forge spends Law Tokens.

## Chapter 2 · Farther Along

After your first Manual Colossus victory, press **P** in Hearthside. Existing side-view saves pick up here. You can take the four proofs in Manual immediately. Auto certification opens the two additional Stonechannel roads below.

**Auto patrol.** Clear a repeatable road once, select it in Farther Along and send your proxy for one hunt, three hunts or continuous repeats. You can stop when a tier III or IV continuation roll drops. Gear and proxy changes apply on the next departure. The proxy uses real combat, keeps the finds and never equips or salvages them. Visit Training, Loadout or the forge while it runs. Stop the patrol to fight in person. A defeat, return to title or exit ends it. The game saves completed hunts. There are no offline rewards.

**Four proofs.** Enter any site in Manual or Auto. The first diamond records the guardian kill. The other three each record an eight-second interval. Keep moving after a fast kill. Completed diamonds survive defeat, leaving and reload.

| Site | What to do |
| --- | --- |
| Ironfall Galleries | Dodge the hammer or absorb its knockback. Watch for outward strikes. |
| Prism Court | Stay clear of every blue beam during each interval. A missed interval can be retried. |
| Blight Gardens | Defeat the keeper to stop the drain. Dodge the rot without recovery. |
| Hushed Hall | Avoid pulses that interrupt your draw and erase your mark. |

**Everlife Altar.** Review the conversion after all sixteen diamonds. Accepting is permanent. In side-view combat you can still be pushed or silenced, but health can never end a run. Maximum Health affixes become offensive rolls at the same tier on the same item, including future drops. The forge stops offering Maximum Health. No Law Tokens are spent.

## Act II · Stonechannel

Finish Auto certification, return to Hearthside and open the Contract Board. A certified save can continue here immediately. In side view, choose either hunt in Manual or Auto.

| Hunt | What to watch | Victory gear focus |
| --- | --- | --- |
| Ironfall | Falling presses knock you back. Higher ranks add outward strikes and a second hit in the middle. | Maximum Health |
| Prism Ford | Beams hit three lanes. Higher ranks sweep the gaps before lighting the original lanes again. | Piercing Arrow Continuation Chance |

Each victory grants 220 XP and three gear rolls. Rank I guarantees one focused roll, Rank II guarantees two and Rank III guarantees all three. Each hunt advances independently on victory. Rank III remains replayable. The town counter tracks the six ranks until Everlife changes the focus to the Spire.

## Chapters 3 and 4 · The Silent Spire

After Everlife, stop your patrol. Open **P → The Silent Spire**. Your road equipment still matters. Each of two saved Spire kits changes how the Ranger turns hits into a result. Use **Switch kit** to keep a working setup while you experiment with another.

1. Choose a guardian. Its target and time limit appear under the picture. The first asks for 10^100.
2. Pick Manual or Auto. In Manual, move within bow range and hold **Space + Q + E**. Piercing Arrow charges Mark. Mark can spend a result immediately or seal it for Dash. Only Dodge protects the handoff. Watch for violet pulses and blue beams.
3. The top bar counts down. Compare the best sequence with the target. After the fight, check the first result, the peak and any interruptions. The next run starts with empty hands.
4. Win Spire fights for equipment, XP and new parts. After Everlife, cleared side hunts and Spire victories also give study points. Spend two after the Loom to learn a missing part. Patrols count.
5. The Loom opens a direct challenge to Zero. The longer route teaches folds and returns. Defeat Zero, finish the repair, then revisit the fights or replay the ending.

The [growth rules](docs/SYSTEMS_DESIGN.md) explain the notation and example builds with spoilers.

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

The [download page](https://github.com/rapidhere121345/makeitbig/releases/latest) offers Windows, Linux and Universal macOS builds.
[GitHub Releases](https://github.com/rapidhere121345/makeitbig/releases) lists the platform archives, `SHA256SUMS` and source metadata for each version.
Pushing a new `vX.Y.Z` tag publishes after the CI gates pass; see the
[release workflow](docs/RELEASE_WORKFLOW.md).

## Project guides

Start with the [documentation index](docs/README.md) for design, story, development and release workflows. The [project guide](AGENTS.md) covers scope, source files and validation.

Production saves use schema 10 in Godot’s `user://saves`. Playtest tools use separate directories.
