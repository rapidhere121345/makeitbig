# Stonechannel acceptance · 2026-12-16

## Scope

This review covers the first two Act II hunts in side view. The [Stage 2 plan](../STAGE_2.md) identifies the remaining work.

The chapter test rejected both hunts before Auto certification, completed the chapter, saved, loaded and played both original repeatable contracts. It then completed the following routes with a Ranger on the exponential preset. A second save reload preserved three victories per route. A Rank III replay demonstrated knockback. Abandoning it granted no additional gear or progression.

| Hunt | Driver | Seed | Rank I ticks | Rank II ticks | Rank III ticks |
| --- | --- | --- | ---: | ---: | ---: |
| Ironfall | Scripted Manual | 311 | 12,472 | 12,938 | 13,263 |
| Prism Ford | Auto | 52969 | 12,835 | 13,031 | 13,877 |

Together the six clears took 43 minutes 34 seconds at 30 simulation ticks per second. This is a scripted sample, not a player retention or average playtime estimate. Each win produced at least the promised number of targeted affixes. The test checked warning counts at all ranks, reported casts and defeats, unlocks and counts. No old save was overwritten.

## Visual checks

Two reviewers examined live captures at 1280 × 720. The English and Simplified Chinese boards fit. The initial cyan beams lost contrast against waterfall mist. The revised effects have dark edges and a separate timing strip below the enemy warnings. The results show the cleared rank and next unlock or mastery. The local viewer at `build/current/stonechannel/index.html` contains nine scenes. A Node test exercised all selectors, image comparisons and keyboard wrapping.

## Replay evidence and exports

The initial build had one failed test. RoomSession includes the full campaign digest in each combat tick. Adding the two hunt templates changed that digest from `f6fae0a9f6ce0fdfaebb5ae8d9ee8c0fcb1b063df9eccf105d887a30c368aec2` to `c8d252628399daa44e3f7a4dc1442ca13e614d3f87edd9fed14cbf7e16e99071`. A separate control replay asserted the new digest and substituted only the old digest in each snapshot. It reproduced all six earlier chains. The test now pins the new content-aware chains. Neither gameplay replay reference changed for Stage 2.

The second full build passed all 241 checks, including the 600 encounter matrix, fixed-room chains and both gameplay replay references at 30, 60 and 144 Hz and with presentation disabled. It produced Linux, Windows and Universal macOS exports. Linux booted from an empty directory. The Mac archive passed architecture and checksum checks.

The Linux executable's built-in smoke replay reached the chapter ending with the expected state hash. A separate attempt to supply the external chapter test directly to the release binary timed out. Godot 4.7.2 then loaded each package with `--main-pack` on Linux using an external chapter driver. All three passed through both hunts and reload. The 13 Stonechannel captures for each matched the source run byte for byte. These checks used Mesa llvmpipe and an authenticated private Xvfb display with TCP disabled. Windows and macOS still require native testing.

Six test processes reported resources still in use at shutdown. The graphical Linux executable replay and Windows data replay warned about three and two objects respectively at exit. Both returned success. The software display lacked V-Sync. Hardware performance was not assessed.
