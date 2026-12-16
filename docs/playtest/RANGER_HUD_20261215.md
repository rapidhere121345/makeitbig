# Ranger HUD, equipment and combat acceptance

Run on 2026-12-15 against the working tree based on `d6ae6cc`. Godot 4.7.2 ran as UID 1000 in the portable environment.

## Player-facing checks

- Results to Loadout used a First Hunt reward. The captured Lineage Quiver opened in the off-hand slot and previewed a continuation chance increase from 31% to 37%. Equip, unequip and return were exercised by the round-trip test.
- English and Simplified Chinese Results and Loadout were reviewed at 1280 × 720 and 1600 × 900. The Hunter's Mark hint fits in the shorter view. The display probe also covered 1024 × 576, long item identifiers and Training.
- Hearthside and First Hunt show the revised lighting, snow and actor contrast. The combat review covered a live target, empty skill slots, an active mark, firing, cooldowns and a boss windup. The presentation assembly and facility display probes both passed on a private authenticated Xvfb display (`:99`, TCP disabled) with Mesa llvmpipe. These checks establish visual correctness only.
- Two reviewers independently inspected the refreshed HUD. In the opening boss fixture at tick 55, the Slam warning has about 29 pixels of space above the dock at 720p. The matched post-impact frame at tick 78 shows both fighters. The camera widens the boss room on short viewports, allowing fractional zoom. The inverse pointer projection is covered in the battlefield test.
- The live skill state can extend beyond the 58-pixel art within its 96-pixel button. The 720p captures showed no collision with the adjacent caption or hotkey. The centered dock owns its clicks. The empty-ground tests explicitly verify that the sampled world point lies outside the interface.
- The [HUD](../art-production/ui-hud-v01/README.md) and [workshop and chest](../art-production/ui-loot-v01/README.md) recipes identify the four original illustrations and their import settings.

## Simulation and replay reference

Dodge and Dash queue during the final three cooldown ticks. A mobility press too early to queue no longer suppresses a simultaneous valid shot. Interrupting an unreleased draw with mobility refunds its cooldown. Released shots retain the cost. Auto evaluates clearance from multiple enemies when retreating.

The controlled 60 Hz comparison used the historical circle profile. Removing the draw refund by itself reproduced the old hash `c7353c04f81f9c497654a47fd4909fa20a72b49eff53cee3f7bde4d8d4b7df02`. Restoring it changed just two fields in the serialized result summaries.

| Recorded field | Original | Revised |
| --- | ---: | ---: |
| Manual Colossus contract ticks | 1,849 | 1,830 |
| Manual Colossus contract casts | 121 | 129 |
| Auto certification ticks | 189 | 189 |
| Auto certification casts | 4 | 4 |

The recorded outcomes, defeated counts, room completion, proxy rewards, unlocks and final route matched. The new simulation reference in `scripts/test.sh` is `9def393b8eda3e520dded92c9b6b3d4635ca1005b4655e10b5c10e83a2e2cdcb`. The 30, 60 and 144 Hz replays, the 60 Hz presentation-off replay and a separate 60 Hz replay in the exported Linux executable all matched it.

## Desktop build

`./scripts/with_env.sh ./scripts/build.sh` exited successfully with 229 checks passed, zero failed and zero GDScript runtime errors. The two repeatable contracts completed 600 rooms over seeds 0–99 with 600 victories and 56,829 total ticks. Linux started from an empty directory. Windows and Universal macOS were exported only. The macOS check reported both arm64 and x86_64 with ad-hoc signing.

| Local artifact under build/current | SHA-256 |
| --- | --- |
| linux/make-it-big.x86_64 | `6bca3298cedff18801b8a074f08b49cbd92d27dd99d7d4c9a967e607a053c4ad` |
| windows/make-it-big.exe | `9037b1442f197bdb1cbbd6c04e811904fd2bf19ca044446a9851a64db5ae123a` |
| macos/make-it-big-macos-universal.zip | `fd978736b1f08f3e39828f5aba8b93606e531aeb9a0952e468f5cf64a2a1279b` |

Several runs emitted Godot shutdown diagnostics. The exported Linux replay exited with status zero but reported 205 ObjectDB instances and nine resources still in use. Cleanup remains unresolved.

Local evidence under `build/current/loot-review/` includes `gate.log`, `final-display.log`, `export.log`, `review.html` and `hud-replay.html`. The eight-second clip was captured in the real boss room with scripted Manual commands at 30 simulation ticks per second. The local evidence and packages are ignored build output.

## Ground contact follow-up

The live combat ground pass now draws the tower and ruin shadows before actor shadows and attack warnings. A new windowed assertion checks the complete structure list after drawing. A separate regression exercises a sloped wall and its front corner on two surfaces. Grounding, actor presentation, world occlusion, loot command and mainline loot tests passed, along with both windowed checks for production assembly and facility detail.

Two reviewers compared matched 1280 × 720 Godot captures on Mesa llvmpipe. Hearthside shows the lantern bases, racks and forge. Snowbound Road uses a staged pickup from the first elite contract at tick 90 to compare the crystal and tower footing. That fixture changes only the capture session. The Colossus view shows the walls at tick 55. The final pass reduced the density and contrast of snow chips and softened earth highlights. The local comparison at `build/current/ground-review/review.html` includes the three pairs, a draggable divider and magnification.

The subsequent full build passed 229 checks with zero failures, including 600 simulated rooms. The Linux export passed startup and reproduced the simulation hash above from an empty working directory at 60 Hz. The same shutdown diagnostics persisted with 205 ObjectDB instances and nine resources. Windows and Universal macOS were exported. Native startup on those systems was outside this Linux run.

| Updated artifact under build/current | SHA-256 |
| --- | --- |
| linux/make-it-big.x86_64 | `643bcef8517953a33d696545db95aaf29835a0dc7fc91c95a9f76a13c39a3e3b` |
| windows/make-it-big.exe | `dcf83be78cd381dce7cd2d47b12c7467c9f08609198b9fd8d69513b1c829038b` |
| macos/make-it-big-macos-universal.zip | `9fc09565d7d7dbd334676f81e2c36aa046d80fd577c66e93fa5507c79ff33099` |
