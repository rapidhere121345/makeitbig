# Ranger campaign replay and desktop review

28 December 2026 · Local changes on v1.0.2 · Godot 4.7.2

This follows the [first production review](RANGER_PRODUCTION_20261228.md). The goal was to show a build discovery in combat and let the player take that discovery back to the town, the patrol and the Spire.

## What changed after playing

| Observation | Change and check |
| --- | --- |
| The Ranger could slide while drawing. A direction prompt could compete with danger. | Separate the running stride from the bow pose, interpolate arrows between simulation ticks and prioritize imminent strikes. Inspect both directions and the approach, crossing and exit of a charge. |
| The four proofs shared a silhouette. | Each guardian has a pixel outline built around iron stacks, prism rays, thorns or a bell. Watch the floor beneath the hands during attacks. |
| Hearthside could go quiet after a conversation. | Five residents react at five stages. Unread scenes retain priority. A shop cat, nearby hammer, boots and embers respond to the street. The combat score follows travel, contact, branching, guardians and the Spire. |
| The training curve needed a practical next step. | Suggest a missing effect or an experiment based on the current build. Protect campaign Split and Mark items with separate salvage consent that resets on reopening. |
| Higher-rank hunts offered hazards without a timing reward. | At rank II and III, dodge through falling iron for Frost Ring or a beam for Volley. Each refreshes its own cooldown. All six ranks cleared and kept their three drops. |
| A tier alone could lead Auto to a worse build. | Compare actual equip previews at settlement. The higher-R filter found 1.22 → 1.28. Inspecting leaves the build untouched. The comparison assumes a direct equip without moving an effect. |
| The ending gave little reason to revisit a solution. | Keep separate Manual and Auto best times per site. Track an uninterrupted victory and an alternate sequence. Review all six parts before restoring the active kit. Test old saves, invalid records and JSON round trips. |

## Measured runs

Simulation time uses 30 ticks per second. In First Hunt I chose key sequences from successive rendered frames. Inputs went through the game input map, with pauses for inspection. The original route repeated at 5,688 ticks, 97 HP and 246 hits. A new route on seed 311 finished in 4,792 ticks at 102 HP with 53 kills. I waited for the raider to reach the Ranger and crossed its lane at full health.

The paired Manual runs used the board seed 52969, fixed-step commands and separate fresh saves. The second run earned its gear and used forge actions, talents and a reload. The comparison includes the extra levels and talents.

| Colossus contract | Starter, level 8 | Self-found, level 12 |
| --- | ---: | ---: |
| Successors per hit, R | 0.31 | 1.16 |
| Full contract, ticks | 8,036 | 3,741 |
| Boss room, ticks | 3,302 | 311 |
| Boss room, seconds | 110.1 | 10.4 |
| Health left | 40 / 112 | 84 / 100 |

With both effects equipped, one bow refinement moved continuation from 49% to 52%. R crossed from 0.98 to 1.04. With 93 generations, Training estimated 42.5 and 972.9 hits respectively. Those are projections. The final build reached 111 generations in Training. In the boss room it landed 225 hits from eight shots and peaked at 34 arrows in one group.

The self-found run cleared all four proofs and reached g64 in Manual in 1,813 ticks with one break. A separate campaign used the exponential preset for the Colossus. That route tested Auto certification, patrols and both Zero solutions. The Auto times were 1,727 and 1,675 ticks. Changing a part and restoring the faster kit reproduced its six parts.

## Graphical and audio checks

The display used a private authenticated Xvfb server with TCP disabled and software Mesa. The production assembly and facility detail probes passed. I reviewed English and Simplified Chinese screens at 1280 × 720. At 1024 × 576 the facility panels require scrolling. The offline gallery opened all 43 images in Chromium. The film compares synchronized boss-room frames at real speed, labels slower footage and uses a separately recorded preview of the game’s audio mix.

A clean desktop profile completed the drill, opened the journal and quit through Settings. Relaunch restored Hearthside. Enter opened the board. A synthetic window close initially timed out on a bare display without a registered close protocol. Registering WM_DELETE_WINDOW before Godot started reproduced a desktop close with exit 0.

## Packaging and limits


The full build passed with 246 checks and zero failures. This included 600 rooms across two repeatable templates and the frame-rate replays. Both display-only probes ran separately. Six standalone tests still logged resources in use at shutdown and the UI kit test reported leaked drawing and font handles. The test names and counts matched the previous review. The portrait importer’s five warnings came from reading original PNGs for comparison.

Linux smoke passed from an empty directory. Linux Godot replayed the Windows and Universal Mac game data at 60 Hz. Those results and the graphical Linux executable matched the expected hash. The three local archives matched the exported files and passed checksum verification. I unpacked the Linux archive into a fresh directory, completed the drill, visited the journal and quit. I reopened the save in Hearthside and reached the Contract Board. Both launches exited 0 without script errors. No release tag, public upload or version bump was made.

The separate town music recording remained unavailable. The build includes the adaptive synthesized combat score and town sounds. The resident and guardian changes reuse existing art with procedural pixel details. Native Windows and macOS behavior, hardware performance and unaided first-time player comprehension remain unverified. The Mac export uses ad hoc signing.
