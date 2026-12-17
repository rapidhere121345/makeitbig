# The Silent Spire · Ranger campaign · 2026-12-17

These are deterministic Godot runs on Linux. Human discovery and difficulty still need playtesting.

## Can a fresh Ranger finish?

[Self-found route](../../tests/test_self_found_breakthrough.gd) uses a custom Ranger, board seeds, drops, quest items, talents and forge actions. It stays in Manual through all four proofs, Everlife and six Spire encounters. One interruption broke the final chain. The Ranger rebuilt it and delivered g64 at tick 1,813, about 60 seconds into Zero. No Auto wins or calibration gear were needed.

[Side chapter](../../tests/test_side_chapter.gd) also starts fresh. It selects a calibration build in Chapter 1. After Everlife, a patrol awarded a study point and Split clasp. The test left the first Archive challenge without a reward, then won it in Manual and chose Auto for the following encounters.

| Zero attempt | Outcome | Ticks at 30 Hz |
| --- | --- | --- |
| Pattern, Fold, Crown, Turning, Woven ward | g64 after 65 returns | 1,727 |
| Starter kit after the ending | Timed out with no new victory | 5,400 |
| Prism, Echo, Crown, Turning, Split clasp | Half of F^64(27) exceeded g64 | 1,675 |

The split build crossed the target before the second half arrived. The first five challenges lasted about two to six seconds each on these strong builds. Check whether people can explain the first result and next step without the written guide.

## What else was checked?

- [Number and sequence tests](../../tests/test_spire_numbers.gd) compare small operations with direct evaluation, carry decimal hits, combine halves, cancel a pending half, reject an expired Dash and check that research spends its budget.
- The side chapter reloads before Zero and after taking the socket, resumes the ending, then tests replay and continued play. The prior best cannot win the next fight.
- English and Simplified Chinese captures used a 1280 × 720 viewport, an authenticated Xvfb display and Mesa llvmpipe. Review covered both kits’ controls, combat warnings, the countdown, the entry button and all five ending cards. The first layout hid the Challenge button. The final run checks that it fits and leaves the artwork steady as text changes.
- These checks do not measure hardware graphics performance, validate every display scale or establish how long a first-time player needs to discover a build.

## Delivery gate

The full build passed 246 checks with zero failures or GDScript runtime errors, including the 600-room replay matrix. Linux, Windows and Universal macOS exported successfully. Linux passed the empty-directory smoke check. Native Windows and Mac execution belong to the release workflow.
