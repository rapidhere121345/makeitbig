# Ranger campaign and production review

28 December 2026 · Local working tree based on v1.0.2

## Play evidence

The initial and revised graphical runs started from isolated profiles in the shipped Godot root. A runner used keyboard events in the drill and fixed-step combat commands through the campaign. I inspected the English and Simplified Chinese frames. In a separate First Hunt run I chose movements, dodges, firing and gathering from successive screenshots. A harness delivered the key events to the input map in batches while I paused to inspect the result. These timings measure simulation time. They do not measure how quickly a new player learns the game.

| Observation | Change |
| --- | --- |
| Starting over could replace a save on one click. | Returning players see a warning with keyboard focus on keeping their journey. |
| Training put the experiment below the first screen. Moving it still clipped expected hits on the first pass. | Compact conclusion and missing-effect rows keep the experiment, expected hits and chart together at 1280 × 720. |
| A good pair of gloves could remove the condition that made a build work. | Opt in to moving the worn effect with the equip transaction. The old item stays in the inventory. |
| A reload changed the order and cost of forge offers for dropped gear. | Restore integer seeds and tiers on generated drops. Preserve the original JSON representation of registry gear. |
| Holding fire left the Ranger standing outside an archer’s range. | Show the direction to close the distance in Manual. A directional input overrides travel while firing. |
| Contact, ranged impacts and large boss attacks shared a red block. | Follow locked fan shots, charge direction, melee crescents, ward segments and ground bursts. Four short cues mark dashing, gear collection, Volley and Frost Ring. |
| The old town barely changed as heat returned. | Firewood, chimney embers, street heating, lit windows and floating lanterns reflect five milestones. One local voice in News reflects each change. |
| A patrol could find gear without helping identify the item. | Pick an offensive stat or three affixes, then inspect the matching item directly. |
| Research followed one fixed order. | Choose an eligible part and test both kits under the same conditions before fighting. |

## What I could reproduce

- The First Hunt results screen showed 3:08, 57 kills, 183 casts and three items. Replaying the keyboard inputs reproduced the win at 97 HP and 246 hits. The range prompt pointed left and right in separate encounters.
- Enter kept the existing journey when the confirmation opened in either language. I also activated Move & equip by keyboard, verified a single earned Split, reloaded and found the reverse move on the old pair. The regression exercises the same round trip for the ring.
- In the graphical chapter run, the first five scripted contracts took 146 to 154 seconds each. That run used the exponential preset at the Colossus. Auto certification took 106 seconds. Both Stonechannel routes cleared at ranks I through III. Three patrols settled nine items while Training stayed open. A separate targeted patrol opened the matching quiver.
- Two Auto kits cleared Spire Zero in 1,727 and 1,675 ticks. The first combined Pattern seal, Fold step and Woven ward. The other used Prism seal, Echo step and Split clasp. Their five-cast comparisons are controlled examples. Real combat has charge costs and interruptions.
- Both windowed display checks passed. Facility captures at 1280 × 720 and 1024 × 576 reported no text below the audit threshold and no controls outside the frame. I checked the title, HUD, gear, workbench, dialogue and ending in English and Simplified Chinese.

## Earning the chain

I replayed the self-found test with graphics enabled and captured each simulation tick for the first 311 ticks of the boss room. The first recording was discarded because crossing a checkpoint restarted the live clock during capture. The corrected harness suspended processing and asserted that the tick stayed fixed while each frame was saved. It reproduced the headless result.

| Manual route, seed 52969 | Starter | Self-found |
| --- | ---: | ---: |
| Level at the Colossus | 8 | 12 |
| Mean successors per hit | 0.31 | 1.16 |
| Last room, including approach | 3,302 ticks | 311 ticks |
| Whole contract | 8,036 ticks | 3,741 ticks |
| Largest simultaneous arrow group | 1 | 34 |

Both used the same Manual input rules. The level, drops, talents and forge actions differed. One isolated refinement from tier III to IV moved the forecast from 0.98 to 1.04 successors per hit. At 93 generations the expected hit count rose from 42.5 to 972.9. A glove inscription raised the ratio to 1.16 and four talents extended the horizon to 111 generations. Combat recorded 225 hits in the last room, with the longest chain reaching generation 13. Training assumes the target stays available.

That Ranger completed the four proofs, chose Everlife and reached Graham’s number in Manual play with no calibration gear or Auto victories. Zero took 1,813 ticks with one interruption.

## Display and input

Godot 4.7.2 used OpenGL Compatibility on Mesa llvmpipe under private, authenticated Xvfb with TCP disabled and dummy audio. The drill used D, Shift, Space and Enter. The separate keyboard hunt used A or D to close distance, Space to fire, Shift to dodge and F to collect. I reviewed the talent page at 1600 × 900 and the campaign at 1280 × 720. The final graphical chapter, keyboard replay, transfer, paired boss run, both standalone display tests and rendered atmosphere fixture all exited 0. The logs contained no script, shader or binding failures. The atmosphere fixture’s 54 PNG hashes matched its report. Its source texture warning came from a test reading the pine image directly. Software rendering did not offer V-Sync.

## Repeatable checks

Run the side chapter, self-found breakthrough, Spire numbers, side HUD, side town, combat feedback audio, title screen and facility layout tests using the [host workflow](../HOST_WORKFLOW.md). The two separate display tests are in [graphical validation](../GRAPHICAL_VALIDATION.md). Screenshots and local logs live under `build/current/production-1228/` and are excluded from exports.

## Desktop checks and remaining risks

The full build exited 0 with 246 checks passed and none failed. It covered 600 rooms across two encounter templates and 100 seeds, plus the classic and side-view replays at 30, 60 and 144 Hz and with presentation disabled. Six standalone tests still reported resources in use on exit. The UI kit test also left text and font handles. Those diagnostics matched the previous checkout’s test log.

Linux started from an empty directory. The graphical Linux executable and the Windows and Universal Mac game data loaded by Linux Godot all matched the side-view reference at 60 Hz, with no script errors or shutdown leaks in those replays. Local archives matched the validated exports, including the Linux execute bit and both Mac architectures. These are local playtest builds. No version tag or upload was made.

This pass kept the existing sprite sheets. It added procedural details and four synthesized effects. The generated music could not be retrieved for integration. No native Windows or Mac session, hardware performance assessment, independent listening test or first-time player study was performed.

For a blind playtest, watch whether a newcomer can find the gate, identify the safe space between incoming arrows, keep Split through a glove upgrade and explain why a refinement helps. Then check whether they can set a patrol goal and use the find without assistance. Salvaging the item carrying a unique effect still destroys it after confirmation.
