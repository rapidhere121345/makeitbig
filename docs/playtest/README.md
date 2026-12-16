# Acceptance Records

The retained records describe historical runs, not the current checkout's test
status. Consult logs and run fresh checks before making a new acceptance claim.

- [Stonechannel](STONECHANNEL_20261216.md) covers both Act II hunts, three ranks, save reload, the campaign digest and desktop content checks.
- [Continuous expeditions and Contract Results](SIDE_EXPEDITIONS_20261215.md) covers the nine scripted routes, bilingual reward panels, desktop builds and Linux replay.
- [Town and combat HUD](SIDE_HUD_20261215.md) covers the new icons, bilingual captures, interaction checks, desktop exports and Linux replays.
- [Side-view cast and equipment](SIDE_CAST_20261215.md) covers the redraw, gameplay captures, 240 passing checks and desktop package verification.
- [Ranger typography](TYPOGRAPHY_20261215.md) covers the approved fonts, bilingual visual checks, narrow results layout, 239 passing checks, package contents and Linux replays.
- [Ranger side-view chapter](SIDE_VIEW_20261215.md) covers the street, combat timing, visual checks, 239 passing checks, both replays and Linux export validation.
- [Ranger HUD, equipment and combat](RANGER_HUD_20261215.md) covers the bilingual visual review, changed combat replay reference, 229 passing checks, exports, Linux startup and remaining shutdown warnings.
- [Crafted UI materials](CRAFTED_UI_20261101.md): generated workshop backdrop, primary-action plaque and Ranger crest with exact prompts and deterministic packing, warm charcoal controls; rendered English/Chinese fixtures, 222/0 gate, 600/600 encounters, matching replays, three exports and Linux smoke passed, local `v0.1.1-ui.2` packaged. No native Windows/macOS execution.
- [Modern UI refinement](MODERN_UI_20261101.md): open workspaces, fewer frames, shared sans-serif reading text and clear primary/focus states; rendered and localized layout evidence.
- [Art consistency refresh](ART_REFRESH_20261101.md): new title plate, current-world facility marks and epilogue, scoped retirement of superseded runtime art with source provenance retained.
- [Linux playtest and optimization](PLAYTEST_OPTIMIZATION_20261101.md): device-input playtest and three bounded refinement rounds (result metrics above the fold, compact skill copy, quit/cancel, save persistence across relaunch); 221/0 gate, 600/600 encounters, matching replays, local candidate `v0.1.1-playtest.1` verified.
- [Battlefield completion and refinement](REFINEMENT_20261101.md): terrain-aware Auto retreat, safe presentation reloads, pure terrain authoring, source-hash reconciliation with unchanged runtime PNGs; 221/0 gate, 600/600 encounters, unchanged replay hash, all three desktop exports and Linux smoke passed. Closes the earlier macOS-template blocker.
- [Terrain battlegrounds and task stages](BATTLEFIELDS_20261028.md): five generated environments and painted camera extensions, native terrain contacts, two/three-stage tasks, bridge routing and pointer fixes; 29 rendered fixtures, 220/0 tests, 600/600 encounters, matching replays, Linux/Windows exports and Linux smoke passed. Local macOS export is blocked by the missing matching template.
- [macOS Universal support](MACOS_SUPPORT_20261028.md): Apple Silicon/Intel export, package integrity checks, download-page support, and native ARM64/Intel signature, startup, and full replay checks passed; local frozen gate passed 216/0.
- [Release candidate play-test](RELEASE_PLAYTEST_E712CCF_20261026.md): real-input windowed play of the frozen `e712ccf` Linux export on Xvfb/llvmpipe (title to town, two Manual contracts, Training, zh_CN round trip) plus a fixture-driven Auto room, Ending and Proxy Bay install; no blocker, six cosmetic notes, no menu Quit entry and the Colossus fight not reached.
- [Refactor acceptance](REFACTOR_ACCEPTANCE_20261026.md): frozen full gate (214/0) and exported-binary replay hash passed on `e4d1b49`; windowed Xvfb/llvmpipe play-through from title to forge, training, loadout, Chinese UI and a boss defeat found no refactor regression; Auto and the unlocked Proxy Bay were not reached (locked behind the first Colossus kill).
- [Language, modern displays, and character contrast](LANGUAGE_DISPLAY_READABILITY_20261026.md): Simplified Chinese selection, display/menu scaling, bounded 4K rendering, and live-actor silhouettes; rendered checks and frozen full build/export/Linux smoke passed.
- [Town responsiveness and street layout](TOWN_PERFORMANCE_LAYOUT_20261026.md): CPU optimizations, road-facing facilities, clearer bridge landings and joined east walls; 27 captures and frozen full gate passed, build `20261026-081845-5f4edd733ff5` packaged.
- [Ground contact and local lighting](GROUNDING_LIGHT_20261025.md): final visual/full-build acceptance and published build `20261026-043825-5f4edd733ff5`; actor contact shadows, object base seams and restrained local light.
- [World expansion and modern displays](WORLD_EXPANSION_20261025.md): winding river, two bridge orientations, perimeter scenery, varied houses, distinct combat rooms and display settings; 16 rendered captures and frozen full gate passed. Local release `20261025-190800-5f4edd733ff5` preserves all prior builds.
- [World and UI polish](WORLD_UI_POLISH_20261025.md): 50 ground details, original skill icons/effects and full UI review; 330 UI checks, 148 required arena checks, frozen build/export/smoke PASS. Local release `20261025-105508-5f4edd733ff5`.
- [Actor redraw](ACTOR_REDRAW_20261024.md): new Ranger, residents, enemy families and articulated boss; actor and mounted-combat rendered acceptance passed. Frozen gate and local release `20261025-054740-5f4edd733ff5` passed.
- [Angled-world demo](ANGLED_WORLD_DEMO_20261024.md): certified angled scenery and ground footprints; previous published build `20261024-172341-5f4edd733ff5`.
- [2.5D world traversal](TOWN_2P5D_TRAVERSAL_20261024.md): ground footprints across town and battlefield scenery; 810 town and 129 required arena render checks, frozen full gate and local release `20261024-153604-5f4edd733ff5` passed.
- [Town and battlefield visual-quality pass](VISUAL_QUALITY_PASS_20261023.md): bounded mounted visual acceptance, 600/600 encounter matrix, frozen full build/export/smoke PASS and local publication `20261023-141101-5f4edd733ff5`.
- [Archive: devbox migration, cleanup gate and GitHub Release migration](ARCHIVE_ENVIRONMENT_AND_RELEASE_MIGRATION_20261022-28.md): three superseded reports (devbox transfer, English/network checks, target full gate with export hashes and graphical captures; the post-launcher-fix 1204-file frozen gate; retirement of the HTTP page, the 29-file archive, and the `v0.1.0` release with all six asset hashes) condensed to scope, commands, results, hashes and remaining limits.
- [Archive: town fade and world v02 records](ARCHIVE_TOWN_FADE_AND_WORLD_V02_20261022-23.md): ten superseded reports (modular foundation and calibration, Loadout sample, silhouette fixture, primitive and native fade with the 20261023-105532 gate, Round-2 runs, generated world v02 with the 20261023-195126 build, and the rejected coarse scenery polish) condensed to date, scope, outcome, build id and the work that superseded them.

## Earlier Reviews

The October 18–22 incremental GPU, town collision, English-preparation, and
spatial-audit reports were consolidated during cleanup. Their original text is
retained in Git at `1d7e013`, under `docs/playtest/` and
`docs/rebuild/SPATIAL_AUDIT_20261019.md`. Use `git show <revision>:<path>` when
exact historical reproduction steps are needed. Ignored raw captures and failed
or interrupted logs were not deleted.

Those rounds recorded fixes for visible collider polygons, foreground lookup,
dialogue/Report focus, range messages, town fence/log trapping, bridge boundaries,
and cutout shader compilation. Later modular work fixed shader double sampling
and introduced authored reveal. Do not reintroduce earlier fading rules or treat
the original defect lists as current bugs. Those mechanism checks alone did not establish production-town acceptance;
the later world-expansion and town-layout records above document that work.

## Follow-ups to Recheck

These are historical gaps or observations, not newly reproduced defects:

- Pointer combat against close/moving targets, blank clicks, and rapid movement
  needs a continuous rendered playtest; earlier UI click-through fixes alone
  did not establish full mouse-combat acceptance.
- Review the expanded result report's last Next Step line, room completion
  indicators, positive Training verification, and Manual loot pickup timing.
  Earlier reports lacked positive coverage or recorded potentially stale UI
  findings; inspect current code before changing behavior.
- Check hero contrast on snow, close-contact friend/foe readability, wall-foot
  alignment, and training health/feedback indicators in the current art.
- Replay the south-shore route near `(790.58, 874.11)` during town acceptance.
  An old report recorded a trap; the current scene includes `south_bank_seal`.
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
`build/current/`. Names are evidence identifiers; the last tag is not the actual
run date. Availability of these old local directories is not assumed after migration.
