# Northstar visual and equipment review

31 December 2026 · Godot 4.7.2 · Local work on v1.0.2 (`1f65f0e`)

This follows the [December 28 review](RANGER_COMPLETE_20261228.md). I followed one find from the road to a gear decision, then checked whether a player could see the effect of crossing one arrow per hit.

## One pair of gloves

I played First Hunt in Manual with a fresh Ranger, seed 311. I chose movement, shots, dodges and pickups from successive images. The input replay used the game's key map at 30 ticks per second. It won in 4,574 ticks with 97 of 112 health, 53 kills, 178 shots, 237 hits and five pieces of gear.

The **Agile Guide Gloves of Echoes** at River Crossing kept their item ID and rolls through pickup, settlement, Details and Loadout. Agile shortens Turn Time. The suffix adds seven percentage points of Chain Chance. The old gloves already add six, so wearing the new pair would take the build from 31% to 32%. The comparison shows the one-point gain.

A separate defeat secured a quiver and a bow before the last stretch. Two pairs of gloves stayed behind. I checked the four names and their disposition in both languages.

## Reading a build

- The [name rules](../../src/localization/gear_names.gd) use the first two bonuses. Refining a tier preserves the name. Third and fourth bonuses have numbered marks. The [regression](../../tests/unit/test_gear_names.gd) covers the labels, marks, hints, translations and search.
- A separate inventory probe checked 98 searches across 348 legal names. Full two-bonus titles picked the right order for all 288 pairs in English and Chinese. Searching `bow + echoes` found four spares in the earned inventory, including an Agile Ash Longbow of Focus with Echoing in slot three. The worn bow remained visible.
- The offline guide uses the game's resolver for 4,824 combinations of item, order and tier with up to two bonuses, each against two fixed loadouts. I checked 9,648 displays per language and all 696 localized titles. The guide shows full-range estimates. A fight can end long before a chain runs out.

## From the range to the road

The [self-found route](../../tests/test_self_found_breakthrough.gd) used rewards, drops, salvage, forging and a reload. With Split Shot and Shared Prey, refining **of Echoes** on a Gale Recurve moved Chain Chance from 49% to 52%. The average rose from 0.98 to 1.04 arrows per hit. At 93 possible generations the estimate rose from 42.51 to 972.87 hits per shot. I checked the forecast, the confirmed change and the restored build.

| Manual Colossus, seed 52969 | Starter gear | Earned gear and talents |
| --- | ---: | ---: |
| Arrows per hit | 0.31 | 1.16 |
| Full contract in ticks | 8,036 | 3,741 |
| Boss fight in ticks | 3,302 | 311 |
| Largest landed group | 1 | 34 |

The two Rangers also differed in level. This compares play routes, so the entire speedup cannot be attributed to one roll. The earned Ranger landed 225 hits in eight casts against the boss, earned all four proofs and reached g64 in Manual. A separate scripted tour used the exponential preset after Main 05, completed Auto certification and both hunts at all three ranks, checked a three-trip patrol and reached the ending with two Spire solutions. It also reloaded the save and revisited Hearthside.

## What I looked at

- I reviewed the opening drill, the walk to the East Gate, residents, the journal, battlefield transitions, shot trails, incoming strikes, pickup marks, results and the workshops. The [art record](../art-production/northstar-v01/README.md) covers the 93 original images and the drawing and packing scripts. A rebuild reproduced the 192 runtime textures. Imported pixels matched all 47,931,799 source pixels, including transparent areas.
- A motion probe sampled four positions per tick over 74,475 ticks. At 242,340 warning samples, the visible Ranger and the simulated Ranger agreed about being inside or outside the danger area. The probe also checked charge contact and whether targets in range stayed on screen.
- The rendered campaign tour recorded 107 English and 34 Chinese views. Across 4,746 control, text and tooltip records, no measured label lost a visible line and no single-line string exceeded its control width by more than two pixels. These checks cannot detect every overlap in custom drawing. I inspected captures and motion separately.

## Why six Classic replay references changed

[Classic room sessions](../../src/game/combat_room/room_session.gd) include a digest of four content files in every recorded state. A comparison against `1f65f0e` found 17 changes to names and descriptions in `early_items.json` and `ranger_presets.json`. They include the names Split Shot and Shared Prey. The other two inputs were unchanged.

I ran the mixed, elite and boss probes in Manual and Auto with seed 52969. In a separate diagnostic I checked the new content digest on each snapshot and substituted the previous digest only on the copy sent to the canonical encoder. All six previous chains matched across six starting states and 5,846 ticks. The [regression](../../tests/test_state_chain_golden.gd) now expects the new digests with the same tick counts, terminal flags and outcomes. Production hashing is unchanged. The end-to-end hashes for Classic and the side view stayed the same.

## Replay and desktop checks

I kept the original saves and ran the tests in the project environment. Each graphical review used an authenticated Xvfb display with TCP disabled. The campaign and desktop tests ran on display `:102` at 1920 × 1080. The two fresh Linux sessions used a 1600 × 900 game window. Godot used the compatibility renderer and Mesa 25.2.8 llvmpipe. These checks establish layout, inputs and behavior on software GL. They do not establish hardware performance.

- Early builds flagged the Classic state references, the taller Loadout frame, an old talent color name and a Forge heading at 1024 × 576. I verified the state change above, updated the size and palette expectations and restored wrapping. A regression checks the short Forge forecast.
- The first installed Linux playthrough exposed errors when closing a dropdown. I reproduced them in the equipment filters with no change of language. The shared picker now opens the themed list in its own window on X11 and accounts for the parent window offset. I checked the contract list, inventory sorting, stat and tier filters, language, display resolution and menu size with pointer selection and keyboard dismissal.
- I checked 2,587 input files before and after `./scripts/with_env.sh ./scripts/build.sh`. The suite passed all 255 tests. Classic and side-view replays matched at 30, 60 and 144 Hz and with presentation disabled. All three exports completed and Linux passed the smoke test from an empty directory.
- Both display-only suites passed. I verified five workshop captures at 1024 × 576 and 1280 × 720 and 54 lighting, reveal and silhouette captures. The final campaign repeated all 15 trips. The two gate readings now say “Choose Contract” on arrival in the selected language. The other 139 sets of control readings matched the preceding run. The largest image differences came from the live patrol and the fire at the anvil.
- I ran `release.sh verify` locally and verified the three package checksums. All 365 imported textures and five fonts in each package matched the project imports. The Windows and macOS launcher images matched the originals at 256 and 1024 pixels respectively. I ran the Linux executable and replayed the Windows and universal macOS game data with Linux Godot. All three reached the expected ending hash. Native Windows and Mac launches remain untested. The Mac build uses an ad hoc signature. This pass did not publish a release.
- I played the Linux download with keyboard and mouse on a fresh profile. I finished the English drill, walked to the East Gate, tried the three previews at Iven’s range, read the journal and quit. On relaunch I switched to Chinese and won First Hunt in 3:23 with 57 kills, 187 shots and 246 hits. I recovered Keen Piercer Gloves and an Echoing Hourglass Quiver. I found the quiver in the name key, checked the comparison, equipped it and quit through the menu. I reopened a copy of that save at 1024 × 576 and 125% menu size on a 1600 × 900 screen. The board and Loadout both showed 37% Chain Chance, up from 31%. The contract list, filters, controls and item details fit. Switching back to English preserved the worn item.

I used separate negative tests for corrupt input and rejected encounters. The suite also opens five older portrait PNGs directly to compare their sources and imports. Those tests emit diagnostics. The current conversation portraits use the Northstar voices set. The three interactive Linux launches exited cleanly. The software renderer reported that it could not set V-Sync. Five of six accelerated X11 ending replays also reported 8 to 15 objects at shutdown with the dummy audio driver. In the three verbose reproductions all 31 objects were WAV streams or their playback objects. All six hashes matched. The shutdown warning remains open.

The local review kit includes a silent, uncut combat replay. Its 4,573 frames show ticks 1 through 4,573. Tick 4,574 settles the fight. The recording includes the last victory animation. The results clock stops at the winning hit. The shorter 64-second film combines several runs. I extracted the kit and checked both players, the bilingual loot guide, the 28-stop gallery and the single-page name key. Neither film measures rendering performance.
