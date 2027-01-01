# Acceptance Records

The retained records describe historical runs, not the current checkout's test
status. Consult logs and run fresh checks before making a new acceptance claim.

The game starts in the side view, and `-- --classic` reaches the overhead
implementation. The records below are listed newest first in each section.

## Current side-view records

- [Northstar visual and equipment review](NORTHSTAR_20261231.md) follows an item from pickup to comparison and checks the first split build, the ending, the bilingual screens and the desktop exports.
- [Ranger campaign replay and desktop review](RANGER_COMPLETE_20261228.md) follows the self-found Ranger from Training to g64, with hunt timing, patrol filters, story, audio and packaging checks.
- [Ranger campaign and production review](RANGER_PRODUCTION_20261228.md) covers a keyboard run, campaign progression, transferable effects, patrol goals, controlled Spire trials and desktop checks.
- [Three Ranger playtest rounds](RANGER_THREE_ROUNDS_20261227.md) covers directional impacts, Hearthside lighting, holding F to collect equipment, bilingual pickup prompts and export checks.
- [Ranger field and Hearthside review](RANGER_REFINEMENT_20261227.md) covers First Hunt variety across 36 runs, arrow timing and growth, bilingual comparisons, desktop exports and replay checks.
- [The Silent Spire](SILENT_SPIRE_20261217.md) covers the self-found Manual route, two Auto solutions, interrupted hits, the ending and bilingual checks.

- [Farther Along](FARTHER_ALONG_20261216.md) covers background patrols, four proof fights, Manual progression, the irreversible altar decision and bilingual review.
- [The First Breakthrough](FIRST_BREAKTHROUGH_20261216.md) covers Training experiments, real arrow groups, saved records and bilingual screens.
- [Ranger playability review](RANGER_PLAYABILITY_20261216.md) covers the shorter chapter pace, three-item rewards from all six Stonechannel ranks, the Ranger technique tests, the two-reviewer visual pass, the shortened English story, the shortened side-view replay reference, 242 passing checks, all three exports and the Linux checks of the Windows and macOS packages. Native Windows and macOS execution remains unverified.
- [Stonechannel](STONECHANNEL_20261216.md) covers both Act II hunts, three ranks, save reload, the campaign digest and desktop content checks.
- [Continuous expeditions and Contract Results](SIDE_EXPEDITIONS_20261215.md) covers the nine scripted routes, bilingual reward panels, desktop builds and Linux replay.
- [Town and combat HUD](SIDE_HUD_20261215.md) covers the new icons, bilingual captures, interaction checks, desktop exports and Linux replays.
- [Side-view cast and equipment](SIDE_CAST_20261215.md) covers the redraw, gameplay captures, 240 passing checks and desktop package verification.
- [Ranger typography](TYPOGRAPHY_20261215.md) covers the approved fonts, bilingual visual checks, narrow results layout, 239 passing checks, package contents and Linux replays.
- [Ranger side-view chapter](SIDE_VIEW_20261215.md) covers the street, combat timing, visual checks, 239 passing checks, both replays and Linux export validation.
- [Ranger HUD, equipment and combat](RANGER_HUD_20261215.md) covers the bilingual visual review, changed combat replay reference, 229 passing checks, exports, Linux startup and remaining shutdown warnings. It predates the side view.

## Archive

The twenty reports in [archive/](archive/) cover 2026-10-22 to 2026-11-01. They
record the overhead game and the host and release work of that period.

- [Crafted UI materials](archive/CRAFTED_UI_20261101.md) covers the generated workshop backdrop, primary-action plaque and Ranger crest with exact prompts and deterministic packing, plus warm charcoal controls. Rendered English/Chinese fixtures, a 222/0 gate, 600/600 encounters, matching replays, three exports and Linux smoke passed, and local `v0.1.1-ui.2` was packaged. No native Windows/macOS execution.
- [Modern UI refinement](archive/MODERN_UI_20261101.md) covers open workspaces, fewer frames, shared sans-serif reading text and clear primary/focus states, with rendered and localized layout evidence.
- [Art consistency refresh](archive/ART_REFRESH_20261101.md) covers the new title plate, facility marks and an epilogue rebuilt from the town textures of the time, and the scoped retirement of superseded runtime art with source provenance retained.
- [Linux playtest and optimization](archive/PLAYTEST_OPTIMIZATION_20261101.md) covers a device-input playtest and three bounded refinement rounds (result metrics above the fold, compact skill copy, quit/cancel, save persistence across relaunch). A 221/0 gate, 600/600 encounters and matching replays passed, and the local candidate `v0.1.1-playtest.1` was verified.
- [Battlefield completion and refinement](archive/REFINEMENT_20261101.md) covers terrain-aware Auto retreat, safe presentation reloads, pure terrain authoring and source-hash reconciliation with unchanged runtime PNGs. A 221/0 gate, 600/600 encounters, an unchanged replay hash, all three desktop exports and Linux smoke passed. It closes the earlier macOS-template blocker.
- [Terrain battlegrounds and task stages](archive/BATTLEFIELDS_20261028.md) covers five generated environments and painted camera extensions, native terrain contacts, two/three-stage tasks, bridge routing and pointer fixes. 29 rendered fixtures, 220/0 tests, 600/600 encounters, matching replays, Linux/Windows exports and Linux smoke passed. The local macOS export was blocked by the missing matching template.
- [macOS Universal support](archive/MACOS_SUPPORT_20261028.md) covers the Apple Silicon/Intel export, package integrity checks, download-page support, and native ARM64/Intel signature, startup and full replay checks that passed. The local frozen gate passed 216/0.
- [Release candidate play-test](archive/RELEASE_PLAYTEST_E712CCF_20261026.md) covers real-input windowed play of the frozen `e712ccf` Linux export on Xvfb/llvmpipe (title to town, two Manual contracts, Training, zh_CN round trip) plus a fixture-driven Auto room, Ending and Proxy Bay install. It found no blocker, six cosmetic notes, no menu Quit entry, and the Colossus fight was not reached.
- [Refactor acceptance](archive/REFACTOR_ACCEPTANCE_20261026.md) covers a frozen full gate (214/0) and an exported-binary replay hash that passed on `e4d1b49`. A windowed Xvfb/llvmpipe play-through from title to forge, training, loadout, Chinese UI and a boss defeat found no refactor regression. Auto and the unlocked Proxy Bay were not reached (locked behind the first Colossus kill).
- [Language, modern displays, and character contrast](archive/LANGUAGE_DISPLAY_READABILITY_20261026.md) covers Simplified Chinese selection, display/menu scaling, bounded 4K rendering and live-actor silhouettes. Rendered checks and the frozen full build/export/Linux smoke passed.
- [Town responsiveness and street layout](archive/TOWN_PERFORMANCE_LAYOUT_20261026.md) covers CPU optimizations, road-facing facilities, clearer bridge landings and joined east walls. 27 captures and the frozen full gate passed, and build `20261026-081845-5f4edd733ff5` was packaged.
- [Ground contact and local lighting](archive/GROUNDING_LIGHT_20261025.md) covers actor contact shadows, object base seams and restrained local light, with final visual/full-build acceptance and the published build `20261026-043825-5f4edd733ff5`.
- [World expansion and modern displays](archive/WORLD_EXPANSION_20261025.md) covers the winding river, two bridge orientations, perimeter scenery, varied houses, distinct combat rooms and display settings. 16 rendered captures and the frozen full gate passed. The local release `20261025-190800-5f4edd733ff5` preserved all prior builds.
- [World and UI polish](archive/WORLD_UI_POLISH_20261025.md) covers 50 ground details, original skill icons/effects and a full UI review. 330 UI checks and 148 required arena checks passed, along with the frozen build, export and smoke. Local release `20261025-105508-5f4edd733ff5`.
- [Actor redraw](archive/ACTOR_REDRAW_20261024.md) covers the new Ranger, residents, enemy families and articulated boss. Actor and mounted-combat rendered acceptance passed, as did the frozen gate and local release `20261025-054740-5f4edd733ff5`.
- [Angled-world demo](archive/ANGLED_WORLD_DEMO_20261024.md) covers certified angled scenery and ground footprints, with the earlier published build `20261024-172341-5f4edd733ff5`.
- [2.5D world traversal](archive/TOWN_2P5D_TRAVERSAL_20261024.md) covers ground footprints across town and battlefield scenery. 810 town and 129 required arena render checks, the frozen full gate and local release `20261024-153604-5f4edd733ff5` passed.
- [Town and battlefield visual-quality pass](archive/VISUAL_QUALITY_PASS_20261023.md) covers bounded mounted visual acceptance, a 600/600 encounter matrix, a frozen full build/export/smoke pass and the local publication `20261023-141101-5f4edd733ff5`.
- [Devbox migration, cleanup gate and GitHub Release migration](archive/ARCHIVE_ENVIRONMENT_AND_RELEASE_MIGRATION_20261022-28.md) condenses three superseded reports to scope, commands, results, hashes and remaining limits. They cover the devbox transfer with English and network checks and its target full gate, the post-launcher-fix 1204-file frozen gate, and the GitHub Release migration, which retired the HTTP page, preserved 29 archived files and published `v0.1.0` with all six asset hashes.
- [Town fade and world v02 records](archive/ARCHIVE_TOWN_FADE_AND_WORLD_V02_20261022-23.md) condenses ten superseded reports to date, scope, outcome, build id and the superseding work. They cover the modular foundation and calibration, the Loadout sample, the silhouette fixture, primitive and native fade with the 20261023-105532 gate, Round-2 runs, generated world v02 with the 20261023-195126 build, and the rejected coarse scenery polish.

## Earlier Reviews

The October 18–22 incremental GPU, town collision, English-preparation, and
spatial-audit reports were consolidated during cleanup. Their original text is
retained in Git at `3c90f0bdd0`, the commit before the `07a1d01834` cleanup,
under `docs/playtest/` and `docs/rebuild/SPATIAL_AUDIT_20261019.md`. Use
`git show <revision>:<path>` when exact historical reproduction steps are
needed. Ignored raw captures and failed or interrupted logs were not deleted.

Those rounds recorded fixes for visible collider polygons, foreground lookup,
dialogue/Report focus, range messages, town fence/log trapping, bridge boundaries,
and cutout shader compilation. Later modular work fixed shader double sampling
and introduced authored reveal. Do not reintroduce earlier fading rules or treat
the original defect lists as current bugs. Those mechanism checks alone did not
establish production-town acceptance. The later world-expansion and town-layout
records in the archive document that work.

## Follow-ups to Recheck

These notes date from 2026-10-26, when the overhead game was the only route.
They are historical gaps or observations, not newly reproduced defects. The
current records above still report shutdown resource warnings and unverified
native Windows and macOS execution.

- Pointer combat against close/moving targets, blank clicks, and rapid movement
  needs a continuous rendered playtest. Earlier UI click-through fixes alone
  did not establish full mouse-combat acceptance.
- Review the expanded result report's last Next Step line, room completion
  indicators, positive Training verification, and Manual loot pickup timing.
  Earlier reports lacked positive coverage or recorded potentially stale UI
  findings. Inspect current code before changing behavior.
- Check hero contrast on snow, close-contact friend/foe readability, wall-foot
  alignment, and training health/feedback indicators in the current art.
- Replay the south-shore route near `(790.58, 874.11)` during town acceptance.
  An old report recorded a trap. The current scene includes `south_bank_seal`.
  The old coordinates are a regression route, not proof the trap remains.
- Dummy-audio captures did not validate sound, mixing, or audiovisual sync.
  Shutdown resource warnings and an isolated unexplained exit did not establish
  a long-run memory/stability result. Native Windows execution and performance
  remain separate acceptance work.
- An early interactive review's backlog recorded no observed health loss while
  surrounded for 200+ ticks, with reproduction pending. Verify the intended
  surround damage cadence in current code and a rendered run instead of
  asserting a current gameplay bug.
- The old spatial audit suspected combat plan-alpha and the hero cutaway both
  process the same actor pair, leaving rear actors gray, and its 2026-10-20
  fix addendum did not mark that overlap resolved. Verify which pipeline owns
  pair dimming today before changing it.

Historical raw-evidence roots include `build/current/gpu-ux-review-20261018-*`,
`gpu-visual-r3-glm/`, `town-cutout-r4d/`, and `english-visual-20261024/` beneath
`build/current/`. Names are evidence identifiers, and the last tag is not the
actual run date. Availability of these old local directories is not assumed
after migration.
