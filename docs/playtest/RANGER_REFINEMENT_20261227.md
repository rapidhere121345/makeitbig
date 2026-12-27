# Ranger field and Hearthside review • 27 December 2026

Base revision `6003bfb`, with the local Ranger refinement applied. Godot 4.7.2
ran on a private Xvfb display with Mesa llvmpipe and dummy audio. All project
commands used `./scripts/with_env.sh`. The local reel compares identical
scripted inputs from the release and working tree. The first hunt changed, so
the quarry shots at the same tick contain different groups.

## First Hunt

The scripted Manual player used fresh profiles on seeds 17, 311, 2026,
52969, 77341 and 919919. The probe counted each distinct enemy ID seen alive
after a simulation tick. Very short-lived enemies may escape that count.
Travel includes pickups and shrines. The clock runs at 30 Hz.

| Six runs | v1.0.0 | Revised |
| --- | ---: | ---: |
| Mean duration | 153.6 s | 150.9 s |
| Mean travel | 53.5 s | 52.1 s |
| Pursuers | 310 | 256 |
| Raiders | 20 | 42 |
| Archers | 10 | 42 |
| Ticks with repeated kinds among ticks with multiple foes | 97.6% | 82.8% |

All six runs and 30 additional seeds from 4300 through 4329 cleared with
both specialist types present by pack four. Repetition remains measurable.
The primary observable change was variety. The ordinary scripted duration
changed by less than three seconds. The multi-seed probe used the same
Manual action helper as `tests/test_side_chapter.gd`. The regression test
checks the first four packs on seed 311.

## Visual and interaction checks

- At 1280 × 720 the release frame on tick 16 meets the bow hand. The
  first hit still lands on tick 20. Checked the advancing snow edge, slate
  path, bridge, phase change, warning stripes and return trail.
- The calibrated Colossus run at seed 311 recorded 552 impacts, a largest
  landed group of 24 and generation 14. The separate arrow regression
  still reaches a 256-arrow group and 511 total impacts before expiry.
- Spire Zero reached g64 in 1727 ticks with 65 returns using the scripted
  Auto sequence. The alternate solution took 1675 ticks. Checked the clock,
  guardian and both closing Hearth Hall pages. Checked the last scene in
  English and Simplified Chinese.
- Checked the first replacement, hover, keyboard inspection and filtering.
  Compared two saved report fixtures in both languages at 1280 × 720 and
  1920 × 1080. The displayed estimates belong to separate builds. The graph
  still belongs only to the active build. The standalone capture harness
  must remove its test locale before quitting.
- An initial arena layout regression caught an overlap on the health strip.
  After the correction the critical warning and three-charge bonus fit
  beside one another in English and Chinese. Both HUD test scripts passed.

## Build and replay results

The full `./scripts/with_env.sh ./scripts/build.sh` run passed all 246 checks.
The 600-room encounter matrix passed. The self-found route took R from 0.98
to 1.04 with the bow and to 1.16 with the gloves. Classic and side-view
replays matched their respective references at 30, 60 and 144 Hz and with
presentation disabled. No GDScript runtime errors appeared in the final run.

Linux and Windows x86-64 and universal macOS exported. The Mac archive passed
its checksum, architecture and ad-hoc signature checks. Linux startup passed
from an empty directory. The graphical Linux export and the Windows and Mac
game packs loaded by Godot on Linux reached the chapter ending with the same
side-view hash. Windows and macOS still need native playtests.

Six standalone tests reported resources in use at shutdown. The UI kit test
reported outstanding font and text handles. The software display lacked
V-Sync. The graphical Linux replay reported four objects left at exit.
A verbose repeat matched the replay hash and reported three remaining
objects, one WAV stream and two playback instances.

## Limits

No external player study, listening test or hardware performance claim.
The running poses and shooting poses still share the existing character
atlas. Movement during the draw does not have a separate lower-body rig.
Saved-report comparison does not equip old items or simulate a replay.
No release tag or upload is part of this review.
