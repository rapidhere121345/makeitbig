# Ranger playability review · 2026-12-16

The working tree was based on `1b8a68c947fd90c52cd77df7ea26c4c6ad032219`. The runs used Godot 4.7.2 on Linux.

## Chapter pace and rewards

The scripted player in `tests/test_side_chapter.gd` finished all 15 routes, including save and reload checks. A second local driver also requested Volley, Frost Ring and equipment pickup on the road. Its first five contracts ranged from 3,776 to 4,871 ticks. All timings below use the standard test driver at 30 simulation ticks per second. They measure scripted play and cannot predict how long a new player will take.

| Routes | Ticks | Approximate duration |
| --- | ---: | ---: |
| First five Manual contracts | 4,382–4,631 | 2m 26s–2m 34s |
| Threshold Colossus | 3,956 | 2m 12s |
| Auto certification | 3,167 | 1m 46s |
| Repeatable contracts | 3,286–3,375 | 1m 50s–1m 53s |
| Ironfall, ranks I to III | 3,655 / 3,878 / 4,164 | 2m 02s–2m 19s |
| Prism Ford, ranks I to III | 3,804 / 4,285 / 4,338 | 2m 07s–2m 25s |

The first five Manual contracts previously took 13,731–14,232 ticks. Shorter gaps and 18 packs per regular expedition bring the encounters closer together. After the two opening packs, typical packs contain three or four enemies. Boss expeditions use 20 packs.

All six Stonechannel ranks returned exactly three items and no bonus caches. Affix counts ranged from one to three. The cache tests cover authored slot priority, reachable loot, skipped caches, and preservation of the regular reward roll. The technique tests cover key input, minimum level, cooldown, area hits, charge interruption, elite immunity and out-of-range casts.

## Visual review

Captured the running game under a private Xvfb display with Mesa llvmpipe. These captures establish layout and visibility only. Two reviewers examined the combat and menu captures at 1280 × 720 or in contact sheets. The Ranger progression page also rendered at 1600 × 900.

- Incoming damage moved below outgoing numbers after the reviewers found a collision at close range. The repeat capture separates all three values. Ground hatching remains visible behind Volley and Frost Ring. The two technique demonstrations used staged enemy positions in an Ironfall replay.
- The East Gate and the Contract Board both open hunt selection. Departure requires a choice. English and Simplified Chinese journal and contract screens were reviewed. The skill names now update when switching languages with the board open.
- The English story fell from 4,291 to 2,978 words counting chapter and unit titles, objectives once per unit, journal pages, conversations, town updates and growth reactions. Each story string has a Chinese counterpart.

## Deterministic replays

The shorter side-view simulation intentionally changes the boss replay from 13,362 to 3,888 ticks and Auto certification from 12,778 to 3,128. Both settlements completed and reached the ending. The replay harness uses its own driver and starting conditions, so its timing differs from the chapter test.

| Mode | SHA-256 |
| --- | --- |
| Side view | `42a6f0f6d509cc9aec68917261b1005b5493243200f61a86870b244943e76b24` |
| Historical geometry | `9def393b8eda3e520dded92c9b6b3d4635ca1005b4655e10b5c10e83a2e2cdcb` |

## Build and desktop checks

The first complete test run passed 241 of 242 checks. The UI style test caught a left border on selected buttons and a tinted focus overlay. Restoring the underline and transparent focus center fixed both assertions. Two reviewers rechecked the rendered controls. Font coverage included 1,102 characters across three font roles.

The fresh `./scripts/with_env.sh ./scripts/build.sh` run passed all **242 checks** with zero GDScript runtime errors. The 600-room repeatable matrix and the fixed-room state chains passed. Both replay modes matched their references at 30, 60 and 144 Hz and with presentation disabled. All three desktop exports completed. The Linux smoke test launched from an empty directory and passed.

The Linux executable ran the graphical side-view replay under llvmpipe. Godot on Linux separately loaded the Windows executable's embedded data and the macOS app's game pack. All three reached the ending with the same side-view hash. The macOS export contains arm64 and x86_64 with an ad-hoc signature. Native Windows and macOS execution remains unverified. The local Linux and Windows preview archives were unpacked in memory and compared to the exported binaries. The macOS archive passed its checksum.

Six standalone test processes reported resources still in use at exit. The UI kit test also reported outstanding font and text handles. The graphical Linux replay reported two objects left at shutdown. A verbose repeat identified a WAV stream and two playback objects. Both graphical runs exited successfully with the expected hash. The software display lacked V-Sync. No hardware performance measurements or public release were made.
