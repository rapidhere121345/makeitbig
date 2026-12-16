# Continuous expeditions and Contract Results · 2026-12-15

The side view now connects encounters within each contract. One runtime carries position, time, health and cooldowns across the route. Authored objectives and loot settlements still use the existing campaign plan internally. The training drill and classic combat retain their existing structure.

## Gameplay

The chapter test ran the opening drill, five main contracts, the Colossus, Auto certification and save reload, then completed an equipment contract in Manual and a tally contract in Auto. All nine scripted contracts ended in victory. Their lengths ranged from 12,117 to 14,232 simulation ticks at 30 Hz, about 6 minutes 44 seconds to 7 minutes 54 seconds. The script checked continuity between encounters and cumulative totals on both repeatable routes. These timings describe the selected seeds, loadouts and input script.

## Visual review

Godot 4.7.2 rendered the side view on a private authenticated Xvfb display with TCP disabled using Mesa llvmpipe. Two reviewers inspected English and Simplified Chinese results, the travel transition and the phase-two attack warning at 1280 × 720. The new panel drawing reuses the Ranger crest, the grain inside the existing action button and the HUD pixel glyphs. The featured item keeps the original 64-pixel display size in a larger brass mount.

The first pass showed the comparison label touching the button trim and the second row of Proxy Cores disappearing under the scroll edge. A new capture after adjusting the spacing showed clear end caps and all four cores in view. The item details, second drop and expanded report were also inspected. The local comparison viewer in `build/current/expedition/index.html` embeds ten scenes. A Node check exercised all scene buttons, image switching and keyboard wrapping.

## Validation and limits

- The full build passed 241 checks with zero failures and no GDScript runtime errors. The repeatable encounter matrix covered 600 rooms and 56,829 ticks. Both replay references matched at 30, 60 and 144 Hz and with presentation off.
- The side-view replay now follows the longer contracts. Its reference is `95f945cb823e7c16329d23216ff28466efbbb2c954c223a481cf448da7437047`. The classic reference stayed unchanged.
- The Linux export booted from an empty directory. A separate graphical run of the binary reached the ending with two settlements, 13,362 boss-route ticks and 12,778 Auto ticks, matching the side-view reference.
- All three desktop packages contained the expedition, engraving and HUD scripts. The universal Mac archive passed architecture and checksum checks. Windows and macOS were not launched.
- The software renderer reported unsupported V-Sync. Six test shutdowns reported resources still in use. The exported Linux replay exited cleanly. This review makes no hardware performance claim.
