# Ranger visual playtests • 27 December 2026

Base version v1.0.1 at `77820fb`. All three rounds used the side-view Ranger.
The goal was to make a growing shot easier to follow, give Hearthside a
stronger winter identity and let a moving Ranger collect equipment reliably.

## How to repeat the checks

Run Godot 4.7.2 through `./scripts/with_env.sh` with a private Xvfb display,
TCP disabled, Mesa llvmpipe, the compatibility renderer and dummy audio.
Use 1280 × 720. Start a fresh profile and do the opening drill with D,
Shift, Space and Enter. Travel through Hearthside to the training target.
Use Manual with seed 311 for the five main contracts. Before launching the
Colossus, select the exponential Ranger preset and run its Training Trial.

The visual probe used the shipped game root, the Manual action helper from
`tests/test_side_chapter.gd` and extra pickup input on First Hunt. It stepped
the game at 30 ticks per second and sampled rendered frames. The drill and
the final running pickup used mapped key events. The comparison reel labels
slow motion, stills and different pickup sampling rates. This is a scripted
visual check. Player preference and hardware performance remain unmeasured.

## Round 1 • Arrow impacts

In the opening exchange, the old impact broke into dark outlined dots. Even
large Colossus hits had nearly the same footprint. The new sparks follow
the incoming flight. Groups of four or more add a crescent. The label can
keep adding damage while a single fan of sparks develops on that target.

Check the first bow release and contact, then watch the phase change and a
return during a ground warning. The damage numbers and warning edges stayed
visible. The growth regression reached a group of 256 and 511 total impacts.
The captured boss sequence recorded 552 hits and 104 health at tick 3942
both before and after the changes.

## Round 2 • Hearthside

The lamp supports looked bare. Lantern brightness also stayed constant
because the original pulse exceeded the light mask's maximum value. The
revised fittings have a broken snow edge, silver fir banners and swaying
pennants. Smithy smoke, forge sparks and proxy reflections use separate
clocks. Checked the board, workshop, training target, crystal and exit.
After revising the first striped roof, reviewed motion across 45 samples
at 15 Hz. The town navigation and dialogue test passed.

## Round 3 • Running pickup

On the first equipment drop the bow and chest overlapped. Equipment now
rises above a nearby chest or shrine while its pickup position stays on the
ground. The near prompt identified the Ash Longbow in both languages.

Hold D, Space and F on approach. The item moved to the Ranger on confirmation.
The pickup authority recorded one receipt. Releasing F and suspending input
both stopped gathering. An out-of-range request failed without consuming
the item. Holding F through a shrine preserved the choice and pressing F
again healed the Ranger. The inventory still settles at the end of the run.

The five completed Manual runs matched the original visual probe for ticks,
health, shots, hits, cache counts and settled drop counts. The First Hunt
probe ended at tick 4510 with 178 shots, 231 hits and three settled drops.
The normal chapter test uses a different pickup policy and settled two.

## Final verification

The full build passed 246 checks with zero failures or GDScript runtime
errors. The run included the 600-room matrix and the classic and side-view
replay references at 30, 60 and 144 Hz and with presentation disabled.
The separate windowed production assembly and facility detail probes
passed. I checked the Loadout and Training captures at 1024 × 576 and
1280 × 720.

Linux startup passed from an empty directory. The graphical Linux executable
and both other desktop packs loaded by Godot on Linux matched the expected
side-view replay through the chapter ending. The universal Mac archive passed
its checksum, architecture and ad-hoc signature checks. Native Windows and Mac
play remain unverified for this local build.

Six standalone tests reported resources still in use at shutdown. The
graphical export replay logged a V-Sync warning on the software display.
No upload or public release was made.
