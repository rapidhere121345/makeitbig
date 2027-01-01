# Make It Big

Hearthside is losing heat. Take a Ranger onto the old road, bring back gear and find out how one arrow can produce a whole family of arrows before its time runs out.

**Make It Big** is a dark-fantasy loot RPG about discovering how numbers grow. Fight, collect, experiment and take your own solution back into battle. Build up to Graham’s number through ordinary skills and equipment, with a very human reason to come home.

[Download the game](https://github.com/rapidhere121345/makeitbig/releases/latest) · [Roadmap](docs/ROADMAP.md) · [How growth works](docs/SYSTEMS_DESIGN.md) · [Story with spoilers](docs/narrative/README.md)

**[v1.1.0 · Northstar](https://github.com/rapidhere121345/makeitbig/releases/tag/v1.1.0)** brings new pixel art, searchable loot and a graph of your best shot to the Ranger campaign. Learn the roads by hand, send a proxy to hunt, earn permanent Immortality and put a theory to the test against Spire Zero. The Ranger is the only playable class.

## The First Breakthrough

Test your equipped gear at **Iven’s Range**. Try the Chain Chance preview. With Split Shot and Shared Prey active, going from 49% to 51% takes you from 0.98 to 1.02 arrows per hit. Once a chain can grow, try Arrow Speed and Chain Duration to see what another generation is worth. Previews are free.

Use **Compare saved trials** to see a previous curve beside your current one. A forked arrow means two arrows on a successful roll. Fading, Steady and Exponential describe the average size of each generation. The gold line follows your equipped gear. Open the list and use Home, End or Page Up and Page Down to move through a long history.

Compare a real drop in **Loadout**, take it on the road, then open **Battle Report → Details**. Compare your largest group of arrows with the number that actually hit. Read Iven’s note in **Town News** after the trip.

## Run

To play the released source with Godot 4.7.2, run

```bash
git clone --branch v1.1.0 https://github.com/rapidhere121345/makeitbig.git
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
| Shoot | Hold Space for assisted aim. Click an enemy or its health bar to target it and shoot. Hovering a bar brings that enemy to the front. Click empty ground to clear the target and shoot with assisted aim. |
| Dodge | Shift / Ctrl / right mouse button |
| Equipped skills | Q for Hunter's Mark and E for a long Dash. Only Dodge protects you during movement. |
| Ranger techniques | R for Volley at level 3. X for Frost Ring at level 5. |
| Collect | Tap F by equipment or hold F while passing it. Enter continues without any remaining drops. |
| Hearthside | Click to walk, Tab to select a stop, Enter to approach and E to interact. C opens character, J opens the journal and P opens Farther Along after the Colossus. |
| Menus | Esc to go back or pause, F1 for settings and Tab for the combat report |

Walk, dodge and land a shot on the straw target. If your arrow returns, the drill shows how many hits came from one shot. Press Enter to reach Hearthside. Talk to the five residents or visit the Contract Board, Loadout, Tempering Anvil, Iven’s Range and Proxy Bay. Use the gate icon to walk to the East Gate and press E to leave town. The Contract Board offers the same hunt selection. Choose Manual or Auto when departing. The mode stays fixed for that contract.

Hover over a town icon or select it with Tab to see its name. A gold dot marks unread journal entries or available talent points. The bell opens Town News, including your level, objectives and recent results.

In Manual combat, the icons show equipped actions, keys and cooldowns. Press Tab or click the crossed swords to see enemy health and range. Use Page Up and Page Down to switch between the live totals and flight details.

**Best shot** follows one arrow and all its descendants. A trail of **1 → 2 → 4** means seven hits in total. The largest group was four. Auto shows the best chain below the fight once an arrow lands more than once. Both modes keep it in the expedition report. Select **Best shot** for a graph. Hover the bars or use Left and Right to inspect the running total and the reason the chain stopped. An ellipsis skips middle groups. The graph keeps up to 32 groups, and the total includes them all.

Each side-view contract is one continuous journey, designed for about 2–3 minutes. The line beneath the location name tracks your progress. Move east or keep holding Space between fights. Health and cooldowns carry over as the scenery changes.

At a shrine, press F to recover up to 40% of maximum health, or pass it for 40% extra damage over the next three encounters. Treasure chests grant both effects. Auto makes the choice for you.

The five battlefields share one horizontal lane. Watch the striped floor warnings and move clear or time a dodge as the bar fills. A barrier protects some elites periodically. The Threshold Colossus changes its attack pattern when it reaches 60% health.

Volley hits a group around your target every six seconds. Frost Ring hits nearby enemies and freezes ordinary foes for 1.5 seconds on a nine-second cooldown. Both unlock automatically from earned XP, including on existing saves. Auto chooses when to use them. The character page shows your next unlock and talent points up to level 50.

**Carry an effect forward.** Wear the gloves from Main 03 or the ring from Main 05, then select a different pair of gloves or a ring from a hunt. In Loadout, tick the move option to preview the new build with Split Shot or Shared Prey. **Move & equip** transfers the effect for free. Both items keep their affixes. To reverse it, select the old item and move the effect back. Salvaging the item that carries the effect destroys it. The dialog asks you to confirm the loss separately. Cancel and move the effect first to keep it.

**Read a drop.** After a fight, stand beside an item for a moment to read its bonuses. On an **Agile Ash Longbow of Focus**, *Agile* shortens Turn Time and *of Focus* adds Crit Chance. The first two bonuses name the item. Inspect the remaining bonuses under the bag or beside the comparison.

**Find a roll.** In **Loadout → Filter**, select a stat to see every spare with that bonus in the current slot. `Echoing` also finds *of Echoes*, even as a third or fourth bonus. Use `echoes + speed` to find either order. Type a full name such as `Swift Ash Longbow of Echoes` to match that exact order across tiers.

**Compare a find.** On Results, choose a drop to see what wearing it would change. If swapping it would break a split, the preview shows when you can move the old effect at Loadout and how many hits that would preserve. These are full-range estimates. Open **Best shot** in the battle report to see what actually landed.

Rare pack leaders can drop bonus equipment on regular equipment routes. Two or three lights above a drop show its affix count. Later rewards favor higher tiers and combinations such as damage with critical chance. Stonechannel retains its three targeted reward rolls.

For equipment drops, follow the loot arrow and tap F within reach or hold F while running past. Holding F between drops leaves shrine choices to a fresh press. Going far enough east or pressing Enter leaves it behind. Auto collects available drops. Clearing a stretch of road secures your pickups. If you fall, you keep gear from cleared stretches and lose pickups from the unfinished stretch. Forge previews are free and confirming the forge spends Law Tokens.

## Chapter 2 · Farther Along

After your first Manual Colossus victory, press **P** in Hearthside. Existing side-view saves pick up here. You can take the four proofs in Manual immediately. Auto certification opens the two additional Stonechannel roads below.

**Auto patrol.** Clear a repeatable road once, select it in Farther Along and send your proxy for one hunt, three hunts or continuous repeats. Stop for a Tier III or IV stat, three affixes, more arrows per hit (R) or at least 10% more estimated hits per shot. The last two options compare a direct equip with the gear you wear at settlement, without moving a rune or law. Select **Inspect find** to compare the matching item in Loadout. Gear and proxy changes apply on the next departure. The proxy uses real combat, keeps the finds and never equips or salvages them. Visit Iven’s Range, Loadout or the Tempering Anvil while it runs. Stop the patrol to fight in person. A defeat, return to title or exit ends it. The game saves completed hunts. There are no offline rewards.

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
| Prism Ford | Beams hit three lanes. Higher ranks sweep the gaps before lighting the original lanes again. | Chain Chance |

At ranks II and III, dodge through a falling press or shockwave to refresh Frost Ring. Dodge through a beam to refresh Volley. You have to be inside the strike when it lands.

Each victory grants 220 XP and three gear rolls. Rank I guarantees one focused roll, Rank II guarantees two and Rank III guarantees all three. Each hunt advances independently on victory. Rank III remains replayable. The town counter tracks the six ranks until Everlife changes the focus to the Spire.

## Chapters 3 and 4 · The Silent Spire

After Everlife, stop your patrol. Open **P → The Silent Spire**. Your road equipment still matters. Each of two saved Spire kits changes how the Ranger turns hits into a result. Use **Switch kit** to keep a working setup while you experiment with another.

1. Choose a guardian. Its target and time limit appear under the picture. The first asks for 10^100.
2. Pick Manual or Auto. In Manual, move within bow range and hold **Space + Q + E**. Piercing Arrow charges Mark. Mark can spend a result immediately or seal it for Dash. Only Dodge protects the handoff. Watch for violet pulses and blue beams.
3. The top bar counts down. Compare the best sequence with the target. After the fight, check the first result, the peak and any interruptions. The next run starts with empty hands.
4. Win Spire fights for equipment, XP and new parts. After Everlife, cleared side hunts and Spire victories also give study points. After the Loom, pick a missing research part from the list and spend two points to learn it. Patrols count.
5. The Loom opens a direct challenge to Zero. The longer route teaches folds and returns. Defeat Zero, finish the repair, then revisit the fights or replay the ending.

**Test A / B** compares five uninterrupted casts per sequence, each with 100 charge and three beats. This isolates how the seals, steps and return paths work. In combat you have to earn the charge and finish the handoff. The 64 marks around Spire Zero track the depth of the highest term reached.

**Review kit** shows your fastest win at the selected site. Manual and Auto keep separate records. Green parts will change if you apply the kit to the selected sequence. Try a win without interruptions or change the seal, Dash or return path for a second solution.

The [growth rules](docs/SYSTEMS_DESIGN.md) explain the notation and example builds with spoilers.

## Other modes and settings

The original overhead mode remains available with `godot --path . -- --classic`. Both modes use the existing profile and progression system.

F1 opens settings. Adjust music and sound effects separately. Choose **English** or **Simplified Chinese**, change menu scale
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
