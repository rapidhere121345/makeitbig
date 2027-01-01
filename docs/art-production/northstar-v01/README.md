# Northstar artwork

The Ranger campaign uses [this runtime set](../../../art/production/p1/northstar_v01/) alongside the [cast](../side-cast-v01/README.md) and [road](../side-world-v01/README.md) sets. The pack contains 192 lossless PNGs. Keep its Godot import settings with the images.

## Sources

[The recipe](recipe.json) records every retained original, its dimensions, SHA-256 digest, generation prompt, transparency request and the project images used as references. The image generator was OpenAI ImageGen. [Street](reference/street.png) is a capture of Hearthside in an earlier build of this project. The composition references come from this game.

There are 93 original images. Six ship directly. `hearthside` and `skyline` show the valley and town. `socket`, `valve`, `door` and `arrival` are story scenes. The remaining 87 originals are in [source](source/). Generation can vary. Rebuild from the retained files to reproduce this set.

The [Godot packer](../../../tools/art_pipeline/northstar_v01/pack.gd) produces 186 further PNGs. These include original pixel drawings authored in GDScript as well as frames taken from larger sheets. Drawings, palette decisions, crop bounds, body heights, pivots and floor contacts live in the [packer scripts](../../../tools/art_pipeline/northstar_v01/). All are part of the source.

| Runtime group | Images | Where to start when revising it |
| --- | ---: | --- |
| Root | 82 | Platform seals, buttons, equipment stamps, workshop pieces, projectiles, effects, signs and story scenes |
| `actions` | 29 | `actions.gd` and `leaders.gd` register the cast to stable foot or body anchors |
| `voices` | 6 | `pack.gd` cuts the speaker portraits at 128 × 160 |
| `chronicle` | 36 | `chronicle.gd` and the miniature painters supply journal memories |
| `passes` | 16 | `vistas.gd` and the terrain painters supply the playable roads |
| `halls` | 23 | `halls.gd`, `spire_bridges.gd` and the guardian packers supply the trials and the Spire |

## Reproduce and check

Use the project root and the [pinned Godot toolchain](../../HOST_WORKFLOW.md). The first command checks the existing files. The second **rewrites** the generated textures. Run it in a clean copy if there are unpublished art edits.

```bash
./scripts/with_env.sh python3 -B tools/art_pipeline/northstar_v01/verify.py
./scripts/with_env.sh godot --headless --path . --script res://tools/art_pipeline/northstar_v01/pack.gd
./scripts/with_env.sh python3 -B tools/art_pipeline/northstar_v01/verify.py
./scripts/with_env.sh godot --headless --path . --import
```

Verification checks the file inventory, dimensions, digests and import flags. The normal test suite also runs the verifier. Keep mipmaps, premultiplication and alpha border repair off. Changing hidden RGB can alter the edges of a sprite when the engine imports it.

For intentional revisions, update the affected source records and the derived digests after reviewing a rebuilt pack. Check a moving frame on a bright road and against the eclipsed bridge. Review the smallest equipment stamp in both languages, the speaker crop and the return to Hearthside in the actual game. See [graphical validation](../../GRAPHICAL_VALIDATION.md).
