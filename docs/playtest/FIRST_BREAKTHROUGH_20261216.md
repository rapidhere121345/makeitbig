# The First Breakthrough · 2026-12-16

**Question** — Can a Ranger experiment with a build, take it into combat and see where a chain stopped?

## What the numbers mean

| Test | Observed result |
| --- | --- |
| [Training experiment](../../tests/test_arrow_breakthrough.gd) | With both connections, a change from 49% to 51% continuation raised expected successors from 0.98 to 1.02. Without the mark, the result was 0.51. The original build was unchanged. |
| [Combat fixture](../../tests/test_side_arrow_trace.gd) | At 100% continuation, one shot landed 256 arrows together after eight turns. The 511 impacts include the original. The next 512 expired before landing. |
| [Chapter replay](../../tests/test_side_chapter.gd) | On the Colossus route, seed 311, the calibration build fired 99 parent shots for 552 arrow hits. Its largest landed group was 24. Auto certification peaked at 8. The earlier record survived a reload. |

The fixture isolates group arithmetic. The chapter replay uses a preset.

## Fresh save without a preset

The [self-found regression](../../tests/test_self_found_breakthrough.gd) drove two new Rangers in Manual on the board’s suggested seeds. One kept the starting equipment. The other took the campaign gloves and ring, ran six affix hunts and three equipment hunts, and used the forge. On this route, refining the bow took continuation from 49% to 52%. Expected successors went from 0.98 to 1.04. The same build and Training result survived a reload.

A glove inscription brought the ratio to 1.16. Four talents raised projected turns from 93 to 111 at the same ratio. On seed 52969 the Colossus encounter took 3,302 ticks with starter gear and 311 with the finished build. Both won. The finished build landed 34 arrows together. These timings exclude the road and the extra hunts. The comparison measures the whole build, so it cannot isolate the bow’s effect.

## Rendered review

Godot 4.7.2 on Linux, authenticated Xvfb, Mesa llvmpipe, 1280×720. A scripted Ranger completed the drill and chapter contracts, inspected a bow, ran Training, toggled all three workbench options and opened the Colossus battle details and Town News. The harness exited 0. English and Simplified Chinese captures confirmed the checked controls, readable record, stop counts and localized town entries. This checks layout and interaction only.

A player test still needs to establish whether someone can predict a useful change, find the gear and voluntarily try again without following a recipe.
