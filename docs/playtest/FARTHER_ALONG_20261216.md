# Farther Along · 16 December 2026

## Playable path

The shipped side view opens **Farther Along** in Hearthside after the first Manual Threshold Colossus kill. Press **P**. The two Stonechannel roads still require Auto certification. The four proofs can be finished before that exam.

## Evidence

- [Self-found Ranger](../../tests/test_self_found_breakthrough.gd) used the real board, earned drops, forged and equipped items, reloaded the save, and reached R = 1.16. With zero Auto victories the Ranger completed Ironfall Galleries, Prism Court, Blight Gardens and Hushed Hall with 47, 100, 34 and 97 health respectively out of 100. The altar accepted the four proofs.
- [Chapter regression](../../tests/test_side_chapter.gd) rejected a patrol on an uncleared road and an early altar choice. Three Prism Ford patrols settled nine items while Training stayed open. The running hunt kept its build after a gear change. The next hunt used the new one. A separate continuous patrol stopped on an actual tier III or better continuation roll.
- A Manual Ironfall attempt banked an interval before defeat. The credit survived a fresh root and reload. Auto subsequently earned all four kills and twelve intervals. The test exercised the review and confirmation buttons, compared the resulting inventory with the preview, verified the choice survived a restart, and stood in sustained hammer strikes. The Ranger was displaced and stayed alive. A later Ironfall patrol awarded three items with no remaining Maximum Health roll.

## Screen review

Two reviewers inspected 1280 × 720 game captures. English and Simplified Chinese chapter and altar text fit. We clarified the converted affix count, put brackets around the P shortcut and improved the contrast of Immortal hit feedback. The four guardians share the Colossus animation sheet with individual tints and arena patterns.

Godot 4.7.2 used Mesa llvmpipe with private Xvfb authentication, display `:99`, TCP disabled and dummy audio. The accelerated capture script initially reported three WAV playback objects at shutdown. A repeat with a one-second audio drain before teardown exited cleanly. These captures establish visual layout only. They do not measure GPU speed or certify audio playback.

## Scope

The tests use scripted inputs. Human difficulty, discoverability and very long unattended patrols still need player feedback. Patrols run only with the game open. The retired overhead combat path does not implement the new side-view chapter.

## Local release gate

The full build finished with 245 checks passed, zero failed and no GDScript runtime errors in the test gate. Linux, Windows and Universal macOS exports completed. The macOS verifier found both arm64 and x86_64 slices and an ad-hoc signature. The Linux smoke completed from an empty directory. Native Windows and Mac runs belong to the tag workflow.
